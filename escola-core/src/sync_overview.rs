//! Visão geral da sincronização que as duas telas mostram (app dos pais e ajustes do jogo):
//! nome e endereços deste computador, pares, computadores achados na rede, código e último resultado.

use crate::sync_identity::{list_paired_peers, resolve_local_device_name};
use crate::sync_service::SyncService;
use crate::sync_transport::SYNC_TCP_PORT;
use serde_json::{json, Value};
use std::collections::BTreeSet;

pub const FINGERPRINT_PREVIEW_CHARS: usize = 16;

/// IP da interface usada pela rota padrão (a rede de casa). UDP `connect` não envia pacotes:
/// só pergunta ao sistema qual interface usaria. Adaptadores virtuais (WSL, VirtualBox) ficam de fora.
pub fn detect_primary_lan_ipv4() -> Option<String> {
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

pub fn build_sync_overview(service: &SyncService) -> Result<Value, String> {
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
