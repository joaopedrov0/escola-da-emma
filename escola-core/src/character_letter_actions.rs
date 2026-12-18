//! Correio dos personagens: carta que o personagem envia primeiro à Exploradora e o perfil de carta
//! de cada personagem editado pelo admin (coleção `character_profiles`, sincronizável, sem tocar no pacote).

use crate::character_pack::{is_safe_identifier, validate_letter_profile};
use crate::legacy_import::STUDENT_PROFILE_RECORD_ID;
use crate::record_store::RecordStore;
use crate::school_actions::{read_trimmed_text, respond_with_school_state};
use crate::school_rules::{iso_timestamp_now, new_record_id};
use crate::school_state::read_student_profile;
use serde_json::{json, Value};
use std::collections::BTreeMap;

pub const MAX_CHARACTER_LETTER_CHARS: usize = 900;

pub fn create_character_letter(store: &mut RecordStore, payload: &Value) -> Result<Value, String> {
    let character_id = read_trimmed_text(payload, "fromCharacterId").filter(|id| is_safe_identifier(id)).ok_or("Escolha o personagem que escreve a carta.")?;
    let body: String = read_trimmed_text(payload, "bodyText").ok_or("Escreva a carta do personagem.")?.chars().take(MAX_CHARACTER_LETTER_CHARS).collect();
    let student = read_student_profile(store)?;
    let student_name = student["name"].as_str().filter(|name| !name.is_empty()).unwrap_or("Exploradora");
    let now = iso_timestamp_now();
    let letter = json!({
        "id": new_record_id("carta"), "direction": "recebida", "fromCharacterId": character_id, "toCharacterId": character_id,
        "authorId": STUDENT_PROFILE_RECORD_ID, "authorName": student_name, "authorAvatar": "",
        "subject": read_trimmed_text(payload, "subject").unwrap_or_else(|| "Uma carta para você".to_string()),
        "bodyText": "", "replyText": body, "paperStyle": "pergaminho", "stickers": [],
        "stampId": "selo_lupa", "stampIcon": "", "stampTitle": "", "status": "respondida", "createdAt": now, "repliedAt": now
    });
    let letter_id = letter["id"].as_str().unwrap_or_default().to_string();
    store.put_record("letters", &letter_id, letter.clone())?;
    respond_with_school_state(store, json!({ "letter": letter }))
}

pub fn save_character_letter_profile(store: &mut RecordStore, character_id: &str, letter: &BTreeMap<String, String>) -> Result<Value, String> {
    if !is_safe_identifier(character_id) {
        return Err("Personagem inválido.".into());
    }
    validate_letter_profile(letter)?;
    store.put_record("character_profiles", character_id, json!({ "id": character_id, "letter": letter }))?;
    respond_with_school_state(store, json!({ "saved": character_id }))
}

#[cfg(test)]
#[path = "character_letter_actions_tests.rs"]
mod tests;
