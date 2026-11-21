//! Identidade TLS desta máquina (certificado autoassinado, guardado em `local_meta`, nunca sincroniza)
//! e registro das máquinas pareadas, identificadas pela impressão digital SHA-256 do certificado.

use crate::record_store::RecordStore;
use base64::Engine;
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};

const TLS_CERT_META_KEY: &str = "tls_cert_der";
const TLS_KEY_META_KEY: &str = "tls_key_der";
const PAIRED_PEERS_META_KEY: &str = "paired_peers";
const DEVICE_NAME_META_KEY: &str = "device_name";
const CERTIFICATE_SUBJECT_NAME: &str = "escola-da-emma.local";

#[derive(Clone, Debug)]
pub struct DeviceIdentity {
    pub cert_der: Vec<u8>,
    pub key_der: Vec<u8>,
    pub fingerprint: String,
}

#[derive(Serialize, Deserialize, Clone, Debug, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct PairedPeer {
    pub device_id: String,
    pub device_name: String,
    pub fingerprint: String,
    pub last_address: Option<String>,
    pub paired_at: String,
}

pub fn resolve_local_device_name(store: &RecordStore) -> Result<String, String> {
    if let Some(name) = store.read_local_meta(DEVICE_NAME_META_KEY)? {
        return Ok(name);
    }
    Ok(std::env::var("COMPUTERNAME").ok().filter(|n| !n.trim().is_empty()).unwrap_or_else(|| "Computador da casa".into()))
}

pub fn rename_local_device(store: &RecordStore, name: &str) -> Result<String, String> {
    let clean = name.trim();
    if clean.is_empty() || clean.chars().count() > 60 || clean.chars().any(char::is_control) {
        return Err("nome do computador inválido (1 a 60 caracteres)".into());
    }
    store.write_local_meta(DEVICE_NAME_META_KEY, clean)?;
    Ok(clean.to_string())
}

pub fn certificate_fingerprint(cert_der: &[u8]) -> String {
    Sha256::digest(cert_der).iter().map(|byte| format!("{byte:02x}")).collect()
}

fn generate_device_identity() -> Result<DeviceIdentity, String> {
    let certified = rcgen::generate_simple_self_signed(vec![CERTIFICATE_SUBJECT_NAME.to_string()])
        .map_err(|e| format!("falha ao gerar certificado: {e}"))?;
    let cert_der = certified.cert.der().to_vec();
    let fingerprint = certificate_fingerprint(&cert_der);
    Ok(DeviceIdentity { cert_der, key_der: certified.signing_key.serialize_der(), fingerprint })
}

fn decode_meta_bytes(store: &RecordStore, key: &str) -> Result<Option<Vec<u8>>, String> {
    let Some(text) = store.read_local_meta(key)? else { return Ok(None) };
    base64::engine::general_purpose::STANDARD.decode(text).map(Some).map_err(|_| format!("{key} corrompido"))
}

pub fn load_or_create_device_identity(store: &RecordStore) -> Result<DeviceIdentity, String> {
    if let (Some(cert_der), Some(key_der)) = (decode_meta_bytes(store, TLS_CERT_META_KEY)?, decode_meta_bytes(store, TLS_KEY_META_KEY)?) {
        let fingerprint = certificate_fingerprint(&cert_der);
        return Ok(DeviceIdentity { cert_der, key_der, fingerprint });
    }
    let identity = generate_device_identity()?;
    let engine = base64::engine::general_purpose::STANDARD;
    store.write_local_meta(TLS_CERT_META_KEY, &engine.encode(&identity.cert_der))?;
    store.write_local_meta(TLS_KEY_META_KEY, &engine.encode(&identity.key_der))?;
    Ok(identity)
}

pub fn list_paired_peers(store: &RecordStore) -> Result<Vec<PairedPeer>, String> {
    match store.read_local_meta(PAIRED_PEERS_META_KEY)? {
        Some(text) => serde_json::from_str(&text).map_err(|e| format!("lista de pares corrompida: {e}")),
        None => Ok(Vec::new()),
    }
}

fn write_paired_peers(store: &RecordStore, peers: &[PairedPeer]) -> Result<(), String> {
    let text = serde_json::to_string(peers).map_err(|e| e.to_string())?;
    store.write_local_meta(PAIRED_PEERS_META_KEY, &text)
}

pub fn save_paired_peer(store: &RecordStore, peer: PairedPeer) -> Result<(), String> {
    let mut peers: Vec<PairedPeer> = list_paired_peers(store)?.into_iter().filter(|p| p.device_id != peer.device_id).collect();
    peers.push(peer);
    write_paired_peers(store, &peers)
}

pub fn remove_paired_peer(store: &RecordStore, device_id: &str) -> Result<bool, String> {
    let peers = list_paired_peers(store)?;
    let kept: Vec<PairedPeer> = peers.iter().filter(|p| p.device_id != device_id).cloned().collect();
    let removed = kept.len() != peers.len();
    write_paired_peers(store, &kept)?;
    Ok(removed)
}

pub fn find_peer_by_fingerprint(store: &RecordStore, fingerprint: &str) -> Result<Option<PairedPeer>, String> {
    Ok(list_paired_peers(store)?.into_iter().find(|p| p.fingerprint == fingerprint))
}

pub fn remember_peer_address(store: &RecordStore, device_id: &str, address: &str) -> Result<(), String> {
    let mut peers = list_paired_peers(store)?;
    for peer in peers.iter_mut().filter(|p| p.device_id == device_id) {
        peer.last_address = Some(address.to_string());
    }
    write_paired_peers(store, &peers)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn sample_peer(device_id: &str, fingerprint: &str) -> PairedPeer {
        PairedPeer {
            device_id: device_id.into(),
            device_name: "Notebook".into(),
            fingerprint: fingerprint.into(),
            last_address: None,
            paired_at: "2026-11-22T00:00:00.000Z".into(),
        }
    }

    #[test]
    fn identity_is_created_once_and_reloaded_identically() {
        let store = RecordStore::open_in_memory_record_store().unwrap();
        let first = load_or_create_device_identity(&store).unwrap();
        let again = load_or_create_device_identity(&store).unwrap();
        assert_eq!(first.fingerprint, again.fingerprint);
        assert_eq!(first.fingerprint.len(), 64);
    }

    #[test]
    fn paired_peers_are_saved_found_updated_and_removed() {
        let store = RecordStore::open_in_memory_record_store().unwrap();
        save_paired_peer(&store, sample_peer("nb", "aa")).unwrap();
        save_paired_peer(&store, sample_peer("nb", "bb")).unwrap();
        assert_eq!(list_paired_peers(&store).unwrap().len(), 1);
        assert!(find_peer_by_fingerprint(&store, "aa").unwrap().is_none());
        remember_peer_address(&store, "nb", "192.168.0.10:47310").unwrap();
        assert_eq!(find_peer_by_fingerprint(&store, "bb").unwrap().unwrap().last_address.as_deref(), Some("192.168.0.10:47310"));
        assert!(remove_paired_peer(&store, "nb").unwrap());
        assert!(list_paired_peers(&store).unwrap().is_empty());
    }
}
