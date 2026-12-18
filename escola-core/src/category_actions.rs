//! Categorias de missão e de livro da estante criadas pelo admin (coleção `categories`).

use crate::character_pack::{is_hex_color, is_plain_text};
use crate::record_store::RecordStore;
use crate::school_actions::{read_trimmed_text, respond_with_school_state};
use serde_json::{json, Value};

const BUILTIN_CATEGORY_IDS: [&str; 5] = ["natureza", "cozinha", "espaco", "corpo", "invencoes"];
const MAX_CATEGORY_NAME_CHARS: usize = 40;
const MAX_CATEGORY_ICON_CHARS: usize = 8;

fn plain_ascii_letter(ch: char) -> char {
    match ch {
        'á' | 'à' | 'ã' | 'â' | 'ä' => 'a',
        'é' | 'è' | 'ê' | 'ë' => 'e',
        'í' | 'ì' | 'î' | 'ï' => 'i',
        'ó' | 'ò' | 'õ' | 'ô' | 'ö' => 'o',
        'ú' | 'ù' | 'û' | 'ü' => 'u',
        'ç' => 'c',
        other => other,
    }
}

fn slugify_category_name(name: &str) -> String {
    let slug: String = name.to_lowercase().chars().map(plain_ascii_letter).map(|ch| if ch.is_ascii_alphanumeric() { ch } else { '_' }).collect();
    let trimmed = slug.split('_').filter(|part| !part.is_empty()).collect::<Vec<_>>().join("_");
    let short: String = trimmed.chars().take(26).collect();
    if short.len() < 2 { "categoria".to_string() } else { short }
}

fn free_category_id(store: &RecordStore, slug: &str) -> Result<String, String> {
    for attempt in 1..100 {
        let candidate = if attempt == 1 { slug.to_string() } else { format!("{slug}_{attempt}") };
        if !BUILTIN_CATEGORY_IDS.contains(&candidate.as_str()) && store.get_record("categories", &candidate)?.is_none() {
            return Ok(candidate);
        }
    }
    Err("Já existem categorias demais com esse nome.".into())
}

pub fn create_category(store: &mut RecordStore, payload: &Value) -> Result<Value, String> {
    let name = read_trimmed_text(payload, "name").filter(|name| is_plain_text(name) && name.chars().count() <= MAX_CATEGORY_NAME_CHARS).ok_or("Escreva um nome simples para a categoria (até 40 letras).")?;
    let color = read_trimmed_text(payload, "color").filter(|color| is_hex_color(color)).unwrap_or_else(|| "#6b4a2e".to_string());
    let icon = read_trimmed_text(payload, "icon").filter(|icon| is_plain_text(icon) && icon.chars().count() <= MAX_CATEGORY_ICON_CHARS).unwrap_or_else(|| "🔍".to_string());
    let id = free_category_id(store, &slugify_category_name(&name))?;
    let category = json!({ "id": id, "name": name, "color": color, "icon": icon });
    store.put_record("categories", &id, category.clone())?;
    respond_with_school_state(store, json!({ "category": category }))
}

#[cfg(test)]
#[path = "category_actions_tests.rs"]
mod tests;
