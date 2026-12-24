//! Serviço de sincronização na LAN: escuta conexões, atende pareamento por código (uso único,
//! com validade) e sync com máquinas pareadas, e inicia sync com todas as pareadas (botão ou ciclo).
//! A primeira mensagem de cada conexão declara a intenção: `Sync` ou `Pair`.

use crate::character_pack::remove_stored_pack;
use crate::record_store::RecordStore;
use crate::school_reset::apply_school_reset_marker;
use crate::school_rules::iso_timestamp_now;
use crate::sync_discovery::{DiscoveredPeer, LanDiscovery};
use crate::sync_identity::{
    find_peer_by_fingerprint, list_paired_peers, remember_peer_address, resolve_local_device_name, save_paired_peer, DeviceIdentity,
    PairedPeer,
};
use crate::sync_pairing::{is_valid_pairing_code, run_pairing_as_initiator, run_pairing_as_responder, LocalPairingInfo};
use crate::sync_protocol::{read_framed_json, run_sync_session, write_framed_json, SyncContext, SyncReport, SyncRole};
use crate::sync_transport::{accept_sync_peer, build_sync_client_config, build_sync_server_config, connect_sync_peer, PeerTrust, SYNC_TCP_PORT};
use serde::{Deserialize, Serialize};
use std::collections::BTreeSet;
use std::net::SocketAddr;
use std::sync::{Arc, Mutex, MutexGuard};
use std::time::{Duration, Instant};
use tokio::net::{TcpListener, TcpStream};

const PAIRING_WINDOW: Duration = Duration::from_secs(180);
const INCOMING_HANDSHAKE_TIMEOUT: Duration = Duration::from_secs(10);
const PERIODIC_SYNC_INTERVAL: Duration = Duration::from_secs(300);
const STARTUP_SYNC_DELAY: Duration = Duration::from_secs(15);

#[derive(Serialize, Deserialize, Debug)]
#[serde(rename_all = "camelCase")]
enum ConnectionIntent {
    Sync,
    Pair,
}

#[derive(Serialize, Clone, Debug)]
#[serde(rename_all = "camelCase")]
pub struct PeerSyncResult {
    pub device_id: String,
    pub device_name: String,
    pub ok: bool,
    pub message: String,
    pub report: Option<SyncReport>,
}

#[derive(Serialize, Clone, Debug)]
#[serde(rename_all = "camelCase")]
pub struct SyncOutcome {
    pub finished_at: String,
    pub peers: Vec<PeerSyncResult>,
}

struct PendingPairing {
    code: String,
    expires_at: Instant,
}

pub type SchoolDataChangedNotifier = Arc<dyn Fn() + Send + Sync>;

pub struct SyncService {
    pub ctx: SyncContext,
    pub identity: DeviceIdentity,
    notify_school_data_changed: SchoolDataChangedNotifier,
    pending_pairing: Mutex<Option<PendingPairing>>,
    last_outcome: Mutex<Option<SyncOutcome>>,
    discovery: Option<Arc<LanDiscovery>>,
}

impl SyncService {
    pub fn new(ctx: SyncContext, identity: DeviceIdentity, notify_school_data_changed: SchoolDataChangedNotifier) -> Self {
        SyncService {
            ctx,
            identity,
            notify_school_data_changed,
            pending_pairing: Mutex::new(None),
            last_outcome: Mutex::new(None),
            discovery: None,
        }
    }

    pub fn with_discovery(mut self, discovery: Option<Arc<LanDiscovery>>) -> Self {
        self.discovery = discovery;
        self
    }

    pub fn list_discovered_peers(&self) -> Vec<DiscoveredPeer> {
        self.discovery.as_ref().map(|d| d.list_discovered_peers()).unwrap_or_default()
    }

    pub fn discovered_address_for(&self, device_id: &str) -> Option<String> {
        self.discovery.as_ref().and_then(|d| d.find_peer_address(device_id))
    }

    pub fn update_discovery_name(&self, name: &str) {
        if let Some(d) = &self.discovery {
            d.update_device_name(name);
        }
    }

    pub fn lock_sync_service_store(&self) -> Result<MutexGuard<'_, RecordStore>, String> {
        self.ctx.store.lock().map_err(|_| "banco local indisponível".to_string())
    }

    /// Depois de receber dados: um recomeço feito no outro computador apaga aqui o que é mais velho
    /// que ele (ver `school_reset`), e os pacotes apagados saem do disco.
    fn apply_received_reset(&self) {
        let removed = self.lock_sync_service_store().and_then(|mut store| apply_school_reset_marker(&mut store));
        match removed {
            Ok(pack_ids) => pack_ids.iter().for_each(|id| {
                let _ = remove_stored_pack(&self.ctx.characters_dir, id);
            }),
            Err(err) => log::warn!("recomeço recebido não aplicado: {err}"),
        }
    }

    fn paired_fingerprints(&self) -> Result<BTreeSet<String>, String> {
        Ok(list_paired_peers(&*self.lock_sync_service_store()?)?.into_iter().map(|p| p.fingerprint).collect())
    }

    pub fn open_pairing_window(&self, code: String) -> Duration {
        *self.pending_pairing.lock().unwrap_or_else(|e| e.into_inner()) = Some(PendingPairing { code, expires_at: Instant::now() + PAIRING_WINDOW });
        PAIRING_WINDOW
    }

    pub fn close_pairing_window(&self) {
        *self.pending_pairing.lock().unwrap_or_else(|e| e.into_inner()) = None;
    }

    pub fn pairing_window_status(&self) -> Option<(String, Duration)> {
        let guard = self.pending_pairing.lock().unwrap_or_else(|e| e.into_inner());
        let pending = guard.as_ref()?;
        let remaining = pending.expires_at.checked_duration_since(Instant::now())?;
        Some((pending.code.clone(), remaining))
    }

    fn take_pairing_code_if_active(&self) -> Option<String> {
        let pending = self.pending_pairing.lock().unwrap_or_else(|e| e.into_inner()).take()?;
        (pending.expires_at > Instant::now()).then_some(pending.code)
    }

    fn local_pairing_info(&self, peer_fingerprint: &str) -> Result<LocalPairingInfo, String> {
        let store = self.lock_sync_service_store()?;
        Ok(LocalPairingInfo {
            device_id: store.device_id().to_string(),
            device_name: resolve_local_device_name(&store)?,
            own_fingerprint: self.identity.fingerprint.clone(),
            peer_fingerprint: peer_fingerprint.to_string(),
        })
    }

    pub fn last_sync_outcome(&self) -> Option<SyncOutcome> {
        self.last_outcome.lock().unwrap_or_else(|e| e.into_inner()).clone()
    }

    fn record_sync_outcome(&self, outcome: SyncOutcome) {
        *self.last_outcome.lock().unwrap_or_else(|e| e.into_inner()) = Some(outcome);
    }
}

fn peer_listen_address(remote: SocketAddr) -> String {
    format!("{}:{SYNC_TCP_PORT}", remote.ip())
}

pub fn normalize_peer_address(address: &str) -> Result<String, String> {
    let trimmed = address.trim();
    if trimmed.is_empty() || trimmed.contains(char::is_whitespace) {
        return Err("informe o endereço IP do outro computador".into());
    }
    Ok(if trimmed.contains(':') { trimmed.to_string() } else { format!("{trimmed}:{SYNC_TCP_PORT}") })
}

async fn answer_incoming_pairing<S>(service: &SyncService, tls: &mut S, peer_fingerprint: &str, remote: SocketAddr) -> Result<(), String>
where
    S: tokio::io::AsyncRead + tokio::io::AsyncWrite + Unpin,
{
    let code = service.take_pairing_code_if_active().ok_or("nenhum pareamento aberto neste computador")?;
    let local = service.local_pairing_info(peer_fingerprint)?;
    let mut peer = run_pairing_as_responder(tls, &code, &local).await?;
    peer.last_address = Some(peer_listen_address(remote));
    save_paired_peer(&*service.lock_sync_service_store()?, peer)?;
    (service.notify_school_data_changed)();
    Ok(())
}

async fn answer_incoming_sync<S>(service: &SyncService, tls: &mut S, peer_fingerprint: &str, remote: SocketAddr) -> Result<(), String>
where
    S: tokio::io::AsyncRead + tokio::io::AsyncWrite + Unpin,
{
    let peer = {
        let store = service.lock_sync_service_store()?;
        let peer = find_peer_by_fingerprint(&store, peer_fingerprint)?.ok_or("máquina não pareada")?;
        remember_peer_address(&store, &peer.device_id, &peer_listen_address(remote))?;
        peer
    };
    let report = run_sync_session(tls, &service.ctx, &peer.device_id, SyncRole::Responder).await?;
    if report.received_records + report.received_media + report.received_pack_assets > 0 {
        service.apply_received_reset();
        (service.notify_school_data_changed)();
    }
    Ok(())
}

async fn handle_incoming_sync_connection(service: Arc<SyncService>, tcp: TcpStream, remote: SocketAddr) -> Result<(), String> {
    let trust = if service.pairing_window_status().is_some() { PeerTrust::AnyForPairing } else { PeerTrust::Pinned(service.paired_fingerprints()?) };
    let config = build_sync_server_config(&service.identity, trust)?;
    let (mut tls, peer_fingerprint) = tokio::time::timeout(INCOMING_HANDSHAKE_TIMEOUT, accept_sync_peer(tcp, config))
        .await
        .map_err(|_| "tempo esgotado no início da conexão".to_string())??;
    match read_framed_json::<_, ConnectionIntent>(&mut tls).await? {
        ConnectionIntent::Pair => answer_incoming_pairing(&service, &mut tls, &peer_fingerprint, remote).await,
        ConnectionIntent::Sync => answer_incoming_sync(&service, &mut tls, &peer_fingerprint, remote).await,
    }
}

pub async fn bind_sync_listener(bind_address: &str) -> Result<TcpListener, String> {
    TcpListener::bind(bind_address).await.map_err(|e| format!("não foi possível abrir a porta de sincronização ({bind_address}): {e}"))
}

pub async fn serve_sync_listener(service: Arc<SyncService>, listener: TcpListener) {
    loop {
        let Ok((tcp, remote)) = listener.accept().await else { continue };
        let connection_service = service.clone();
        tokio::spawn(async move {
            if let Err(err) = handle_incoming_sync_connection(connection_service, tcp, remote).await {
                log::warn!("conexão de sincronização de {remote} falhou: {err}");
            }
        });
    }
}

pub async fn pair_with_remote_device(service: &SyncService, address: &str, code: &str) -> Result<PairedPeer, String> {
    if !is_valid_pairing_code(code) {
        return Err("o código tem 6 números".into());
    }
    let address = normalize_peer_address(address)?;
    let config = build_sync_client_config(&service.identity, PeerTrust::AnyForPairing)?;
    let (mut tls, peer_fingerprint) = connect_sync_peer(&address, config).await?;
    if peer_fingerprint == service.identity.fingerprint {
        return Err("este é o próprio computador: informe o IP do outro".into());
    }
    write_framed_json(&mut tls, &ConnectionIntent::Pair).await?;
    let mut peer = run_pairing_as_initiator(&mut tls, code, &service.local_pairing_info(&peer_fingerprint)?).await?;
    peer.last_address = Some(address);
    save_paired_peer(&*service.lock_sync_service_store()?, peer.clone())?;
    Ok(peer)
}

async fn connect_and_sync_peer(service: &SyncService, peer: &PairedPeer, address: &str) -> Result<SyncReport, String> {
    let trust = PeerTrust::Pinned(BTreeSet::from([peer.fingerprint.clone()]));
    let (mut tls, _) = connect_sync_peer(address, build_sync_client_config(&service.identity, trust)?).await?;
    write_framed_json(&mut tls, &ConnectionIntent::Sync).await?;
    run_sync_session(&mut tls, &service.ctx, &peer.device_id, SyncRole::Initiator).await
}

fn candidate_addresses_for_peer(service: &SyncService, peer: &PairedPeer) -> Vec<String> {
    let mut addrs = Vec::new();
    if let Some(found) = service.discovered_address_for(&peer.device_id) {
        addrs.push(found);
    }
    if let Some(last) = &peer.last_address {
        if !addrs.contains(last) {
            addrs.push(last.clone());
        }
    }
    addrs
}

async fn sync_with_one_peer(service: &SyncService, peer: &PairedPeer) -> PeerSyncResult {
    let candidates = candidate_addresses_for_peer(service, peer);
    let mut outcome: Result<SyncReport, String> = Err("endereço desconhecido: ligue os dois na rede ou pareie de novo".into());
    for address in candidates {
        match connect_and_sync_peer(service, peer, &address).await {
            Ok(report) => {
                if peer.last_address.as_deref() != Some(address.as_str()) {
                    if let Ok(store) = service.lock_sync_service_store() {
                        let _ = remember_peer_address(&store, &peer.device_id, &address);
                    }
                }
                outcome = Ok(report);
                break;
            }
            Err(err) => outcome = Err(err),
        }
    }
    let (ok, message, report) = match outcome {
        Ok(report) => (true, "sincronizado".to_string(), Some(report)),
        Err(err) => (false, err, None),
    };
    PeerSyncResult { device_id: peer.device_id.clone(), device_name: peer.device_name.clone(), ok, message, report }
}

pub async fn sync_with_all_paired_peers(service: &SyncService) -> Result<SyncOutcome, String> {
    let peers = list_paired_peers(&*service.lock_sync_service_store()?)?;
    let mut results = Vec::new();
    for peer in &peers {
        results.push(sync_with_one_peer(service, peer).await);
    }
    let received_anything = results
        .iter()
        .filter_map(|r| r.report.as_ref())
        .any(|r| r.received_records + r.received_media + r.received_pack_assets > 0);
    if received_anything {
        service.apply_received_reset();
        (service.notify_school_data_changed)();
    }
    let outcome = SyncOutcome { finished_at: iso_timestamp_now(), peers: results };
    service.record_sync_outcome(outcome.clone());
    Ok(outcome)
}

pub async fn run_periodic_sync_loop(service: Arc<SyncService>) {
    tokio::time::sleep(STARTUP_SYNC_DELAY).await;
    loop {
        if let Err(err) = sync_with_all_paired_peers(&service).await {
            log::warn!("sincronização periódica falhou: {err}");
        }
        tokio::time::sleep(PERIODIC_SYNC_INTERVAL).await;
    }
}

#[cfg(test)]
#[path = "sync_service_tests.rs"]
mod tests;
