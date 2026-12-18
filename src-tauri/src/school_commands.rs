//! Comandos Tauri que substituem as rotas REST do server.js legado.
//! Camada fina: trava o banco, delega para school_actions / account_letter_actions e devolve JSON.

use escola_core::character_letter_actions;
use escola_core::account_letter_actions::{create_emma_letter, create_school_account, login_school_account, reply_emma_letter, update_school_account};
use escola_core::legacy_import::import_legacy_snapshot;
use escola_core::media_store::copy_legacy_upload_files;
use escola_core::record_store::RecordStore;
use escola_core::school_actions::{
    add_report_stamp, create_mission_report, create_school_mission, create_student_question, respond_with_school_state,
    set_report_emma_feedback, update_student_profile,
};
use escola_core::school_state::build_full_school_state;
use crate::RecordStoreState;
use serde_json::{json, Value};
use std::path::PathBuf;
use tauri::{AppHandle, Manager, State};

const MAX_LEGACY_DATABASE_BYTES: u64 = 50 * 1024 * 1024;

fn with_record_store<T>(state: &State<RecordStoreState>, action: impl FnOnce(&mut RecordStore) -> Result<T, String>) -> Result<T, String> {
    let mut store = state.0.lock().map_err(|_| "banco local indisponível".to_string())?;
    action(&mut store)
}

pub fn resolve_uploads_dir(app: &AppHandle) -> Result<PathBuf, String> {
    app.path().app_data_dir().map(|dir| dir.join("uploads")).map_err(|e| e.to_string())
}

#[tauri::command]
pub fn get_school_state(state: State<RecordStoreState>) -> Result<Value, String> {
    with_record_store(&state, |store| build_full_school_state(store))
}

#[tauri::command]
pub fn update_student(state: State<RecordStoreState>, payload: Value) -> Result<Value, String> {
    with_record_store(&state, |store| update_student_profile(store, &payload))
}

#[tauri::command]
pub fn create_report(app: AppHandle, state: State<RecordStoreState>, payload: Value) -> Result<Value, String> {
    let uploads_dir = resolve_uploads_dir(&app)?;
    with_record_store(&state, |store| create_mission_report(store, &uploads_dir, &payload))
}

#[tauri::command]
pub fn add_stamp(state: State<RecordStoreState>, report_id: String, payload: Value) -> Result<Value, String> {
    with_record_store(&state, |store| add_report_stamp(store, &report_id, &payload))
}

#[tauri::command]
pub fn add_emma_feedback(state: State<RecordStoreState>, report_id: String, payload: Value) -> Result<Value, String> {
    with_record_store(&state, |store| set_report_emma_feedback(store, &report_id, &payload))
}

#[tauri::command]
pub fn create_question(state: State<RecordStoreState>, payload: Value) -> Result<Value, String> {
    with_record_store(&state, |store| create_student_question(store, &payload))
}

#[tauri::command]
pub fn create_mission(state: State<RecordStoreState>, payload: Value) -> Result<Value, String> {
    with_record_store(&state, |store| create_school_mission(store, &payload))
}

#[tauri::command]
pub fn login_account(state: State<RecordStoreState>, payload: Value) -> Result<Value, String> {
    with_record_store(&state, |store| login_school_account(store, &payload))
}

#[tauri::command]
pub fn create_account(state: State<RecordStoreState>, payload: Value) -> Result<Value, String> {
    with_record_store(&state, |store| create_school_account(store, &payload))
}

#[tauri::command]
pub fn update_account(state: State<RecordStoreState>, account_id: String, payload: Value) -> Result<Value, String> {
    with_record_store(&state, |store| update_school_account(store, &account_id, &payload))
}

#[tauri::command]
pub fn create_letter(state: State<RecordStoreState>, payload: Value) -> Result<Value, String> {
    with_record_store(&state, |store| create_emma_letter(store, &payload))
}

#[tauri::command]
pub fn create_category(state: State<RecordStoreState>, payload: Value) -> Result<Value, String> {
    with_record_store(&state, |store| escola_core::category_actions::create_category(store, &payload))
}

#[tauri::command]
pub fn create_character_letter(state: State<RecordStoreState>, payload: Value) -> Result<Value, String> {
    with_record_store(&state, |store| character_letter_actions::create_character_letter(store, &payload))
}

#[tauri::command]
pub fn save_character_letter_profile(state: State<RecordStoreState>, character_id: String, letter: std::collections::BTreeMap<String, String>) -> Result<Value, String> {
    with_record_store(&state, |store| character_letter_actions::save_character_letter_profile(store, &character_id, &letter))
}

/// Abre o Paint do Windows para a aluna desenhar; ela salva o arquivo e o anexa pelo Estúdio.
#[tauri::command]
pub fn open_paint() -> Result<(), String> {
    #[cfg(windows)]
    {
        std::process::Command::new("mspaint").spawn().map(|_| ()).map_err(|e| format!("não abriu o Paint: {e}"))
    }
    #[cfg(not(windows))]
    {
        Err("O Paint só existe no Windows.".to_string())
    }
}

#[tauri::command]
pub fn reply_letter(state: State<RecordStoreState>, letter_id: String, payload: Value) -> Result<Value, String> {
    with_record_store(&state, |store| reply_emma_letter(store, &letter_id, &payload))
}

fn read_legacy_database_file(source_path: &str) -> Result<Value, String> {
    let size = std::fs::metadata(source_path).map_err(|e| format!("arquivo inacessível: {e}"))?.len();
    if size > MAX_LEGACY_DATABASE_BYTES {
        return Err("db.json excede 50 MB".into());
    }
    let text = std::fs::read_to_string(source_path).map_err(|e| format!("falha ao ler: {e}"))?;
    serde_json::from_str(&text).map_err(|e| format!("db.json inválido: {e}"))
}

#[tauri::command]
pub fn import_legacy_database(app: AppHandle, state: State<RecordStoreState>, source_path: String) -> Result<Value, String> {
    let snapshot = read_legacy_database_file(&source_path)?;
    let legacy_uploads_dir = PathBuf::from(&source_path).with_file_name("uploads");
    let copied_media = copy_legacy_upload_files(&legacy_uploads_dir, &resolve_uploads_dir(&app)?)?;
    with_record_store(&state, |store| {
        let summary = import_legacy_snapshot(store, &snapshot)?;
        respond_with_school_state(
            store,
            json!({ "imported": summary.imported_per_collection, "skipped": summary.skipped_entries, "copiedMedia": copied_media }),
        )
    })
}
