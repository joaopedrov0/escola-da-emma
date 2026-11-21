//! Mídias dos relatórios (áudio e desenho): decodifica data URLs base64, grava na pasta
//! `uploads/` dos dados do app e serve pelo protocolo `uploads://`. Contrato 3.2: URL "/uploads/<arquivo>".

use base64::Engine;
use std::fs;
use std::path::Path;

const MAX_MEDIA_BYTES: usize = 25 * 1024 * 1024;
pub const UPLOADS_URL_PREFIX: &str = "/uploads/";

fn media_extension_for_mime(mime: &str) -> Option<&'static str> {
    let base = mime.split(';').next()?.trim().to_ascii_lowercase();
    match base.as_str() {
        "image/png" => Some("png"),
        "image/jpeg" | "image/jpg" => Some("jpg"),
        "image/webp" => Some("webp"),
        "audio/webm" | "video/webm" => Some("webm"),
        "audio/ogg" => Some("ogg"),
        "audio/mpeg" | "audio/mp3" => Some("mp3"),
        "audio/wav" | "audio/x-wav" => Some("wav"),
        "audio/mp4" | "audio/x-m4a" => Some("m4a"),
        _ => None,
    }
}

pub fn media_mime_for_file(file_name: &str) -> Option<&'static str> {
    match file_name.rsplit_once('.')?.1 {
        "png" => Some("image/png"),
        "jpg" => Some("image/jpeg"),
        "webp" => Some("image/webp"),
        "webm" => Some("audio/webm"),
        "ogg" => Some("audio/ogg"),
        "mp3" => Some("audio/mpeg"),
        "wav" => Some("audio/wav"),
        "m4a" => Some("audio/mp4"),
        _ => None,
    }
}

pub fn is_safe_upload_name(name: &str) -> bool {
    !name.is_empty()
        && name.len() <= 120
        && !name.starts_with('.')
        && name.chars().all(|c| c.is_ascii_alphanumeric() || matches!(c, '.' | '_' | '-'))
        && media_mime_for_file(name).is_some()
}

fn parse_media_data_url(data_url: &str) -> Result<(&'static str, Vec<u8>), String> {
    let rest = data_url.strip_prefix("data:").ok_or("mídia em formato inválido")?;
    let (header, payload) = rest.split_once(',').ok_or("mídia em formato inválido")?;
    let mime = header.strip_suffix(";base64").ok_or("mídia precisa estar em base64")?;
    let extension = media_extension_for_mime(mime).ok_or_else(|| format!("tipo de mídia não aceito: {mime}"))?;
    if payload.len() / 4 * 3 > MAX_MEDIA_BYTES + 3 {
        return Err("mídia excede 25 MB".into());
    }
    let bytes = base64::engine::general_purpose::STANDARD.decode(payload).map_err(|_| "base64 inválido")?;
    if bytes.len() > MAX_MEDIA_BYTES {
        return Err("mídia excede 25 MB".into());
    }
    Ok((extension, bytes))
}

/// Retorna `None` para entrada vazia, mantém URLs `/uploads/` já existentes e grava data URLs novas.
pub fn save_base64_media(uploads_dir: &Path, input: Option<&str>, prefix: &str) -> Result<Option<String>, String> {
    let Some(value) = input.map(str::trim).filter(|v| !v.is_empty()) else { return Ok(None) };
    if let Some(name) = value.strip_prefix(UPLOADS_URL_PREFIX) {
        return if is_safe_upload_name(name) { Ok(Some(value.to_string())) } else { Err("caminho de mídia inválido".into()) };
    }
    let (extension, bytes) = parse_media_data_url(value)?;
    let suffix = uuid::Uuid::new_v4().simple().to_string();
    let file_name = format!("{prefix}_{}_{}.{extension}", chrono::Utc::now().timestamp_millis(), &suffix[..8]);
    fs::create_dir_all(uploads_dir).map_err(|e| format!("falha ao criar pasta de mídias: {e}"))?;
    fs::write(uploads_dir.join(&file_name), bytes).map_err(|e| format!("falha ao gravar mídia: {e}"))?;
    Ok(Some(format!("{UPLOADS_URL_PREFIX}{file_name}")))
}

/// Copia as mídias da pasta `uploads/` do servidor legado; ignora nomes inseguros e arquivos já existentes.
pub fn copy_legacy_upload_files(legacy_uploads_dir: &Path, uploads_dir: &Path) -> Result<usize, String> {
    let Ok(entries) = fs::read_dir(legacy_uploads_dir) else { return Ok(0) };
    fs::create_dir_all(uploads_dir).map_err(|e| format!("falha ao criar pasta de mídias: {e}"))?;
    let mut copied = 0;
    for entry in entries.flatten() {
        let name = entry.file_name().to_string_lossy().to_string();
        let target = uploads_dir.join(&name);
        if !is_safe_upload_name(&name) || !entry.path().is_file() || target.exists() {
            continue;
        }
        fs::copy(entry.path(), target).map_err(|e| format!("falha ao copiar {name}: {e}"))?;
        copied += 1;
    }
    Ok(copied)
}

pub fn list_upload_names(uploads_dir: &Path) -> Vec<String> {
    let Ok(entries) = fs::read_dir(uploads_dir) else { return Vec::new() };
    let mut names: Vec<String> = entries
        .flatten()
        .filter(|entry| entry.path().is_file())
        .map(|entry| entry.file_name().to_string_lossy().to_string())
        .filter(|name| is_safe_upload_name(name))
        .collect();
    names.sort();
    names
}

/// Grava uma mídia recebida de outra máquina; nunca sobrescreve um arquivo existente.
pub fn store_received_upload(uploads_dir: &Path, name: &str, bytes: &[u8]) -> Result<bool, String> {
    if !is_safe_upload_name(name) || bytes.len() > MAX_MEDIA_BYTES {
        return Err(format!("mídia recebida inválida: {name}"));
    }
    let target = uploads_dir.join(name);
    if target.exists() {
        return Ok(false);
    }
    fs::create_dir_all(uploads_dir).map_err(|e| format!("falha ao criar pasta de mídias: {e}"))?;
    fs::write(target, bytes).map_err(|e| format!("falha ao gravar mídia recebida: {e}"))?;
    Ok(true)
}

pub fn read_upload_asset(uploads_dir: &Path, request_path: &str) -> Option<(Vec<u8>, &'static str)> {
    let name = request_path.trim_start_matches('/');
    if !is_safe_upload_name(name) {
        return None;
    }
    let bytes = fs::read(uploads_dir.join(name)).ok()?;
    Some((bytes, media_mime_for_file(name)?))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn scratch_uploads_dir(label: &str) -> std::path::PathBuf {
        let dir = std::env::temp_dir().join(format!("escola-uploads-{label}-{}", std::process::id()));
        let _ = fs::remove_dir_all(&dir);
        dir
    }

    #[test]
    fn saves_png_data_url_and_serves_it_back() {
        let dir = scratch_uploads_dir("png");
        let url = save_base64_media(&dir, Some("data:image/png;base64,aGVsbG8="), "desenho").unwrap().unwrap();
        assert!(url.starts_with("/uploads/desenho_") && url.ends_with(".png"));
        let (bytes, mime) = read_upload_asset(&dir, url.trim_start_matches("/uploads")).unwrap();
        assert_eq!((bytes.as_slice(), mime), (b"hello".as_slice(), "image/png"));
    }

    #[test]
    fn accepts_browser_audio_mime_with_codec_parameter() {
        let dir = scratch_uploads_dir("audio");
        let url = save_base64_media(&dir, Some("data:audio/webm;codecs=opus;base64,aGVsbG8="), "audio").unwrap().unwrap();
        assert!(url.ends_with(".webm"));
    }

    #[test]
    fn rejects_svg_html_and_traversal() {
        let dir = scratch_uploads_dir("bad");
        assert!(save_base64_media(&dir, Some("data:image/svg+xml;base64,PHN2Zz4="), "x").is_err());
        assert!(save_base64_media(&dir, Some("data:text/html;base64,PGI+"), "x").is_err());
        assert!(save_base64_media(&dir, Some("/uploads/../segredo.png"), "x").is_err());
        assert!(read_upload_asset(&dir, "/../segredo.png").is_none());
    }

    #[test]
    fn keeps_empty_input_and_existing_upload_urls() {
        let dir = scratch_uploads_dir("keep");
        assert_eq!(save_base64_media(&dir, None, "x").unwrap(), None);
        assert_eq!(save_base64_media(&dir, Some("  "), "x").unwrap(), None);
        let kept = save_base64_media(&dir, Some("/uploads/audio_1_abc.webm"), "x").unwrap();
        assert_eq!(kept.as_deref(), Some("/uploads/audio_1_abc.webm"));
    }
}
