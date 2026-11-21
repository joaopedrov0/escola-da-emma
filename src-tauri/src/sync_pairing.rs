//! Pareamento por código de 6 dígitos (SPAKE2) sobre uma conexão TLS em modo `AnyForPairing`.
//! As identidades do SPAKE2 são as impressões digitais vistas no TLS: um intermediário com outro
//! certificado gera chaves diferentes e o pareamento falha mesmo conhecendo o código. A troca não
//! revela nada que permita testar códigos offline; cada código vale para uma única tentativa.

use crate::school_rules::iso_timestamp_now;
use crate::sync_identity::PairedPeer;
use crate::sync_protocol::{read_framed_json, write_framed_json};
use base64::Engine;
use hmac::{Hmac, KeyInit, Mac};
use serde::{Deserialize, Serialize};
use sha2::Sha256;
use spake2::{Ed25519Group, Identity, Password, Spake2};
use tokio::io::{AsyncRead, AsyncWrite};

const WRONG_CODE_MESSAGE: &str = "código de pareamento incorreto (ou a conexão foi interceptada)";
const INITIATOR_MAC_LABEL: &str = "escola-pareamento-iniciador";
const RESPONDER_MAC_LABEL: &str = "escola-pareamento-respondedor";

#[derive(Serialize, Deserialize, Debug)]
#[serde(tag = "type", rename_all = "camelCase", rename_all_fields = "camelCase")]
pub enum PairingMessage {
    Start { device_id: String, device_name: String, spake_message: String },
    Reply { device_id: String, device_name: String, spake_message: String },
    Confirm { mac: String },
    Failed { reason: String },
}

pub struct LocalPairingInfo {
    pub device_id: String,
    pub device_name: String,
    pub own_fingerprint: String,
    pub peer_fingerprint: String,
}

struct PeerAnnouncement {
    device_id: String,
    device_name: String,
    spake_message: Vec<u8>,
}

pub fn generate_pairing_code() -> String {
    format!("{:06}", uuid::Uuid::new_v4().as_u128() % 1_000_000)
}

pub fn is_valid_pairing_code(code: &str) -> bool {
    code.len() == 6 && code.chars().all(|c| c.is_ascii_digit())
}

fn is_valid_peer_label(value: &str) -> bool {
    !value.trim().is_empty() && value.chars().count() <= 100 && !value.chars().any(char::is_control)
}

fn decode_pairing_bytes(text: &str) -> Result<Vec<u8>, String> {
    base64::engine::general_purpose::STANDARD.decode(text).map_err(|_| "mensagem de pareamento corrompida".to_string())
}

fn encode_pairing_bytes(bytes: &[u8]) -> String {
    base64::engine::general_purpose::STANDARD.encode(bytes)
}

fn build_pairing_transcript(parts: [&str; 6]) -> Vec<u8> {
    parts.join("\u{0}").into_bytes()
}

fn new_pairing_mac(key: &[u8], label: &str, transcript: &[u8]) -> Hmac<Sha256> {
    let mut mac = <Hmac<Sha256> as KeyInit>::new_from_slice(key).expect("HMAC aceita chave de qualquer tamanho");
    mac.update(label.as_bytes());
    mac.update(transcript);
    mac
}

fn compute_pairing_mac(key: &[u8], label: &str, transcript: &[u8]) -> String {
    encode_pairing_bytes(&new_pairing_mac(key, label, transcript).finalize().into_bytes())
}

fn verify_pairing_mac(key: &[u8], label: &str, transcript: &[u8], received: &str) -> Result<(), String> {
    let received_bytes = decode_pairing_bytes(received)?;
    new_pairing_mac(key, label, transcript).verify_slice(&received_bytes).map_err(|_| WRONG_CODE_MESSAGE.to_string())
}

fn start_pairing_spake(code: &str, local: &LocalPairingInfo, is_initiator: bool) -> (Spake2<Ed25519Group>, Vec<u8>) {
    let password = Password::new(code.as_bytes());
    let (id_a, id_b) = if is_initiator {
        (&local.own_fingerprint, &local.peer_fingerprint)
    } else {
        (&local.peer_fingerprint, &local.own_fingerprint)
    };
    let (identity_a, identity_b) = (Identity::new(id_a.as_bytes()), Identity::new(id_b.as_bytes()));
    if is_initiator {
        Spake2::<Ed25519Group>::start_a(&password, &identity_a, &identity_b)
    } else {
        Spake2::<Ed25519Group>::start_b(&password, &identity_a, &identity_b)
    }
}

fn parse_peer_announcement(message: PairingMessage, expect_start: bool) -> Result<PeerAnnouncement, String> {
    let (device_id, device_name, spake_message) = match (message, expect_start) {
        (PairingMessage::Start { device_id, device_name, spake_message }, true) => (device_id, device_name, spake_message),
        (PairingMessage::Reply { device_id, device_name, spake_message }, false) => (device_id, device_name, spake_message),
        (PairingMessage::Failed { reason }, _) => return Err(reason),
        _ => return Err("resposta inesperada durante o pareamento".into()),
    };
    if !is_valid_peer_label(&device_id) || !is_valid_peer_label(&device_name) {
        return Err("a outra máquina enviou uma identificação inválida".into());
    }
    Ok(PeerAnnouncement { device_id, device_name, spake_message: decode_pairing_bytes(&spake_message)? })
}

fn build_paired_peer(local: &LocalPairingInfo, peer: PeerAnnouncement) -> PairedPeer {
    PairedPeer {
        device_id: peer.device_id,
        device_name: peer.device_name.trim().to_string(),
        fingerprint: local.peer_fingerprint.clone(),
        last_address: None,
        paired_at: iso_timestamp_now(),
    }
}

async fn send_pairing_failure<S: AsyncWrite + Unpin>(stream: &mut S, reason: &str) -> String {
    let _ = write_framed_json(stream, &PairingMessage::Failed { reason: reason.to_string() }).await;
    reason.to_string()
}

pub async fn run_pairing_as_initiator<S: AsyncRead + AsyncWrite + Unpin>(stream: &mut S, code: &str, local: &LocalPairingInfo) -> Result<PairedPeer, String> {
    let (spake, outbound) = start_pairing_spake(code, local, true);
    let start = PairingMessage::Start { device_id: local.device_id.clone(), device_name: local.device_name.clone(), spake_message: encode_pairing_bytes(&outbound) };
    write_framed_json(stream, &start).await?;
    let peer = parse_peer_announcement(read_framed_json(stream).await?, false)?;
    let key = spake.finish(&peer.spake_message).map_err(|_| WRONG_CODE_MESSAGE.to_string())?;
    let transcript = build_pairing_transcript([
        &local.own_fingerprint, &local.peer_fingerprint, &local.device_id, &peer.device_id, &local.device_name, &peer.device_name,
    ]);
    write_framed_json(stream, &PairingMessage::Confirm { mac: compute_pairing_mac(&key, INITIATOR_MAC_LABEL, &transcript) }).await?;
    match read_framed_json(stream).await? {
        PairingMessage::Confirm { mac } => verify_pairing_mac(&key, RESPONDER_MAC_LABEL, &transcript, &mac)?,
        PairingMessage::Failed { reason } => return Err(reason),
        _ => return Err("resposta inesperada durante o pareamento".into()),
    }
    Ok(build_paired_peer(local, peer))
}

pub async fn run_pairing_as_responder<S: AsyncRead + AsyncWrite + Unpin>(stream: &mut S, code: &str, local: &LocalPairingInfo) -> Result<PairedPeer, String> {
    let peer = parse_peer_announcement(read_framed_json(stream).await?, true)?;
    let (spake, outbound) = start_pairing_spake(code, local, false);
    let reply = PairingMessage::Reply { device_id: local.device_id.clone(), device_name: local.device_name.clone(), spake_message: encode_pairing_bytes(&outbound) };
    write_framed_json(stream, &reply).await?;
    let Ok(key) = spake.finish(&peer.spake_message) else { return Err(send_pairing_failure(stream, WRONG_CODE_MESSAGE).await) };
    let transcript = build_pairing_transcript([
        &local.peer_fingerprint, &local.own_fingerprint, &peer.device_id, &local.device_id, &peer.device_name, &local.device_name,
    ]);
    let incoming_mac = match read_framed_json(stream).await? {
        PairingMessage::Confirm { mac } => mac,
        _ => return Err("resposta inesperada durante o pareamento".into()),
    };
    if verify_pairing_mac(&key, INITIATOR_MAC_LABEL, &transcript, &incoming_mac).is_err() {
        return Err(send_pairing_failure(stream, WRONG_CODE_MESSAGE).await);
    }
    write_framed_json(stream, &PairingMessage::Confirm { mac: compute_pairing_mac(&key, RESPONDER_MAC_LABEL, &transcript) }).await?;
    Ok(build_paired_peer(local, peer))
}

#[cfg(test)]
#[path = "sync_pairing_tests.rs"]
mod tests;
