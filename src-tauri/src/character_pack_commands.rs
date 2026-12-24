//! Comandos Tauri dos pacotes de personagem. Camada fina sobre `character_pack`, que fica
//! sem Tauri para poder ser usado também pelo jogo no Godot.

use escola_core::character_pack::{
    build_pack_view, list_stored_packs, read_character_asset, read_pack_from_directory, read_pack_from_zip, remove_stored_pack,
    store_character_pack, CharacterPackView,
};
use serde_json::Value;
use std::path::PathBuf;
use tauri::{AppHandle, Manager};

pub(crate) fn resolve_characters_root(app: &AppHandle) -> Result<PathBuf, String> {
    app.path().app_data_dir().map(|dir| dir.join("characters")).map_err(|e| e.to_string())
}

#[tauri::command]
pub fn import_character_pack(
    app: AppHandle,
    state: tauri::State<'_, crate::RecordStoreState>,
    source_path: String,
) -> Result<CharacterPackView, String> {
    let path = PathBuf::from(&source_path);
    if !path.exists() {
        return Err("pasta ou arquivo do pacote não encontrado".into());
    }
    let source = if path.is_dir() { read_pack_from_directory(&path)? } else { read_pack_from_zip(&path)? };
    store_character_pack(&resolve_characters_root(&app)?, &source)?;
    let mut store = state.0.lock().map_err(|_| "banco local indisponível".to_string())?;
    escola_core::character_pack_sync::record_imported_pack(&mut store, &source)?;
    Ok(build_pack_view(source.pack))
}

#[tauri::command]
pub fn list_character_packs(app: AppHandle) -> Result<Vec<CharacterPackView>, String> {
    Ok(list_stored_packs(&resolve_characters_root(&app)?))
}

#[tauri::command]
pub fn delete_character_pack(
    app: AppHandle,
    state: tauri::State<'_, crate::RecordStoreState>,
    id: String,
) -> Result<(), String> {
    remove_stored_pack(&resolve_characters_root(&app)?, &id)?;
    let mut store = state.0.lock().map_err(|_| "banco local indisponível".to_string())?;
    escola_core::character_pack_sync::record_deleted_pack(&mut store, &id)
}

/// Salva um personagem inteiro, novo ou não (ver `escola_core::character_actions::save_character`).
#[tauri::command]
pub fn save_character(app: AppHandle, state: tauri::State<'_, crate::RecordStoreState>, input: Value) -> Result<Value, String> {
    let root = resolve_characters_root(&app)?;
    let mut store = state.0.lock().map_err(|_| "banco local indisponível".to_string())?;
    escola_core::character_actions::save_character(&mut store, &root, &input)
}

pub fn find_character_asset(app: &AppHandle, request_path: &str) -> Option<(Vec<u8>, &'static str)> {
    resolve_characters_root(app).ok().and_then(|root| read_character_asset(&root, request_path))
}
