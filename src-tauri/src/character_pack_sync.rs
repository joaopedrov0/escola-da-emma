//! Sincronização de pacotes de personagem via coleção `character_packs` + troca binária dos assets.
//! Cada registro guarda `{ pack, assetHashes }` (SHA-256 por arquivo); exclusões viram tombstones.

use crate::character_pack::{
    is_safe_identifier, is_safe_image_name, read_pack_from_directory, remove_stored_pack, store_character_pack,
    validate_character_pack, CharacterPack, PackSource, MAX_FILE_BYTES,
};
use crate::record_store::RecordStore;
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use std::collections::{BTreeMap, BTreeSet};
use std::fs;
use std::path::Path;

pub const CHARACTER_PACKS_COLLECTION: &str = "character_packs";

#[derive(Serialize, Deserialize, Clone, Debug, PartialEq, Eq)]
#[serde(rename_all = "camelCase")]
pub struct PackAssetRef {
    pub pack_id: String,
    pub file_name: String,
}

#[derive(Serialize, Deserialize, Clone, Debug)]
#[serde(rename_all = "camelCase")]
struct CharacterPackRecordBody {
    pack: CharacterPack,
    #[serde(default)]
    asset_hashes: BTreeMap<String, String>,
}

pub fn sha256_hex(bytes: &[u8]) -> String {
    Sha256::digest(bytes).iter().map(|b| format!("{b:02x}")).collect()
}

fn build_pack_record_body(source: &PackSource) -> Result<serde_json::Value, String> {
    let mut asset_hashes = BTreeMap::new();
    for file_name in source.pack.expressions.values() {
        let bytes = source.images.get(file_name).ok_or_else(|| format!("imagem ausente: {file_name}"))?;
        asset_hashes.insert(file_name.clone(), sha256_hex(bytes));
    }
    let body = CharacterPackRecordBody { pack: source.pack.clone(), asset_hashes };
    serde_json::to_value(body).map_err(|e| e.to_string())
}

pub fn record_imported_pack(store: &mut RecordStore, source: &PackSource) -> Result<(), String> {
    validate_character_pack(&source.pack)?;
    let body = build_pack_record_body(source)?;
    store.put_record(CHARACTER_PACKS_COLLECTION, &source.pack.id, body)?;
    Ok(())
}

pub fn record_deleted_pack(store: &mut RecordStore, id: &str) -> Result<(), String> {
    if !is_safe_identifier(id) {
        return Err("id inválido".into());
    }
    store.delete_record(CHARACTER_PACKS_COLLECTION, id)?;
    Ok(())
}

fn parse_valid_pack_record(body: &serde_json::Value) -> Option<CharacterPackRecordBody> {
    let parsed: CharacterPackRecordBody = serde_json::from_value(body.clone()).ok()?;
    validate_character_pack(&parsed.pack).ok()?;
    let unique_files: BTreeSet<&String> = parsed.pack.expressions.values().collect();
    if unique_files.iter().any(|name| !parsed.asset_hashes.contains_key(*name)) {
        return None;
    }
    Some(parsed)
}

fn read_verified_image(path: &Path, expected_hash: &str) -> Option<Vec<u8>> {
    let bytes = fs::read(path).ok()?;
    if bytes.len() as u64 > MAX_FILE_BYTES {
        return None;
    }
    (sha256_hex(&bytes) == expected_hash).then_some(bytes)
}

fn read_all_local_images(pack_dir: &Path, record: &CharacterPackRecordBody) -> Option<BTreeMap<String, Vec<u8>>> {
    let mut images = BTreeMap::new();
    for file_name in record.pack.expressions.values() {
        if images.contains_key(file_name) || !is_safe_image_name(file_name) {
            continue;
        }
        let expected = record.asset_hashes.get(file_name)?;
        let bytes = read_verified_image(&pack_dir.join(file_name), expected)?;
        images.insert(file_name.clone(), bytes);
    }
    Some(images)
}

fn pack_json_needs_update(pack_dir: &Path, pack: &CharacterPack) -> bool {
    let Ok(bytes) = fs::read(pack_dir.join("pack.json")) else { return true };
    let Ok(existing) = serde_json::from_slice::<CharacterPack>(&bytes) else { return true };
    serde_json::to_value(&existing).ok() != serde_json::to_value(pack).ok()
}

pub fn reconcile_character_packs_on_startup(store: &mut RecordStore, characters_dir: &Path) -> Result<(), String> {
    let mut known_ids = BTreeSet::new();
    for record in store.records_changed_since(None)? {
        if record.collection != CHARACTER_PACKS_COLLECTION {
            continue;
        }
        known_ids.insert(record.id.clone());
        if record.deleted && is_safe_identifier(&record.id) {
            remove_stored_pack(characters_dir, &record.id)?;
        }
    }
    let Ok(entries) = fs::read_dir(characters_dir) else { return Ok(()) };
    for entry in entries.flatten().filter(|e| e.path().is_dir()) {
        let dir_name = entry.file_name().to_string_lossy().to_string();
        if !is_safe_identifier(&dir_name) || known_ids.contains(&dir_name) {
            continue;
        }
        if let Ok(source) = read_pack_from_directory(&entry.path()) {
            if source.pack.id == dir_name {
                record_imported_pack(store, &source)?;
            }
        }
    }
    Ok(())
}

pub fn apply_character_pack_records(store: &RecordStore, characters_dir: &Path) -> Result<usize, String> {
    let mut updated = 0;
    for record in store.records_changed_since(None)? {
        if record.collection != CHARACTER_PACKS_COLLECTION || !is_safe_identifier(&record.id) {
            continue;
        }
        let pack_dir = characters_dir.join(&record.id);
        if record.deleted {
            if pack_dir.exists() {
                remove_stored_pack(characters_dir, &record.id)?;
                updated += 1;
            }
            continue;
        }
        let Some(parsed) = parse_valid_pack_record(&record.body) else { continue };
        if parsed.pack.id != record.id {
            continue;
        }
        if let Some(images) = read_all_local_images(&pack_dir, &parsed) {
            if pack_json_needs_update(&pack_dir, &parsed.pack) {
                store_character_pack(characters_dir, &PackSource { pack: parsed.pack, images })?;
                updated += 1;
            }
        }
    }
    Ok(updated)
}

pub fn list_missing_pack_assets(store: &RecordStore, characters_dir: &Path, limit: usize) -> Result<Vec<PackAssetRef>, String> {
    let mut missing = Vec::new();
    for value in store.list_records(CHARACTER_PACKS_COLLECTION)? {
        let Some(parsed) = parse_valid_pack_record(&value) else { continue };
        let pack_dir = characters_dir.join(&parsed.pack.id);
        let unique_files: BTreeSet<&String> = parsed.pack.expressions.values().collect();
        for file_name in unique_files {
            if !is_safe_image_name(file_name) {
                continue;
            }
            let expected = &parsed.asset_hashes[file_name];
            if read_verified_image(&pack_dir.join(file_name), expected).is_none() {
                missing.push(PackAssetRef { pack_id: parsed.pack.id.clone(), file_name: file_name.clone() });
                if missing.len() >= limit {
                    return Ok(missing);
                }
            }
        }
    }
    Ok(missing)
}

pub fn read_pack_asset_for_sync(characters_dir: &Path, asset: &PackAssetRef) -> Option<Vec<u8>> {
    if !is_safe_identifier(&asset.pack_id) || !is_safe_image_name(&asset.file_name) {
        return None;
    }
    let bytes = fs::read(characters_dir.join(&asset.pack_id).join(&asset.file_name)).ok()?;
    (bytes.len() as u64 <= MAX_FILE_BYTES).then_some(bytes)
}

fn collect_staged_images(
    characters_dir: &Path,
    record: &CharacterPackRecordBody,
    staged: &BTreeMap<(String, String), Vec<u8>>,
) -> Option<BTreeMap<String, Vec<u8>>> {
    let pack_dir = characters_dir.join(&record.pack.id);
    let mut images = BTreeMap::new();
    for file_name in record.pack.expressions.values() {
        if images.contains_key(file_name) || !is_safe_image_name(file_name) {
            continue;
        }
        let expected = record.asset_hashes.get(file_name)?;
        let bytes = match staged.get(&(record.pack.id.clone(), file_name.clone())) {
            Some(buf) if buf.len() as u64 <= MAX_FILE_BYTES && sha256_hex(buf) == *expected => buf.clone(),
            _ => read_verified_image(&pack_dir.join(file_name), expected)?,
        };
        images.insert(file_name.clone(), bytes);
    }
    Some(images)
}

pub fn materialize_received_pack_assets(
    store: &RecordStore,
    characters_dir: &Path,
    staged: &BTreeMap<(String, String), Vec<u8>>,
) -> Result<usize, String> {
    if staged.is_empty() {
        return Ok(0);
    }
    let packs_with_staged: BTreeSet<&str> = staged.keys().map(|(id, _)| id.as_str()).collect();
    let mut applied_files = 0;
    for value in store.list_records(CHARACTER_PACKS_COLLECTION)? {
        let Some(parsed) = parse_valid_pack_record(&value) else { continue };
        if !packs_with_staged.contains(parsed.pack.id.as_str()) {
            continue;
        }
        let Some(images) = collect_staged_images(characters_dir, &parsed, staged) else { continue };
        let count_for_pack = images.keys().filter(|f| staged.contains_key(&(parsed.pack.id.clone(), (*f).clone()))).count();
        store_character_pack(characters_dir, &PackSource { pack: parsed.pack, images })?;
        applied_files += count_for_pack;
    }
    Ok(applied_files)
}

#[cfg(test)]
#[path = "character_pack_sync_tests.rs"]
mod tests;
