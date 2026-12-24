//! Personagem feito com uma imagem só (página Personagens do app dos pais): nome, papel, cor e o
//! retrato viram um pacote (contrato 3.6) com uma expressão, guardado e sincronizado como um pacote
//! importado. Com o `id` de um personagem que já existe, a imagem nova o substitui e o perfil de
//! carta e a voz dele ficam.

use crate::character_pack::{is_safe_identifier, validate_character_pack, CharacterPack, PackSource, MAX_FILE_BYTES};
use base64::Engine;
use serde_json::Value;
use std::collections::BTreeMap;

const PICTURE_EXPRESSION: &str = "retrato";
pub(crate) const DEFAULT_ROLE: &str = "Personagem da escola";
pub(crate) const DEFAULT_COLOR: &str = "#6b4a2e";
const BACKGROUND_ACCENT: &str = "#f6ecd6";
const FALLBACK_ID: &str = "personagem";
/// Personagens que já vêm com o app; um personagem novo nunca pega um destes ids sem querer.
pub const BUILTIN_CHARACTER_IDS: [&str; 5] = ["professora_emma", "chef_leo", "astro_robo", "jardineiro_bento", "diego"];

/// Extensão da imagem pelo tipo do data URL (só PNG, JPEG e WebP, como nos pacotes).
fn picture_extension(mime: &str) -> Option<&'static str> {
    match mime {
        "image/png" => Some("png"),
        "image/jpeg" | "image/jpg" => Some("jpg"),
        "image/webp" => Some("webp"),
        _ => None,
    }
}

fn decode_picture(data_url: &str) -> Result<(&'static str, Vec<u8>), String> {
    let rest = data_url.strip_prefix("data:").ok_or("escolha uma imagem PNG, JPEG ou WebP")?;
    let (header, payload) = rest.split_once(',').ok_or("imagem em formato inválido")?;
    let mime = header.strip_suffix(";base64").ok_or("imagem precisa estar em base64")?;
    let extension = picture_extension(mime).ok_or("a imagem precisa ser PNG, JPEG ou WebP")?;
    if payload.len() as u64 / 4 * 3 > MAX_FILE_BYTES + 3 {
        return Err("a imagem passa de 5 MB".into());
    }
    let bytes = base64::engine::general_purpose::STANDARD.decode(payload).map_err(|_| "imagem com base64 inválido")?;
    if bytes.len() as u64 > MAX_FILE_BYTES {
        return Err("a imagem passa de 5 MB".into());
    }
    Ok((extension, bytes))
}

fn plain_letter(c: char) -> char {
    match c {
        'á' | 'à' | 'â' | 'ã' | 'ä' => 'a',
        'é' | 'è' | 'ê' | 'ë' => 'e',
        'í' | 'ì' | 'î' | 'ï' => 'i',
        'ó' | 'ò' | 'ô' | 'õ' | 'ö' => 'o',
        'ú' | 'ù' | 'û' | 'ü' => 'u',
        'ç' => 'c',
        'ñ' => 'n',
        other => other,
    }
}

/// `id` a partir do nome ("Dona Lúcia" vira "dona_lucia"), sem repetir um dos `taken_ids`.
pub fn character_id_from_name(name: &str, taken_ids: &[String]) -> String {
    let mut slug = String::new();
    for c in name.to_lowercase().chars().map(plain_letter) {
        if c.is_ascii_lowercase() || c.is_ascii_digit() {
            slug.push(c);
        } else if !slug.ends_with('_') && !slug.is_empty() {
            slug.push('_');
        }
    }
    let mut base: String = slug.trim_end_matches('_').chars().take(36).collect();
    if !is_safe_identifier(&base) {
        base = FALLBACK_ID.into();
    }
    let mut candidate = base.clone();
    let mut counter = 2;
    while taken_ids.contains(&candidate) {
        candidate = format!("{base}_{counter}");
        counter += 1;
    }
    candidate
}

fn text_field<'a>(input: &'a Value, key: &str) -> &'a str {
    input.get(key).and_then(Value::as_str).map(str::trim).unwrap_or("")
}

/// Monta o pacote. `input`: `{ id?, name, role?, color?, pictureDataUrl }`. Sem `id`, nasce um
/// personagem novo (id pelo nome, fora de `taken_ids`); com `id`, `existing` é o pacote que ele já
/// tinha (se tinha), de onde vêm o perfil de carta e a voz.
pub fn build_pack_from_picture(input: &Value, existing: Option<&CharacterPack>, taken_ids: &[String]) -> Result<PackSource, String> {
    let name = text_field(input, "name");
    let requested_id = text_field(input, "id");
    let id = if requested_id.is_empty() { character_id_from_name(name, taken_ids) } else { requested_id.to_string() };
    let (extension, bytes) = decode_picture(text_field(input, "pictureDataUrl"))?;
    let file_name = format!("{PICTURE_EXPRESSION}.{extension}");
    let role = Some(text_field(input, "role")).filter(|r| !r.is_empty()).unwrap_or(DEFAULT_ROLE);
    let color = Some(text_field(input, "color")).filter(|c| !c.is_empty()).unwrap_or(DEFAULT_COLOR);
    let pack = CharacterPack {
        id,
        name: name.to_string(),
        role: role.to_string(),
        emoji: String::new(),
        color: color.to_string(),
        bg_accent: BACKGROUND_ACCENT.into(),
        default_expression: PICTURE_EXPRESSION.into(),
        voice: existing.and_then(|pack| pack.voice.clone()),
        expressions: BTreeMap::from([(PICTURE_EXPRESSION.to_string(), file_name.clone())]),
        aliases: BTreeMap::new(),
        letter: existing.map(|pack| pack.letter.clone()).unwrap_or_default(),
    };
    validate_character_pack(&pack)?;
    Ok(PackSource { pack, images: BTreeMap::from([(file_name, bytes)]) })
}

#[cfg(test)]
#[path = "character_picture_tests.rs"]
mod tests;
