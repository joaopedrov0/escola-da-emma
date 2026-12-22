//! Comandos Tauri dos pacotes de personagem. Camada fina sobre `character_pack`, que fica
//! sem Tauri para poder ser usado também pelo jogo no Godot.

use escola_core::character_pack::{
    build_pack_view, list_stored_packs, read_character_asset, read_pack_from_directory, read_pack_from_zip, remove_stored_pack,
    store_character_pack, CharacterPackView,
};
use escola_core::character_picture::{build_pack_from_picture, BUILTIN_CHARACTER_IDS};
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

/// Personagem novo (ou imagem nova de um que já existe) a partir de uma imagem: `{ id?, name, role?, color?, pictureDataUrl }`.
#[tauri::command]
pub fn create_character_from_picture(
    app: AppHandle,
    state: tauri::State<'_, crate::RecordStoreState>,
    input: serde_json::Value,
) -> Result<CharacterPackView, String> {
    let root = resolve_characters_root(&app)?;
    let stored = list_stored_packs(&root);
    let mut taken_ids: Vec<String> = stored.iter().map(|view| view.pack.id.clone()).collect();
    taken_ids.extend(BUILTIN_CHARACTER_IDS.iter().map(|id| id.to_string()));
    let requested_id = input.get("id").and_then(serde_json::Value::as_str).unwrap_or("");
    let existing = stored.iter().find(|view| view.pack.id == requested_id).map(|view| &view.pack);
    let source = build_pack_from_picture(&input, existing, &taken_ids)?;
    store_character_pack(&root, &source)?;
    let mut store = state.0.lock().map_err(|_| "banco local indisponível".to_string())?;
    escola_core::character_pack_sync::record_imported_pack(&mut store, &source)?;
    Ok(build_pack_view(source.pack))
}

pub fn find_character_asset(app: &AppHandle, request_path: &str) -> Option<(Vec<u8>, &'static str)> {
    resolve_characters_root(app).ok().and_then(|root| read_character_asset(&root, request_path))
}
