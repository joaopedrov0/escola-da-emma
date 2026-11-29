//! Pacotes de personagem: validação, importação (pasta ou .zip), listagem e entrega de imagens.
//! Contrato do `pack.json` documentado em AGENTS.md (seção 3.6).

use serde::{Deserialize, Serialize};
use std::collections::{BTreeMap, BTreeSet};
use std::fs::{self, File};
use std::io::Read;
use std::path::{Path, PathBuf};
use tauri::{AppHandle, Manager};

const PACK_FILE_NAME: &str = "pack.json";
pub(crate) const MAX_FILE_BYTES: u64 = 5 * 1024 * 1024;
const MAX_EXPRESSIONS: usize = 40;
const MAX_TEXT_CHARS: usize = 80;
const WAVE_TYPES: [&str; 3] = ["triangle", "sine", "square"];
const LETTER_TEXT_KEYS: [&str; 6] = ["addressName", "greetingTo", "replyGreeting", "closing", "signature", "tagline"];
const LETTER_ID_KEYS: [&str; 4] = ["crestEmblem", "sealEmblem", "inkId", "fontId"];

#[derive(Serialize, Deserialize, Clone, Debug)]
#[serde(rename_all = "camelCase")]
pub struct VoiceProfile {
    pub pitch: f64,
    pub jitter: f64,
    #[serde(rename = "type")]
    pub wave_type: String,
    pub filter_freq: f64,
    pub duration: f64,
    pub gain: f64,
}

#[derive(Serialize, Deserialize, Clone, Debug)]
#[serde(rename_all = "camelCase")]
pub struct CharacterPack {
    pub id: String,
    pub name: String,
    pub role: String,
    #[serde(default)]
    pub emoji: String,
    pub color: String,
    pub bg_accent: String,
    pub default_expression: String,
    #[serde(default)]
    pub voice: Option<VoiceProfile>,
    pub expressions: BTreeMap<String, String>,
    #[serde(default)]
    pub aliases: BTreeMap<String, String>,
    #[serde(default, skip_serializing_if = "BTreeMap::is_empty")]
    pub letter: BTreeMap<String, String>,
}

#[derive(Serialize, Clone, Debug)]
#[serde(rename_all = "camelCase")]
pub struct CharacterPackView {
    #[serde(flatten)]
    pub pack: CharacterPack,
    pub asset_base: String,
}

#[derive(Debug)]
pub struct PackSource {
    pub pack: CharacterPack,
    pub images: BTreeMap<String, Vec<u8>>,
}

pub fn is_safe_identifier(value: &str) -> bool {
    (2..=40).contains(&value.len())
        && value.chars().all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || c == '_')
}

pub fn image_mime_type(file_name: &str) -> Option<&'static str> {
    match file_name.rsplit_once('.')?.1.to_ascii_lowercase().as_str() {
        "png" => Some("image/png"),
        "jpg" | "jpeg" => Some("image/jpeg"),
        "webp" => Some("image/webp"),
        _ => None,
    }
}

pub fn is_safe_image_name(name: &str) -> bool {
    !name.is_empty()
        && name.len() <= 100
        && !name.starts_with('.')
        && name.chars().all(|c| c.is_ascii_alphanumeric() || matches!(c, '.' | '_' | '-'))
        && image_mime_type(name).is_some()
}

pub(crate) fn is_plain_text(value: &str) -> bool {
    let trimmed = value.trim();
    !trimmed.is_empty()
        && trimmed.chars().count() <= MAX_TEXT_CHARS
        && !trimmed.chars().any(|c| c.is_control() || c == '<' || c == '>')
}

pub(crate) fn is_hex_color(value: &str) -> bool {
    value.len() == 7 && value.starts_with('#') && value[1..].chars().all(|c| c.is_ascii_hexdigit())
}

fn is_expression_key(value: &str) -> bool {
    (1..=30).contains(&value.len())
        && value.chars().all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || c == '_')
}

fn is_letter_id(value: &str) -> bool {
    (2..=20).contains(&value.len()) && value.chars().all(|c| c.is_ascii_lowercase() || c == '_')
}

pub(crate) fn validate_letter_profile(letter: &BTreeMap<String, String>) -> Result<(), String> {
    for (key, value) in letter {
        let valid = if LETTER_TEXT_KEYS.contains(&key.as_str()) {
            is_plain_text(value)
        } else if LETTER_ID_KEYS.contains(&key.as_str()) {
            is_letter_id(value)
        } else {
            key == "sealColor" && is_hex_color(value)
        };
        if !valid {
            return Err(format!("letter.{key} inválido"));
        }
    }
    Ok(())
}

fn validate_voice_profile(voice: &Option<VoiceProfile>) -> Result<(), String> {
    let Some(v) = voice else { return Ok(()) };
    let in_range = (80.0..=2000.0).contains(&v.pitch)
        && (0.0..=100.0).contains(&v.jitter)
        && (200.0..=8000.0).contains(&v.filter_freq)
        && (0.01..=0.2).contains(&v.duration)
        && (0.0..=0.35).contains(&v.gain);
    if !in_range || !WAVE_TYPES.contains(&v.wave_type.as_str()) {
        return Err("voice fora dos limites (gain ≤ 0.35, type triangle|sine|square)".into());
    }
    Ok(())
}

fn validate_expression_files(pack: &CharacterPack) -> Result<(), String> {
    if pack.expressions.is_empty() || pack.expressions.len() > MAX_EXPRESSIONS {
        return Err(format!("expressions deve ter de 1 a {MAX_EXPRESSIONS} itens"));
    }
    for (key, file) in &pack.expressions {
        if !is_expression_key(key) || !is_safe_image_name(file) {
            return Err(format!("expressão inválida: {key} -> {file}"));
        }
    }
    if !pack.expressions.contains_key(&pack.default_expression) {
        return Err("defaultExpression precisa existir em expressions".into());
    }
    for (alias, target) in &pack.aliases {
        if !is_expression_key(alias) || !pack.expressions.contains_key(target) {
            return Err(format!("alias inválido: {alias} -> {target}"));
        }
    }
    Ok(())
}

pub fn validate_character_pack(pack: &CharacterPack) -> Result<(), String> {
    if !is_safe_identifier(&pack.id) {
        return Err("id inválido: use 2 a 40 caracteres entre a-z, 0-9 e _".into());
    }
    let texts_ok = is_plain_text(&pack.name)
        && is_plain_text(&pack.role)
        && (pack.emoji.is_empty() || is_plain_text(&pack.emoji));
    if !texts_ok {
        return Err("name, role ou emoji inválidos (vazios, longos ou com < >)".into());
    }
    if !is_hex_color(&pack.color) || !is_hex_color(&pack.bg_accent) {
        return Err("color e bgAccent devem ser cores no formato #rrggbb".into());
    }
    validate_expression_files(pack)?;
    validate_letter_profile(&pack.letter)?;
    validate_voice_profile(&pack.voice)
}

fn read_limited<R: Read>(reader: R, label: &str) -> Result<Vec<u8>, String> {
    let mut bytes = Vec::new();
    reader.take(MAX_FILE_BYTES + 1).read_to_end(&mut bytes).map_err(|e| format!("{label}: {e}"))?;
    if bytes.len() as u64 > MAX_FILE_BYTES {
        return Err(format!("{label} excede 5 MB"));
    }
    Ok(bytes)
}

fn parse_pack_json(bytes: &[u8]) -> Result<CharacterPack, String> {
    let pack: CharacterPack = serde_json::from_slice(bytes).map_err(|e| format!("pack.json inválido: {e}"))?;
    validate_character_pack(&pack)?;
    Ok(pack)
}

fn referenced_image_names(pack: &CharacterPack) -> BTreeSet<&String> {
    pack.expressions.values().collect()
}

pub fn read_pack_from_directory(dir: &Path) -> Result<PackSource, String> {
    let json_file = File::open(dir.join(PACK_FILE_NAME)).map_err(|_| "pack.json ausente na pasta".to_string())?;
    let pack = parse_pack_json(&read_limited(json_file, PACK_FILE_NAME)?)?;
    let mut images = BTreeMap::new();
    for name in referenced_image_names(&pack) {
        let file = File::open(dir.join(name)).map_err(|_| format!("imagem ausente: {name}"))?;
        images.insert(name.clone(), read_limited(file, name)?);
    }
    Ok(PackSource { pack, images })
}

pub fn read_pack_from_zip(zip_path: &Path) -> Result<PackSource, String> {
    let file = File::open(zip_path).map_err(|e| format!("não foi possível abrir o zip: {e}"))?;
    let mut archive = zip::ZipArchive::new(file).map_err(|e| format!("zip inválido: {e}"))?;
    let pack = {
        let entry = archive.by_name(PACK_FILE_NAME).map_err(|_| "pack.json ausente na raiz do zip".to_string())?;
        parse_pack_json(&read_limited(entry, PACK_FILE_NAME)?)?
    };
    let mut images = BTreeMap::new();
    for name in referenced_image_names(&pack) {
        let entry = archive.by_name(name).map_err(|_| format!("imagem ausente no zip: {name}"))?;
        images.insert(name.clone(), read_limited(entry, name)?);
    }
    Ok(PackSource { pack, images })
}

pub fn store_character_pack(root: &Path, source: &PackSource) -> Result<(), String> {
    let final_dir = root.join(&source.pack.id);
    let temp_dir = root.join(format!("{}.importando", source.pack.id));
    let io_error = |e: std::io::Error| format!("falha ao gravar o pacote: {e}");
    if temp_dir.exists() {
        fs::remove_dir_all(&temp_dir).map_err(io_error)?;
    }
    fs::create_dir_all(&temp_dir).map_err(io_error)?;
    for (name, bytes) in &source.images {
        fs::write(temp_dir.join(name), bytes).map_err(io_error)?;
    }
    let json = serde_json::to_vec_pretty(&source.pack).map_err(|e| e.to_string())?;
    fs::write(temp_dir.join(PACK_FILE_NAME), json).map_err(io_error)?;
    if final_dir.exists() {
        fs::remove_dir_all(&final_dir).map_err(io_error)?;
    }
    fs::rename(&temp_dir, &final_dir).map_err(io_error)
}

pub fn build_asset_base(id: &str) -> String {
    if cfg!(windows) {
        format!("http://characters.localhost/{id}/")
    } else {
        format!("characters://localhost/{id}/")
    }
}

fn build_pack_view(pack: CharacterPack) -> CharacterPackView {
    let asset_base = build_asset_base(&pack.id);
    CharacterPackView { pack, asset_base }
}

pub fn list_stored_packs(root: &Path) -> Vec<CharacterPackView> {
    let Ok(entries) = fs::read_dir(root) else { return Vec::new() };
    let mut views: Vec<CharacterPackView> = entries
        .flatten()
        .filter(|e| e.path().is_dir())
        .filter_map(|e| {
            let bytes = fs::read(e.path().join(PACK_FILE_NAME)).ok()?;
            let pack = parse_pack_json(&bytes).ok()?;
            (e.file_name().to_str() == Some(pack.id.as_str())).then(|| build_pack_view(pack))
        })
        .collect();
    views.sort_by(|a, b| a.pack.id.cmp(&b.pack.id));
    views
}

pub fn remove_stored_pack(root: &Path, id: &str) -> Result<(), String> {
    if !is_safe_identifier(id) {
        return Err("id inválido".into());
    }
    let dir = root.join(id);
    if dir.exists() {
        fs::remove_dir_all(dir).map_err(|e| format!("falha ao remover: {e}"))?;
    }
    Ok(())
}

pub fn read_character_asset(root: &Path, request_path: &str) -> Option<(Vec<u8>, &'static str)> {
    let mut parts = request_path.trim_start_matches('/').split('/');
    let (id, file) = (parts.next()?, parts.next()?);
    if parts.next().is_some() || !is_safe_identifier(id) || !is_safe_image_name(file) {
        return None;
    }
    let bytes = fs::read(root.join(id).join(file)).ok()?;
    Some((bytes, image_mime_type(file)?))
}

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
    crate::character_pack_sync::record_imported_pack(&mut store, &source)?;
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
    crate::character_pack_sync::record_deleted_pack(&mut store, &id)
}

pub fn find_character_asset(app: &AppHandle, request_path: &str) -> Option<(Vec<u8>, &'static str)> {
    resolve_characters_root(app).ok().and_then(|root| read_character_asset(&root, request_path))
}

#[cfg(test)]
#[path = "character_pack_tests.rs"]
mod tests;
