//! Comandos Tauri da sincronização entre computadores (seção da aba Manutenção).

use escola_core::sync_identity::{list_paired_peers, remove_paired_peer, rename_local_device, resolve_local_device_name};
use escola_core::sync_pairing::generate_pairing_code;
use escola_core::sync_service::{pair_with_remote_device, sync_with_all_paired_peers, SyncService};
use escola_core::sync_transport::SYNC_TCP_PORT;
use serde_json::{json, Value};
use std::collections::BTreeSet;
use std::sync::Arc;
use tauri::State;

pub const FINGERPRINT_PREVIEW_CHARS: usize = 16;

/// IP da interface usada pela rota padrão (a rede de casa). UDP `connect` não envia pacotes:
/// só pergunta ao sistema qual interface usaria. Adaptadores virtuais (WSL, VirtualBox) ficam de fora.
fn detect_primary_lan_ipv4() -> Option<String> {
    let socket = std::net::UdpSocket::bind("0.0.0.0:0").ok()?;
    socket.connect("192.0.2.1:9").ok()?;
    let ip = socket.local_addr().ok()?.ip();
    (ip.is_ipv4() && !ip.is_loopback() && !ip.is_unspecified()).then(|| ip.to_string())
}

fn list_local_ipv4_addresses() -> Vec<String> {
    let mut addresses: Vec<String> = if_addrs::get_if_addrs()
        .map(|interfaces| {
            interfaces
                .into_iter()
                .filter(|iface| !iface.is_loopback() && iface.ip().is_ipv4())
                .map(|iface| iface.ip().to_string())
                .collect()
        })
        .unwrap_or_default();
    addresses.sort();
    addresses.dedup();
    addresses
}

fn build_sync_overview(service: &SyncService) -> Result<Value, String> {
    let store = service.lock_sync_service_store()?;
    let pairing = service
        .pairing_window_status()
        .map(|(code, remaining)| json!({ "code": code, "expiresInSeconds": remaining.as_secs() }));
    let primary_address = detect_primary_lan_ipv4();
    let other_addresses: Vec<String> = list_local_ipv4_addresses().into_iter().filter(|ip| Some(ip) != primary_address.as_ref()).collect();
    let peers = list_paired_peers(&store)?;
    let paired_ids: BTreeSet<&str> = peers.iter().map(|p| p.device_id.as_str()).collect();
    let discovered_peers: Vec<_> = service
        .list_discovered_peers()
        .into_iter()
        .filter(|d| !paired_ids.contains(d.device_id.as_str()))
        .collect();
    Ok(json!({
        "deviceName": resolve_local_device_name(&store)?,
        "fingerprint": &service.identity.fingerprint[..FINGERPRINT_PREVIEW_CHARS],
        "primaryAddress": primary_address,
        "otherAddresses": other_addresses,
        "port": SYNC_TCP_PORT,
        "peers": peers,
        "discoveredPeers": discovered_peers,
        "pairing": pairing,
        "lastOutcome": service.last_sync_outcome()
    }))
}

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
