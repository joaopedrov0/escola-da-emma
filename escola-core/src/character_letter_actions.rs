//! Correio dos personagens: carta que o personagem envia primeiro à Exploradora e o perfil de carta
//! de cada personagem editado pelo admin (coleção `character_profiles`, sincronizável, sem tocar no pacote).

use crate::character_pack::{is_safe_identifier, validate_letter_profile};
use crate::legacy_import::STUDENT_PROFILE_RECORD_ID;
use crate::record_store::RecordStore;
use crate::school_actions::{read_trimmed_text, respond_with_school_state};
use crate::character_roster::mentor_character_id;
use crate::school_rules::{iso_timestamp_now, new_record_id};
use crate::school_state::read_student_profile;
use serde_json::{json, Value};
use std::collections::BTreeMap;

pub const MAX_CHARACTER_LETTER_CHARS: usize = 900;
/// Saudação e despedida (com a assinatura) de uma carta de personagem, como os pais escreveram nela.
/// Sem elas, a carta usa as do perfil do personagem (as cartas de antes ficam como eram).
pub const LETTER_FRAME_KEYS: [&str; 2] = ["greetingText", "closingText"];
const MAX_FRAME_CHARS: usize = 200;

/// Copia para a carta a saudação e a despedida que vieram no pedido (texto vazio vale: os pais
/// apagaram). O que não veio fica como estava.
pub fn apply_letter_frame(letter: &mut Value, payload: &Value) {
    for key in LETTER_FRAME_KEYS {
        if let Some(text) = payload[key].as_str() {
            let kept: String = text.trim().chars().take(MAX_FRAME_CHARS).collect();
            letter[key] = json!(kept);
        }
    }
}

pub fn create_character_letter(store: &mut RecordStore, payload: &Value) -> Result<Value, String> {
    let character_id = read_trimmed_text(payload, "fromCharacterId").filter(|id| is_safe_identifier(id)).ok_or("Escolha o personagem que escreve a carta.")?;
    let body: String = read_trimmed_text(payload, "bodyText").ok_or("Escreva a carta do personagem.")?.chars().take(MAX_CHARACTER_LETTER_CHARS).collect();
    let student = read_student_profile(store)?;
    let student_name = student["name"].as_str().filter(|name| !name.is_empty()).unwrap_or("Exploradora");
    let now = iso_timestamp_now();
    let mut letter = json!({
        "id": new_record_id("carta"), "direction": "recebida", "fromCharacterId": character_id, "toCharacterId": character_id,
        "authorId": STUDENT_PROFILE_RECORD_ID, "authorName": student_name, "authorAvatar": "",
        "subject": read_trimmed_text(payload, "subject").unwrap_or_else(|| "Uma carta para você".to_string()),
        "bodyText": "", "replyText": body, "paperStyle": "pergaminho", "stickers": [],
        "stampId": "selo_lupa", "stampIcon": "", "stampTitle": "", "status": "respondida", "createdAt": now, "repliedAt": now
    });
    apply_letter_frame(&mut letter, payload);
    let letter_id = letter["id"].as_str().unwrap_or_default().to_string();
    store.put_record("letters", &letter_id, letter.clone())?;
    respond_with_school_state(store, json!({ "letter": letter }))
}

/// Carta da mentora (a Professora Emma, se os pais não trocaram) que responde a um relatório (mesmo formato de `create_character_letter`,
/// com `reportId`). O texto é o parecer do relatório; editar o parecer no app reescreve a carta.
pub fn create_report_feedback_letter(store: &mut RecordStore, report: &Value) -> Result<Value, String> {
    let student = read_student_profile(store)?;
    let student_name = student["name"].as_str().filter(|name| !name.is_empty()).unwrap_or("Exploradora");
    let mission_title = report["missionTitle"].as_str().filter(|title| !title.is_empty()).unwrap_or("sua descoberta");
    let mentor_id = mentor_character_id();
    let letter = json!({
        "id": new_record_id("carta"), "direction": "recebida", "fromCharacterId": mentor_id, "toCharacterId": mentor_id,
        "reportId": report["id"], "authorId": STUDENT_PROFILE_RECORD_ID, "authorName": student_name, "authorAvatar": "",
        "subject": format!("Sobre o seu relatório: {mission_title}"), "bodyText": "", "replyText": report["emmaFeedback"],
        "paperStyle": "pergaminho", "stickers": [], "stampId": "selo_lupa", "stampIcon": "", "stampTitle": "",
        "status": "respondida", "createdAt": report["createdAt"], "repliedAt": report["createdAt"]
    });
    let letter_id = letter["id"].as_str().unwrap_or_default().to_string();
    store.put_record("letters", &letter_id, letter.clone())?;
    Ok(letter)
}

/// Reescreve a carta da Emma ligada ao relatório quando o parecer muda (com a saudação e a despedida
/// que vierem em `payload`). Devolve quantas mudaram.
pub fn update_report_feedback_letters(store: &mut RecordStore, report_id: &str, feedback: &str, payload: &Value) -> Result<usize, String> {
    let linked: Vec<Value> = store.list_records("letters")?.into_iter().filter(|letter| letter["reportId"] == json!(report_id)).collect();
    for mut letter in linked.iter().cloned() {
        letter["replyText"] = json!(feedback);
        apply_letter_frame(&mut letter, payload);
        let letter_id = letter["id"].as_str().unwrap_or_default().to_string();
        store.put_record("letters", &letter_id, letter)?;
    }
    Ok(linked.len())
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
