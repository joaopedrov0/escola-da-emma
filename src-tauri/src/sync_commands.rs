//! Comandos Tauri da sincronização entre computadores (seção da aba Manutenção).

use escola_core::sync_identity::{remove_paired_peer, rename_local_device};
use escola_core::sync_overview::build_sync_overview;
use escola_core::sync_pairing::generate_pairing_code;
use escola_core::sync_service::{pair_with_remote_device, sync_with_all_paired_peers, SyncService};
use serde_json::{json, Value};
use std::sync::Arc;
use tauri::State;

#[tauri::command]
pub fn get_sync_overview(service: State<'_, Arc<SyncService>>) -> Result<Value, String> {
    build_sync_overview(&service)
}

#[tauri::command]
pub fn open_sync_pairing(service: State<'_, Arc<SyncService>>) -> Result<Value, String> {
    service.open_pairing_window(generate_pairing_code());
    build_sync_overview(&service)
}

#[tauri::command]
pub fn close_sync_pairing(service: State<'_, Arc<SyncService>>) -> Result<Value, String> {
    service.close_pairing_window();
    build_sync_overview(&service)
}

#[tauri::command]
pub async fn pair_sync_device(service: State<'_, Arc<SyncService>>, address: String, code: String) -> Result<Value, String> {
    let peer = pair_with_remote_device(&service, &address, code.trim()).await?;
    Ok(json!({ "peer": peer, "overview": build_sync_overview(&service)? }))
}

#[tauri::command]
pub async fn sync_now(service: State<'_, Arc<SyncService>>) -> Result<Value, String> {
    let outcome = sync_with_all_paired_peers(&service).await?;
    Ok(json!({ "outcome": outcome, "overview": build_sync_overview(&service)? }))
}

#[tauri::command]
pub fn forget_sync_peer(service: State<'_, Arc<SyncService>>, device_id: String) -> Result<Value, String> {
    remove_paired_peer(&*service.lock_sync_service_store()?, &device_id)?;
    build_sync_overview(&service)
}

#[tauri::command]
pub fn rename_sync_device(service: State<'_, Arc<SyncService>>, name: String) -> Result<Value, String> {
    let clean = rename_local_device(&*service.lock_sync_service_store()?, &name)?;
    service.update_discovery_name(&clean);
    build_sync_overview(&service)
}
