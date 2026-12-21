//! Relatório em blocos, escrito como texto livre no livro do jogo: títulos, parágrafos, desenhos,
//! gravações e a resposta "minha hipótese estava certa?". As mídias chegam em data URL e são gravadas
//! em `uploads/`; o bloco guarda só o endereço. Os campos antigos (`discoveryText`, `imageUrl`,
//! `audioUrl`) continuam preenchidos a partir dos blocos, para as medalhas e os relatórios antigos.

use crate::media_store::save_base64_media;
use crate::school_rules::HYPOTHESIS_RESULTS;
use serde_json::{json, Value};
use std::path::Path;

pub const MAX_REPORT_BLOCKS: usize = 40;
pub const MAX_BLOCK_TEXT_CHARS: usize = 4000;

/// Blocos prontos para gravar, com o texto juntado e a primeira imagem e gravação.
#[derive(Debug, Default, PartialEq)]
pub struct SavedReportBlocks {
    pub blocks: Vec<Value>,
    pub joined_text: String,
    pub first_image_url: Option<String>,
    pub first_audio_url: Option<String>,
    pub hypothesis_result: Option<String>,
}

/// Lê `payload.blocks`; devolve `None` quando o relatório vem no formato antigo (sem blocos).
pub fn save_report_blocks(uploads_dir: &Path, payload: &Value) -> Result<Option<SavedReportBlocks>, String> {
    let Some(raw_blocks) = payload.get("blocks").and_then(Value::as_array) else { return Ok(None) };
    if raw_blocks.len() > MAX_REPORT_BLOCKS {
        return Err(format!("O relatório pode ter até {MAX_REPORT_BLOCKS} partes."));
    }
    let mut saved = SavedReportBlocks::default();
    for raw_block in raw_blocks {
        if let Some(block) = save_one_block(uploads_dir, raw_block, &mut saved)? {
            saved.blocks.push(block);
        }
    }
    saved.joined_text = saved.joined_text.trim().to_string();
    Ok(Some(saved))
}

fn block_text(raw_block: &Value) -> Result<String, String> {
    let text = raw_block.get("text").and_then(Value::as_str).unwrap_or_default().trim().to_string();
    if text.chars().count() > MAX_BLOCK_TEXT_CHARS {
        return Err(format!("Cada parte do relatório pode ter até {MAX_BLOCK_TEXT_CHARS} letras."));
    }
    Ok(text)
}

/// Um bloco: tipos desconhecidos e textos vazios são ignorados.
fn save_one_block(uploads_dir: &Path, raw_block: &Value, saved: &mut SavedReportBlocks) -> Result<Option<Value>, String> {
    let block_type = raw_block.get("type").and_then(Value::as_str).unwrap_or_default();
    match block_type {
        "heading" | "text" => {
            let text = block_text(raw_block)?;
            if text.is_empty() {
                return Ok(None);
            }
            if block_type == "text" {
                saved.joined_text.push_str(&format!("{text}\n\n"));
            }
            Ok(Some(json!({ "type": block_type, "text": text })))
        }
        "image" | "audio" => {
            let prefix = if block_type == "image" { "desenho" } else { "audio" };
            let source = raw_block.get("dataUrl").or_else(|| raw_block.get("url")).and_then(Value::as_str);
            let Some(url) = save_base64_media(uploads_dir, source, prefix)? else { return Ok(None) };
            let first = if block_type == "image" { &mut saved.first_image_url } else { &mut saved.first_audio_url };
            first.get_or_insert_with(|| url.clone());
            Ok(Some(json!({ "type": block_type, "url": url })))
        }
        "result" => {
            let value = raw_block.get("value").and_then(Value::as_str).filter(|value| HYPOTHESIS_RESULTS.contains(value));
            let Some(value) = value else { return Ok(None) };
            saved.hypothesis_result = Some(value.to_string());
            Ok(Some(json!({ "type": "result", "value": value })))
        }
        _ => Ok(None),
    }
}
