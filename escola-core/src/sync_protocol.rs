//! Protocolo de sincronização entre duas máquinas pareadas, sobre qualquer canal assíncrono
//! (TLS na prática). Mensagens JSON com prefixo de tamanho (u32 big-endian).
//! Os papéis alternam (iniciador/respondedor nunca escrevem dados grandes ao mesmo tempo),
//! o que evita travamento quando o canal enche.

use crate::character_pack::{is_safe_identifier, is_safe_image_name, MAX_FILE_BYTES};
use crate::character_pack_sync::{
    apply_character_pack_records, list_missing_pack_assets, materialize_received_pack_assets, read_pack_asset_for_sync, PackAssetRef,
};
use crate::media_store::{is_safe_upload_name, list_upload_names, store_received_upload};
use crate::record_store::{RecordStore, StoredRecord, RECORD_SCHEMA_VERSION};
use base64::Engine;
use serde::de::DeserializeOwned;
use serde::{Deserialize, Serialize};
use std::collections::{BTreeMap, BTreeSet};
use std::path::PathBuf;
use std::sync::{Arc, Mutex, MutexGuard};
use tokio::io::{AsyncRead, AsyncReadExt, AsyncWrite, AsyncWriteExt};

pub const SYNC_PROTOCOL_VERSION: u32 = 2;
const MAX_FRAME_BYTES: usize = 40 * 1024 * 1024;
const MAX_MEDIA_PER_SESSION: usize = 2000;
const MAX_PACK_ASSETS_PER_SESSION: usize = 500;

#[derive(Serialize, Deserialize, Debug)]
#[serde(tag = "type", rename_all = "camelCase", rename_all_fields = "camelCase")]
pub enum SyncMessage {
    Hello {
        device_id: String,
        protocol_version: u32,
        schema_version: u32,
        cursor_for_you: Option<String>,
        upload_names: Vec<String>,
    },
    Changes { records: Vec<StoredRecord> },
    RequestMedia { names: Vec<String> },
    MediaFile { name: String, data_base64: String },
    MediaDone,
    RequestPackAssets { assets: Vec<PackAssetRef> },
    PackAssetFile { pack_id: String, file_name: String, data_base64: String },
    PackAssetsDone,
    Refused { reason: String },
}

#[derive(Clone)]
pub struct SyncContext {
    pub store: Arc<Mutex<RecordStore>>,
    pub uploads_dir: PathBuf,
    pub characters_dir: PathBuf,
}

#[derive(Debug, Default, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct SyncReport {
    pub peer_device_id: String,
    pub received_records: usize,
    pub sent_records: usize,
    pub received_media: usize,
    pub sent_media: usize,
    pub received_pack_assets: usize,
    pub sent_pack_assets: usize,
}

#[derive(Clone, Copy, Debug)]
pub enum SyncRole {
    Initiator,
    Responder,
}

struct PeerHello {
    cursor_for_you: Option<String>,
    upload_names: Vec<String>,
}

fn sync_io_error(err: std::io::Error) -> String {
    format!("conexão de sincronização falhou: {err}")
}

pub async fn write_framed_json<W: AsyncWrite + Unpin, T: Serialize>(writer: &mut W, message: &T) -> Result<(), String> {
    let bytes = serde_json::to_vec(message).map_err(|e| e.to_string())?;
    if bytes.len() > MAX_FRAME_BYTES {
        return Err("mensagem de sincronização grande demais".into());
    }
    writer.write_u32(bytes.len() as u32).await.map_err(sync_io_error)?;
    writer.write_all(&bytes).await.map_err(sync_io_error)?;
    writer.flush().await.map_err(sync_io_error)
}

pub async fn read_framed_json<R: AsyncRead + Unpin, T: DeserializeOwned>(reader: &mut R) -> Result<T, String> {
    let length = reader.read_u32().await.map_err(sync_io_error)? as usize;
    if length > MAX_FRAME_BYTES {
        return Err("mensagem de sincronização grande demais".into());
    }
    let mut buffer = vec![0u8; length];
    reader.read_exact(&mut buffer).await.map_err(sync_io_error)?;
    serde_json::from_slice(&buffer).map_err(|e| format!("mensagem de sincronização inválida: {e}"))
}

pub async fn write_sync_message<W: AsyncWrite + Unpin>(writer: &mut W, message: &SyncMessage) -> Result<(), String> {
    write_framed_json(writer, message).await
}

pub async fn read_sync_message<R: AsyncRead + Unpin>(reader: &mut R) -> Result<SyncMessage, String> {
    read_framed_json(reader).await
}

fn sync_cursor_key(peer_device_id: &str) -> String {
    format!("sync_cursor:{peer_device_id}")
}

fn lock_sync_store(ctx: &SyncContext) -> Result<MutexGuard<'_, RecordStore>, String> {
    ctx.store.lock().map_err(|_| "banco local indisponível".to_string())
}

fn build_local_hello(ctx: &SyncContext, peer_device_id: &str) -> Result<SyncMessage, String> {
    let store = lock_sync_store(ctx)?;
    Ok(SyncMessage::Hello {
        device_id: store.device_id().to_string(),
        protocol_version: SYNC_PROTOCOL_VERSION,
        schema_version: RECORD_SCHEMA_VERSION,
        cursor_for_you: store.read_local_meta(&sync_cursor_key(peer_device_id))?,
        upload_names: list_upload_names(&ctx.uploads_dir),
    })
}

fn check_peer_hello(message: SyncMessage, expected_peer: &str) -> Result<PeerHello, String> {
    match message {
        SyncMessage::Hello { device_id, protocol_version, schema_version, cursor_for_you, upload_names } => {
            if device_id != expected_peer {
                return Err("a outra máquina não é a que foi pareada".into());
            }
            if protocol_version != SYNC_PROTOCOL_VERSION || schema_version != RECORD_SCHEMA_VERSION {
                return Err("as duas máquinas estão em versões diferentes do app: atualize as duas e tente de novo".into());
            }
            Ok(PeerHello { cursor_for_you, upload_names })
        }
        SyncMessage::Refused { reason } => Err(format!("a outra máquina recusou: {reason}")),
        _ => Err("resposta inesperada no início da sincronização".into()),
    }
}

fn collect_changes_for_peer(ctx: &SyncContext, peer: &str, since: Option<&str>) -> Result<Vec<StoredRecord>, String> {
    let store = lock_sync_store(ctx)?;
    Ok(store.records_changed_since(since)?.into_iter().filter(|r| r.device_id != peer).collect())
}

fn apply_changes_from_peer(ctx: &SyncContext, peer: &str, records: Vec<StoredRecord>) -> Result<usize, String> {
    let mut store = lock_sync_store(ctx)?;
    let cursor_key = sync_cursor_key(peer);
    let mut newest = store.read_local_meta(&cursor_key)?;
    let mut applied = 0;
    for record in &records {
        if store.apply_remote_record(record)? {
            applied += 1;
        }
        if newest.as_deref().is_none_or(|current| record.updated_at.as_str() > current) {
            newest = Some(record.updated_at.clone());
        }
    }
    if let Some(cursor) = newest {
        store.write_local_meta(&cursor_key, &cursor)?;
    }
    apply_character_pack_records(&store, &ctx.characters_dir)?;
    Ok(applied)
}

fn missing_upload_names(ctx: &SyncContext, peer_names: &[String]) -> Vec<String> {
    let local: BTreeSet<String> = list_upload_names(&ctx.uploads_dir).into_iter().collect();
    peer_names
        .iter()
        .filter(|name| is_safe_upload_name(name) && !local.contains(*name))
        .take(MAX_MEDIA_PER_SESSION)
        .cloned()
        .collect()
}

async fn exchange_hello_as_initiator<S: AsyncRead + AsyncWrite + Unpin>(stream: &mut S, ctx: &SyncContext, peer: &str) -> Result<PeerHello, String> {
    write_sync_message(stream, &build_local_hello(ctx, peer)?).await?;
    check_peer_hello(read_sync_message(stream).await?, peer)
}

async fn exchange_hello_as_responder<S: AsyncRead + AsyncWrite + Unpin>(stream: &mut S, ctx: &SyncContext, peer: &str) -> Result<PeerHello, String> {
    match check_peer_hello(read_sync_message(stream).await?, peer) {
        Ok(peer_hello) => {
            write_sync_message(stream, &build_local_hello(ctx, peer)?).await?;
            Ok(peer_hello)
        }
        Err(reason) => {
            let _ = write_sync_message(stream, &SyncMessage::Refused { reason: reason.clone() }).await;
            Err(reason)
        }
    }
}

async fn send_changes<S: AsyncWrite + Unpin>(stream: &mut S, ctx: &SyncContext, peer: &str, since: Option<&str>) -> Result<usize, String> {
    let records = collect_changes_for_peer(ctx, peer, since)?;
    let count = records.len();
    write_sync_message(stream, &SyncMessage::Changes { records }).await?;
    Ok(count)
}

async fn receive_changes<S: AsyncRead + Unpin>(stream: &mut S, ctx: &SyncContext, peer: &str) -> Result<usize, String> {
    match read_sync_message(stream).await? {
        SyncMessage::Changes { records } => apply_changes_from_peer(ctx, peer, records),
        SyncMessage::Refused { reason } => Err(format!("a outra máquina recusou: {reason}")),
        _ => Err("mensagem inesperada ao receber registros".into()),
    }
}

async fn expect_media_request<S: AsyncRead + Unpin>(stream: &mut S) -> Result<Vec<String>, String> {
    match read_sync_message(stream).await? {
        SyncMessage::RequestMedia { names } => Ok(names),
        _ => Err("mensagem inesperada ao combinar a troca de mídias".into()),
    }
}

async fn send_requested_media<S: AsyncWrite + Unpin>(stream: &mut S, ctx: &SyncContext, names: Vec<String>) -> Result<usize, String> {
    let mut sent = 0;
    for name in names.into_iter().take(MAX_MEDIA_PER_SESSION).filter(|n| is_safe_upload_name(n)) {
        let Ok(bytes) = std::fs::read(ctx.uploads_dir.join(&name)) else { continue };
        let data_base64 = base64::engine::general_purpose::STANDARD.encode(bytes);
        write_sync_message(stream, &SyncMessage::MediaFile { name, data_base64 }).await?;
        sent += 1;
    }
    write_sync_message(stream, &SyncMessage::MediaDone).await?;
    Ok(sent)
}

async fn receive_media_until_done<S: AsyncRead + Unpin>(stream: &mut S, ctx: &SyncContext) -> Result<usize, String> {
    let mut received = 0;
    for _ in 0..=MAX_MEDIA_PER_SESSION {
        match read_sync_message(stream).await? {
            SyncMessage::MediaFile { name, data_base64 } => {
                let bytes = base64::engine::general_purpose::STANDARD.decode(data_base64).map_err(|_| "mídia recebida corrompida")?;
                if store_received_upload(&ctx.uploads_dir, &name, &bytes)? {
                    received += 1;
                }
            }
            SyncMessage::MediaDone => return Ok(received),
            _ => return Err("mensagem inesperada durante a troca de mídias".into()),
        }
    }
    Err("a outra máquina enviou mídias demais".into())
}

async fn expect_pack_assets_request<S: AsyncRead + Unpin>(stream: &mut S) -> Result<Vec<PackAssetRef>, String> {
    match read_sync_message(stream).await? {
        SyncMessage::RequestPackAssets { assets } => Ok(assets),
        _ => Err("mensagem inesperada ao combinar a troca de pacotes".into()),
    }
}

async fn send_requested_pack_assets<S: AsyncWrite + Unpin>(
    stream: &mut S,
    ctx: &SyncContext,
    assets: Vec<PackAssetRef>,
) -> Result<usize, String> {
    let mut sent = 0;
    for asset in assets.into_iter().take(MAX_PACK_ASSETS_PER_SESSION) {
        let Some(bytes) = read_pack_asset_for_sync(&ctx.characters_dir, &asset) else { continue };
        let data_base64 = base64::engine::general_purpose::STANDARD.encode(bytes);
        write_sync_message(
            stream,
            &SyncMessage::PackAssetFile { pack_id: asset.pack_id, file_name: asset.file_name, data_base64 },
        )
        .await?;
        sent += 1;
    }
    write_sync_message(stream, &SyncMessage::PackAssetsDone).await?;
    Ok(sent)
}

async fn receive_pack_assets_until_done<S: AsyncRead + Unpin>(stream: &mut S, ctx: &SyncContext) -> Result<usize, String> {
    let mut staged = BTreeMap::new();
    for _ in 0..=MAX_PACK_ASSETS_PER_SESSION {
        match read_sync_message(stream).await? {
            SyncMessage::PackAssetFile { pack_id, file_name, data_base64 } => {
                if !is_safe_identifier(&pack_id) || !is_safe_image_name(&file_name) {
                    return Err("arquivo de personagem recebido inválido".into());
                }
                let bytes = base64::engine::general_purpose::STANDARD.decode(data_base64).map_err(|_| "imagem recebida corrompida")?;
                if bytes.len() as u64 > MAX_FILE_BYTES {
                    return Err("imagem de personagem recebida excede 5 MB".into());
                }
                staged.insert((pack_id, file_name), bytes);
            }
            SyncMessage::PackAssetsDone => {
                let store = lock_sync_store(ctx)?;
                return materialize_received_pack_assets(&store, &ctx.characters_dir, &staged);
            }
            _ => return Err("mensagem inesperada durante a troca de personagens".into()),
        }
    }
    Err("a outra máquina enviou arquivos de personagem demais".into())
}

async fn request_and_receive_pack_assets<S: AsyncRead + AsyncWrite + Unpin>(stream: &mut S, ctx: &SyncContext) -> Result<usize, String> {
    let wanted = {
        let store = lock_sync_store(ctx)?;
        list_missing_pack_assets(&store, &ctx.characters_dir, MAX_PACK_ASSETS_PER_SESSION)?
    };
    write_sync_message(stream, &SyncMessage::RequestPackAssets { assets: wanted }).await?;
    receive_pack_assets_until_done(stream, ctx).await
}

async fn run_initiator_session<S: AsyncRead + AsyncWrite + Unpin>(stream: &mut S, ctx: &SyncContext, peer: &str) -> Result<SyncReport, String> {
    let peer_hello = exchange_hello_as_initiator(stream, ctx, peer).await?;
    let mut report = SyncReport { peer_device_id: peer.to_string(), ..Default::default() };
    report.received_records = receive_changes(stream, ctx, peer).await?;
    report.sent_records = send_changes(stream, ctx, peer, peer_hello.cursor_for_you.as_deref()).await?;
    let wanted = missing_upload_names(ctx, &peer_hello.upload_names);
    write_sync_message(stream, &SyncMessage::RequestMedia { names: wanted }).await?;
    report.received_media = receive_media_until_done(stream, ctx).await?;
    let requested = expect_media_request(stream).await?;
    report.sent_media = send_requested_media(stream, ctx, requested).await?;
    report.received_pack_assets = request_and_receive_pack_assets(stream, ctx).await?;
    let requested_packs = expect_pack_assets_request(stream).await?;
    report.sent_pack_assets = send_requested_pack_assets(stream, ctx, requested_packs).await?;
    Ok(report)
}

async fn run_responder_session<S: AsyncRead + AsyncWrite + Unpin>(stream: &mut S, ctx: &SyncContext, peer: &str) -> Result<SyncReport, String> {
    let peer_hello = exchange_hello_as_responder(stream, ctx, peer).await?;
    let mut report = SyncReport { peer_device_id: peer.to_string(), ..Default::default() };
    report.sent_records = send_changes(stream, ctx, peer, peer_hello.cursor_for_you.as_deref()).await?;
    report.received_records = receive_changes(stream, ctx, peer).await?;
    let requested = expect_media_request(stream).await?;
    report.sent_media = send_requested_media(stream, ctx, requested).await?;
    let wanted = missing_upload_names(ctx, &peer_hello.upload_names);
    write_sync_message(stream, &SyncMessage::RequestMedia { names: wanted }).await?;
    report.received_media = receive_media_until_done(stream, ctx).await?;
    let requested_packs = expect_pack_assets_request(stream).await?;
    report.sent_pack_assets = send_requested_pack_assets(stream, ctx, requested_packs).await?;
    report.received_pack_assets = request_and_receive_pack_assets(stream, ctx).await?;
    Ok(report)
}

pub async fn run_sync_session<S: AsyncRead + AsyncWrite + Unpin>(
    stream: &mut S,
    ctx: &SyncContext,
    peer_device_id: &str,
    role: SyncRole,
) -> Result<SyncReport, String> {
    match role {
        SyncRole::Initiator => run_initiator_session(stream, ctx, peer_device_id).await,
        SyncRole::Responder => run_responder_session(stream, ctx, peer_device_id).await,
    }
}

#[cfg(test)]
#[path = "sync_protocol_tests.rs"]
mod tests;
