//! Nó `EscolaCore`, a costura entre o GDScript e o núcleo em Rust.
//! Tudo que o jogo pede ao núcleo passa por aqui, em JSON (o mesmo formato do app Tauri).

use crate::core_log_bridge::{drain_core_log_lines, install_core_log_queue};
use crate::core_session::CoreSession;
use crate::game_update;
use godot::classes::{INode, Node, ProjectSettings};
use godot::prelude::*;
use std::path::PathBuf;
use std::time::Instant;

#[derive(GodotClass)]
#[class(base = Node)]
pub struct EscolaCore {
    base: Base<Node>,
    session: Option<CoreSession>,
}

#[godot_api]
impl INode for EscolaCore {
    fn init(base: Base<Node>) -> Self {
        install_core_log_queue();
        EscolaCore { base, session: None }
    }

    fn process(&mut self, _delta: f64) {
        for line in drain_core_log_lines() {
            self.signals().core_log().emit(&GString::from(line.as_str()));
        }
        if self.session.as_ref().is_some_and(CoreSession::take_school_data_changed) {
            self.signals().school_data_changed().emit();
        }
    }
}

#[godot_api]
impl EscolaCore {
    /// A sincronização trouxe dados novos: o jogo deve reler `school_state_json`.
    #[signal]
    fn school_data_changed();

    /// Aviso do núcleo (porta ocupada, rede indisponível, falha de sincronização).
    #[signal]
    fn core_log(line: GString);

    /// Abre o banco na pasta indicada (aceita `user://`). Devolve "" se deu certo ou o erro.
    #[func]
    fn open_store(&mut self, data_dir: GString) -> GString {
        let started = Instant::now();
        let path = PathBuf::from(ProjectSettings::singleton().globalize_path(&data_dir).to_string());
        self.session = None;
        match CoreSession::open_core_session(&path) {
            Ok(session) => {
                self.session = Some(session);
                godot_print!("EscolaCore: banco aberto em {} ({} ms)", path.display(), started.elapsed().as_millis());
                GString::new()
            }
            Err(err) => GString::from(err.as_str()),
        }
    }

    #[func]
    fn is_store_open(&self) -> bool {
        self.session.is_some()
    }

    /// Estado completo da escola (missões, relatórios, perguntas, cartas…) em JSON.
    #[func]
    fn school_state_json(&self) -> GString {
        self.answer_from_session(CoreSession::school_state_json)
    }

    /// Pacotes de personagem desta máquina em JSON (lista; cada um com `imageDir`), "[]" sem banco.
    #[func]
    fn character_packs_json(&self) -> GString {
        GString::from(self.session.as_ref().map(CoreSession::character_packs_json).unwrap_or_else(|| "[]".to_string()).as_str())
    }

    /// Nome deste computador, endereço, porta, pares, código de pareamento e última sincronização.
    #[func]
    fn sync_overview_json(&self) -> GString {
        self.answer_from_session(CoreSession::sync_overview_json)
    }

    /// Cria uma pergunta da aluna. Devolve "" se deu certo ou o erro.
    #[func]
    fn create_question(&self, question_text: GString) -> GString {
        let text = question_text.to_string();
        match self.session.as_ref().map(|s| s.create_question_from_game(&text)) {
            Some(Ok(())) => GString::new(),
            Some(Err(err)) => GString::from(err.as_str()),
            None => GString::from("banco ainda não aberto"),
        }
    }

    /// Guarda a aparência da menina (`playerLook`) no perfil. Devolve "" se deu certo ou o erro.
    #[func]
    fn set_player_look(&self, look: GString) -> GString {
        match self.session.as_ref().map(|s| s.set_player_look_from_game(&look.to_string())) {
            Some(Ok(())) => GString::new(),
            Some(Err(err)) => GString::from(err.as_str()),
            None => GString::from("banco ainda não aberto"),
        }
    }

    /// Marca uma fase da pizzaria como feita. Devolve "" se deu certo ou o erro.
    #[func]
    fn complete_pizzeria_level(&self, level_id: GString) -> GString {
        self.answer_with_error(|s| s.complete_pizzeria_level_from_game(&level_id.to_string()))
    }

    /// Marca um desenho guiado da oficina como montado. Devolve "" se deu certo ou o erro.
    #[func]
    fn complete_workshop_drawing(&self, drawing_id: GString) -> GString {
        self.answer_with_error(|s| s.complete_workshop_drawing_from_game(&drawing_id.to_string()))
    }

    /// Soma um treino resolvido da oficina no nível (1 a 5). Devolve "" se deu certo ou o erro.
    #[func]
    fn count_workshop_training(&self, level: i64) -> GString {
        self.answer_with_error(|s| s.count_workshop_training_from_game(u64::try_from(level).unwrap_or(0)))
    }

    /// Grava um relatório da aluna (JSON no formato do app). Devolve o relatório e as medalhas
    /// novas em JSON, ou `{"error": ...}`.
    #[func]
    fn create_report(&self, payload_json: GString) -> GString {
        let payload = payload_json.to_string();
        let answer = match self.session.as_ref().map(|s| s.create_report_from_game(&payload)) {
            Some(Ok(response)) => response,
            Some(Err(err)) => serde_json::json!({ "error": err }).to_string(),
            None => serde_json::json!({ "error": "banco ainda não aberto" }).to_string(),
        };
        GString::from(answer.as_str())
    }

    /// Abre o pareamento por 3 minutos e devolve o código de 6 dígitos ("" sem banco).
    #[func]
    fn open_pairing(&self) -> GString {
        self.session.as_ref().map(|s| GString::from(s.open_pairing_window_from_game().as_str())).unwrap_or_default()
    }

    /// Grava uma carta da aluna (JSON no formato do app). Devolve `{"letter": ...}` ou `{"error": ...}`.
    #[func]
    fn create_letter(&self, payload_json: GString) -> GString {
        let payload = payload_json.to_string();
        let answer = match self.session.as_ref().map(|s| s.create_letter_from_game(&payload)) {
            Some(Ok(response)) => response,
            Some(Err(err)) => serde_json::json!({ "error": err }).to_string(),
            None => serde_json::json!({ "error": "banco ainda não aberto" }).to_string(),
        };
        GString::from(answer.as_str())
    }

    /// Fecha o código de pareamento antes dos 3 minutos.
    #[func]
    fn close_pairing(&self) {
        if let Some(session) = &self.session {
            session.close_pairing_window_from_game();
        }
    }

    /// Esquece um computador pareado. Devolve "" se deu certo ou o erro.
    #[func]
    fn forget_peer(&self, device_id: GString) -> GString {
        self.answer_with_error(|s| s.forget_paired_peer_from_game(&device_id.to_string()))
    }

    /// Renomeia este computador (o nome que o app dos pais vê). Devolve "" se deu certo ou o erro.
    #[func]
    fn rename_device(&self, name: GString) -> GString {
        self.answer_with_error(|s| s.rename_local_device_from_game(&name.to_string()).map(|_| ()))
    }

    /// Versão deste jogo (`0.3.1`), para a pausa e a busca de atualização.
    #[func]
    fn game_version(&self) -> GString {
        GString::from(game_update::GAME_VERSION)
    }

    /// `candidate` (do release) é mais nova que este jogo?
    #[func]
    fn is_newer_game_version(&self, candidate: GString) -> bool {
        game_update::is_newer_version(&candidate.to_string(), game_update::GAME_VERSION)
    }

    /// Confere o .zip baixado contra a assinatura do release. Devolve "" se confere ou o erro.
    #[func]
    fn verify_game_update(&self, zip_path: GString, signature_text: GString) -> GString {
        let path = PathBuf::from(ProjectSettings::singleton().globalize_path(&zip_path).to_string());
        match game_update::verify_signed_file(&path, &signature_text.to_string(), &game_update::update_public_key()) {
            Ok(()) => GString::new(),
            Err(err) => GString::from(err.as_str()),
        }
    }

    /// Sincroniza com os computadores pareados em segundo plano (não trava o jogo).
    #[func]
    fn sync_now(&self) {
        if let Some(session) = &self.session {
            session.request_sync_now();
        }
    }

    fn answer_with_error(&self, act: impl FnOnce(&CoreSession) -> Result<(), String>) -> GString {
        match self.session.as_ref().map(act) {
            Some(Ok(())) => GString::new(),
            Some(Err(err)) => GString::from(err.as_str()),
            None => GString::from("banco ainda não aberto"),
        }
    }

    fn answer_from_session(&self, read: fn(&CoreSession) -> Result<String, String>) -> GString {
        let answer = match &self.session {
            Some(session) => read(session).unwrap_or_else(|err| serde_json::json!({ "error": err }).to_string()),
            None => serde_json::json!({ "error": "banco ainda não aberto" }).to_string(),
        };
        GString::from(answer.as_str())
    }
}
