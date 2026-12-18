//! Descoberta automática de outros computadores da Escola da Emma na rede local via mDNS/DNS-SD.
//! Apenas anuncia presença e sugere IPs; toda confiança e criptografia seguem no TLS 1.3 + SPAKE2.

use crate::sync_protocol::SYNC_PROTOCOL_VERSION;
use mdns_sd::{ServiceDaemon, ServiceEvent, ServiceInfo};
use serde::Serialize;
use std::collections::{BTreeMap, HashMap};
use std::net::Ipv4Addr;
use std::sync::{Arc, Mutex};
use std::time::Duration;

const MDNS_SERVICE_TYPE: &str = "_escoladaemma._tcp.local.";
const MAX_INSTANCE_NAME_BYTES: usize = 63;

#[derive(Serialize, Clone, Debug, PartialEq, Eq)]
#[serde(rename_all = "camelCase")]
pub struct DiscoveredPeer {
    pub device_id: String,
    pub device_name: String,
    pub address: String,
    pub fingerprint_preview: String,
}

#[derive(Default)]
struct DiscoveryRegistry {
    peers_by_device: BTreeMap<String, DiscoveredPeer>,
    device_by_fullname: HashMap<String, String>,
}

pub struct LanDiscovery {
    daemon: ServiceDaemon,
    device_id: String,
    fingerprint_preview: String,
    port: u16,
    registered_fullname: Mutex<Option<String>>,
    registry: Arc<Mutex<DiscoveryRegistry>>,
}

pub fn build_instance_name(device_name: &str, device_id: &str) -> String {
    let suffix: String = device_id.chars().filter(|c| c.is_ascii_alphanumeric()).take(8).collect();
    let clean_name: String = device_name
        .trim()
        .chars()
        .map(|c| if c.is_control() || c == '.' { ' ' } else { c })
        .collect::<String>()
        .split_whitespace()
        .collect::<Vec<_>>()
        .join(" ");
    let base = if clean_name.is_empty() { "Escola" } else { clean_name.as_str() };
    let tail = if suffix.is_empty() { String::new() } else { format!(" [{suffix}]") };
    let max_prefix = MAX_INSTANCE_NAME_BYTES.saturating_sub(tail.len());
    let mut prefix = String::new();
    for ch in base.chars() {
        if prefix.len() + ch.len_utf8() > max_prefix {
            break;
        }
        prefix.push(ch);
    }
    format!("{}{tail}", prefix.trim_end())
}

pub fn select_best_ipv4(addrs: impl IntoIterator<Item = Ipv4Addr>) -> Option<Ipv4Addr> {
    let mut candidates: Vec<Ipv4Addr> = addrs
        .into_iter()
        .filter(|ip| !ip.is_loopback() && !ip.is_unspecified() && !ip.is_link_local() && !ip.is_multicast())
        .collect();
    candidates.sort_by_key(|ip| {
        let octets = ip.octets();
        let is_rfc1918 = octets[0] == 192 && octets[1] == 168
            || octets[0] == 10
            || (octets[0] == 172 && (16..=31).contains(&octets[1]));
        (!is_rfc1918, octets)
    });
    candidates.into_iter().next()
}

pub fn parse_discovered_peer<'a, F>(own_device_id: &str, port: u16, addrs: impl IntoIterator<Item = Ipv4Addr>, prop: F) -> Option<DiscoveredPeer>
where
    F: Fn(&str) -> Option<&'a str>,
{
    let device_id = prop("device_id")?.trim();
    if device_id.is_empty() || device_id == own_device_id {
        return None;
    }
    let device_name = prop("device_name").map(str::trim).filter(|s| !s.is_empty())?.to_string();
    let fingerprint_preview = prop("fp").map(str::trim).filter(|s| !s.is_empty())?.to_string();
    let ip = select_best_ipv4(addrs)?;
    Some(DiscoveredPeer {
        device_id: device_id.to_string(),
        device_name,
        address: format!("{ip}:{port}"),
        fingerprint_preview,
    })
}

fn build_service_info(device_id: &str, device_name: &str, fp_preview: &str, port: u16) -> Result<ServiceInfo, String> {
    let instance = build_instance_name(device_name, device_id);
    let short_id: String = device_id.chars().filter(|c| c.is_ascii_alphanumeric()).take(12).collect();
    let host_name = format!("escola-{}.local.", if short_id.is_empty() { "host" } else { &short_id });
    let proto = SYNC_PROTOCOL_VERSION.to_string();
    let props = [
        ("device_id", device_id),
        ("device_name", device_name.trim()),
        ("fp", fp_preview),
        ("proto", proto.as_str()),
    ];
    ServiceInfo::new(MDNS_SERVICE_TYPE, &instance, &host_name, (), port, props.as_slice())
        .map(|info| info.enable_addr_auto())
        .map_err(|e| format!("falha ao montar anúncio mDNS: {e}"))
}

fn handle_mdns_event(event: ServiceEvent, own_id: &str, registry: &Mutex<DiscoveryRegistry>) {
    let Ok(mut guard) = registry.lock() else { return };
    match event {
        ServiceEvent::ServiceResolved(resolved) => {
            let fullname = resolved.get_fullname().to_string();
            let addrs = resolved.get_addresses_v4();
            let peer = parse_discovered_peer(own_id, resolved.get_port(), addrs, |k| resolved.get_property_val_str(k));
            if let Some(peer) = peer {
                guard.device_by_fullname.insert(fullname, peer.device_id.clone());
                guard.peers_by_device.insert(peer.device_id.clone(), peer);
            }
        }
        ServiceEvent::ServiceRemoved(_, fullname) => {
            if let Some(device_id) = guard.device_by_fullname.remove(&fullname) {
                guard.peers_by_device.remove(&device_id);
            }
        }
        _ => {}
    }
}

fn spawn_browse_loop(daemon: &ServiceDaemon, own_id: String, registry: Arc<Mutex<DiscoveryRegistry>>) -> Result<(), String> {
    let receiver = daemon.browse(MDNS_SERVICE_TYPE).map_err(|e| format!("falha ao procurar na LAN: {e}"))?;
    std::thread::spawn(move || {
        while let Ok(event) = receiver.recv() {
            if matches!(event, ServiceEvent::SearchStopped(_)) {
                break;
            }
            handle_mdns_event(event, &own_id, &registry);
        }
    });
    Ok(())
}

impl LanDiscovery {
    pub fn start(device_id: String, device_name: String, fingerprint_preview: String, port: u16) -> Option<Arc<Self>> {
        let daemon = match ServiceDaemon::new() {
            Ok(d) => d,
            Err(err) => {
                log::warn!("descoberta automática na rede indisponível: {err}");
                return None;
            }
        };
        let registry = Arc::new(Mutex::new(DiscoveryRegistry::default()));
        if let Err(err) = spawn_browse_loop(&daemon, device_id.clone(), registry.clone()) {
            log::warn!("{err}");
        }
        let discovery = Arc::new(LanDiscovery {
            daemon,
            device_id,
            fingerprint_preview,
            port,
            registered_fullname: Mutex::new(None),
            registry,
        });
        discovery.update_device_name(&device_name);
        Some(discovery)
    }

    pub fn update_device_name(&self, new_name: &str) {
        let mut current = self.registered_fullname.lock().unwrap_or_else(|e| e.into_inner());
        if let Some(previous) = current.take() {
            let _ = self.daemon.unregister(&previous);
        }
        match build_service_info(&self.device_id, new_name, &self.fingerprint_preview, self.port) {
            Ok(info) => {
                let fullname = info.get_fullname().to_string();
                if let Err(err) = self.daemon.register(info) {
                    log::warn!("não foi possível anunciar o computador na rede: {err}");
                } else {
                    *current = Some(fullname);
                }
            }
            Err(err) => log::warn!("{err}"),
        }
    }

    pub fn list_discovered_peers(&self) -> Vec<DiscoveredPeer> {
        let guard = self.registry.lock().unwrap_or_else(|e| e.into_inner());
        let mut peers: Vec<DiscoveredPeer> = guard.peers_by_device.values().cloned().collect();
        peers.sort_by(|a, b| a.device_name.cmp(&b.device_name).then_with(|| a.device_id.cmp(&b.device_id)));
        peers
    }

    pub fn find_peer_address(&self, device_id: &str) -> Option<String> {
        let guard = self.registry.lock().unwrap_or_else(|e| e.into_inner());
        guard.peers_by_device.get(device_id).map(|p| p.address.clone())
    }

    /// Para o daemon mDNS e espera a confirmação (até `timeout`). O jogo no Godot carrega o
    /// núcleo como biblioteca e precisa disso: no Windows, uma thread que ainda roda quando a
    /// biblioteca é descarregada derruba o processo na saída.
    pub fn shutdown_and_wait(&self, timeout: Duration) {
        if let Ok(status) = self.daemon.shutdown() {
            let _ = status.recv_timeout(timeout);
        }
    }
}

/// Espera no máximo isto pelo daemon mDNS ao soltar a descoberta (normalmente é imediato).
const DROP_SHUTDOWN_WAIT: Duration = Duration::from_millis(500);

impl Drop for LanDiscovery {
    fn drop(&mut self) {
        self.shutdown_and_wait(DROP_SHUTDOWN_WAIT);
    }
}

#[cfg(test)]
#[path = "sync_discovery_tests.rs"]
mod tests;
