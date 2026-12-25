//! Sessão do núcleo dentro do jogo: abre o banco SQLite, monta a sincronização e roda o
//! tokio em threads próprias, para o Godot nunca esperar pela rede.
//! Espelha `open_app_record_store` e `build_sync_service` de `src-tauri/src/lib.rs`.

use crate::core_log_bridge::push_core_log_line;
use escola_core::character_pack::list_stored_packs;
use escola_core::pizzeria::{complete_pizzeria_level, send_pizzeria_invitation_if_due};
use escola_core::record_store::RecordStore;
use escola_core::school_actions::{create_mission_report, create_student_question, update_student_profile};
use escola_core::school_state::{build_full_school_state, seed_store_if_empty};
use escola_core::sync_discovery::LanDiscovery;
use escola_core::account_letter_actions::create_emma_letter;
use escola_core::sync_identity::{load_or_create_device_identity, remove_paired_peer, rename_local_device, resolve_local_device_name};
use escola_core::sync_overview::{build_sync_overview, FINGERPRINT_PREVIEW_CHARS};
use escola_core::sync_pairing::generate_pairing_code;
use escola_core::sync_protocol::SyncContext;
use escola_core::sync_service::{bind_sync_listener, run_periodic_sync_loop, serve_sync_listener, sync_with_all_paired_peers, SyncService};
use escola_core::sync_transport::SYNC_TCP_PORT;
use escola_core::workshop::{complete_workshop_drawing, count_workshop_training};
use serde_json::{json, Value};
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, Mutex, MutexGuard};
use std::time::Duration;
use tokio::runtime::Runtime;

pub const RECORD_STORE_FILE_NAME: &str = "escola.sqlite3";
const SYNC_WORKER_THREADS: usize = 2;
/// Quanto o fechamento espera as threads do tokio e do mDNS pararem (ver `Drop`).
const SHUTDOWN_WAIT: Duration = Duration::from_secs(2);

pub struct CoreSession {
    store: Arc<Mutex<RecordStore>>,
    service: Arc<SyncService>,
    discovery: Option<Arc<LanDiscovery>>,
    runtime: Option<Runtime>,
    school_data_changed: Arc<AtomicBool>,
    listener_status: Arc<Mutex<String>>,
    uploads_dir: PathBuf,
    characters_dir: PathBuf,
}

impl CoreSession {
    /// Abre (ou cria) o banco em `data_dir` e liga a sincronização em segundo plano.
    pub fn open_core_session(data_dir: &Path) -> Result<Self, String> {
        std::fs::create_dir_all(data_dir).map_err(|e| format!("não foi possível criar {}: {e}", data_dir.display()))?;
        let store = Arc::new(Mutex::new(open_game_record_store(data_dir)?));
        let school_data_changed = Arc::new(AtomicBool::new(false));
        let (service, discovery) = build_game_sync_service(data_dir, store.clone(), school_data_changed.clone())?;
        let runtime = tokio::runtime::Builder::new_multi_thread()
            .worker_threads(SYNC_WORKER_THREADS)
            .thread_name("escola-sync")
            .enable_all()
            .build()
            .map_err(|e| format!("não foi possível iniciar o tokio: {e}"))?;
        let listener_status = Arc::new(Mutex::new("abrindo a porta de sincronização…".to_string()));
        runtime.spawn(run_periodic_sync_loop(service.clone()));
        runtime.spawn(serve_game_sync_listener(service.clone(), listener_status.clone()));
        let (uploads_dir, characters_dir) = (data_dir.join("uploads"), data_dir.join("characters"));
        Ok(CoreSession { store, service, discovery, runtime: Some(runtime), school_data_changed, listener_status, uploads_dir, characters_dir })
    }

    fn lock_core_store(&self) -> Result<MutexGuard<'_, RecordStore>, String> {
        self.store.lock().map_err(|_| "banco local indisponível".to_string())
    }

    pub fn school_state_json(&self) -> Result<String, String> {
        Ok(build_full_school_state(&*self.lock_core_store()?)?.to_string())
    }

    pub fn create_question_from_game(&self, question_text: &str) -> Result<(), String> {
        create_student_question(&mut *self.lock_core_store()?, &json!({ "questionText": question_text }))?;
        Ok(())
    }

    /// Guarda no perfil da aluna a aparência que ela escolheu no espelho.
    pub fn set_player_look_from_game(&self, look: &str) -> Result<(), String> {
        update_student_profile(&mut *self.lock_core_store()?, &json!({ "playerLook": look }))?;
        Ok(())
    }

    /// Marca uma fase da mesa de máquinas da pizzaria como feita.
    pub fn complete_pizzeria_level_from_game(&self, level_id: &str) -> Result<(), String> {
        complete_pizzeria_level(&mut *self.lock_core_store()?, level_id)
    }

    /// Marca um desenho guiado da oficina de montar como montado.
    pub fn complete_workshop_drawing_from_game(&self, drawing_id: &str) -> Result<(), String> {
        complete_workshop_drawing(&mut *self.lock_core_store()?, drawing_id)
    }

    /// Soma um treino resolvido da oficina no nível.
    pub fn count_workshop_training_from_game(&self, level: u64) -> Result<(), String> {
        count_workshop_training(&mut *self.lock_core_store()?, level)
    }

    /// Grava um relatório (mesmo formato do app: textos e mídias em data URL base64). Devolve o
    /// relatório e as medalhas novas em JSON, sem o estado inteiro (a casa relê o estado à parte).
    pub fn create_report_from_game(&self, payload_json: &str) -> Result<String, String> {
        let payload: Value = serde_json::from_str(payload_json).map_err(|e| format!("relatório inválido: {e}"))?;
        let mut response = create_mission_report(&mut *self.lock_core_store()?, &self.uploads_dir, &payload)?;
        if let Some(fields) = response.as_object_mut() {
            fields.remove("state");
        }
        Ok(response.to_string())
    }

    /// Grava uma carta da aluna (mesmo formato do app). Devolve a carta em JSON, sem o estado inteiro.
    pub fn create_letter_from_game(&self, payload_json: &str) -> Result<String, String> {
        let payload: Value = serde_json::from_str(payload_json).map_err(|e| format!("carta inválida: {e}"))?;
        let response = create_emma_letter(&mut *self.lock_core_store()?, &payload)?;
        Ok(json!({ "letter": response["letter"] }).to_string())
    }

    /// Pacotes de personagem desta máquina (chegam pela sincronização), cada um com `imageDir`, a pasta
    /// das imagens das expressões, para a cena da missão mostrar o retrato.
    pub fn character_packs_json(&self) -> String {
        let packs: Vec<Value> = list_stored_packs(&self.characters_dir)
            .into_iter()
            .map(|view| {
                let mut pack = serde_json::to_value(&view.pack).unwrap_or_default();
                pack["imageDir"] = json!(self.characters_dir.join(&view.pack.id).to_string_lossy());
                pack
            })
            .collect();
        Value::Array(packs).to_string()
    }

    pub fn sync_overview_json(&self) -> Result<String, String> {
        let mut overview = build_sync_overview(&self.service)?;
        overview["listener"] = json!(self.listener_status.lock().map(|s| s.clone()).unwrap_or_default());
        Ok(overview.to_string())
    }


    pub fn close_pairing_window_from_game(&self) {
        self.service.close_pairing_window();
    }

    pub fn forget_paired_peer_from_game(&self, device_id: &str) -> Result<(), String> {
        remove_paired_peer(&*self.lock_core_store()?, device_id).map(|_| ())
    }

    /// Renomeia este computador (o nome que o app dos pais vê) e avisa a descoberta na rede.
    pub fn rename_local_device_from_game(&self, name: &str) -> Result<String, String> {
        let clean = rename_local_device(&*self.lock_core_store()?, name)?;
        self.service.update_discovery_name(&clean);
        Ok(clean)
    }

    /// Abre a janela de pareamento (3 min) e devolve o código de 6 dígitos para os pais digitarem.
    pub fn open_pairing_window_from_game(&self) -> String {
        let code = generate_pairing_code();
        self.service.open_pairing_window(code.clone());
        code
    }

    /// Pede uma sincronização agora, sem esperar: o resultado aparece em `sync_overview_json`.
    pub fn request_sync_now(&self) {
        let service = self.service.clone();
        if let Some(runtime) = &self.runtime {
            runtime.spawn(async move {
                if let Err(err) = sync_with_all_paired_peers(&service).await {
                    push_core_log_line(format!("[WARN] sincronização falhou: {err}"));
                }
            });
        }
    }

    /// Verdadeiro uma vez depois de cada mudança trazida pela sincronização.
    pub fn take_school_data_changed(&self) -> bool {
        self.school_data_changed.swap(false, Ordering::AcqRel)
    }
}

/// Espera as threads do tokio e do mDNS pararem antes de soltar a sessão. Sem isso, no Windows,
/// o jogo cai ao sair: a biblioteca é descarregada com threads dela ainda rodando.
impl Drop for CoreSession {
    fn drop(&mut self) {
        if let Some(runtime) = self.runtime.take() {
            runtime.shutdown_timeout(SHUTDOWN_WAIT);
        }
        if let Some(discovery) = self.discovery.take() {
            discovery.shutdown_and_wait(SHUTDOWN_WAIT);
        }
    }
}

fn open_game_record_store(data_dir: &Path) -> Result<RecordStore, String> {
    let mut store = RecordStore::open_record_store(&data_dir.join(RECORD_STORE_FILE_NAME))?;
    seed_store_if_empty(&mut store)?;
    escola_core::character_pack_sync::reconcile_character_packs_on_startup(&mut store, &data_dir.join("characters"))?;
    send_pizzeria_invitation_if_due(&mut store)?;
    Ok(store)
}

type GameSyncParts = (Arc<SyncService>, Option<Arc<LanDiscovery>>);

fn build_game_sync_service(data_dir: &Path, store: Arc<Mutex<RecordStore>>, changed: Arc<AtomicBool>) -> Result<GameSyncParts, String> {
    let (identity, device_id, device_name) = {
        let locked = store.lock().map_err(|_| "banco local indisponível".to_string())?;
        (load_or_create_device_identity(&locked)?, locked.device_id().to_string(), resolve_local_device_name(&locked)?)
    };
    let fp_preview = identity.fingerprint[..FINGERPRINT_PREVIEW_CHARS].to_string();
    let notifier: escola_core::sync_service::SchoolDataChangedNotifier = Arc::new(move || changed.store(true, Ordering::Release));
    let discovery = LanDiscovery::start(device_id, device_name, fp_preview, SYNC_TCP_PORT);
    let ctx = SyncContext { store, uploads_dir: data_dir.join("uploads"), characters_dir: data_dir.join("characters") };
    let service = Arc::new(SyncService::new(ctx, identity, notifier).with_discovery(discovery.clone()));
    Ok((service, discovery))
}

async fn serve_game_sync_listener(service: Arc<SyncService>, status: Arc<Mutex<String>>) {
    let bind_address = format!("0.0.0.0:{SYNC_TCP_PORT}");
    let listener = bind_sync_listener(&bind_address).await;
    let message = match &listener {
        Ok(_) => format!("ouvindo na porta {SYNC_TCP_PORT}"),
        Err(err) => err.clone(),
    };
    *status.lock().unwrap_or_else(|e| e.into_inner()) = message;
    if let Ok(listener) = listener {
        serve_sync_listener(service, listener).await;
    }
}

#[cfg(test)]
#[path = "core_session_tests.rs"]
mod tests;
