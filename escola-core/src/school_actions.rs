//! Operações da aluna e do laboratório (perfil, relatórios, carimbos, perguntas, missões).
//! Cada operação grava na tabela única e responde no mesmo formato das rotas REST legadas.

use crate::character_roster::{active_character_ids, character_display_name, mentor_character_id};
use crate::character_letter_actions::{create_report_feedback_letter, update_report_feedback_letters};
use crate::legacy_import::STUDENT_PROFILE_RECORD_ID;
use crate::media_store::save_base64_media;
use crate::pizzeria::send_pizzeria_invitation_if_due;
use crate::record_store::RecordStore;
use crate::report_blocks::{save_report_blocks, SavedReportBlocks};
use crate::school_rules::{
    badges_earned_by_report, build_default_mission_roteiro, default_sentence_starters,
    iso_timestamp_now, new_record_id, student_title_for_report_count, HYPOTHESIS_RESULTS,
};
use crate::school_state::{build_full_school_state, read_student_profile};
use serde_json::{json, Value};
use std::path::Path;

pub const DEFAULT_PARTNER_CHARACTER_ID: &str = "chef_leo";
const DEFAULT_MISSION_TIP: &str = "Observe os detalhes ao seu redor, converse com um adulto e teste sua hipótese!";

pub fn read_trimmed_text(payload: &Value, key: &str) -> Option<String> {
    payload.get(key)?.as_str().map(str::trim).filter(|text| !text.is_empty()).map(str::to_string)
}

pub fn text_or_default(payload: &Value, key: &str, fallback: &str) -> String {
    read_trimmed_text(payload, key).unwrap_or_else(|| fallback.to_string())
}

fn non_empty_array(payload: &Value, key: &str) -> Option<Value> {
    payload.get(key).filter(|v| v.as_array().is_some_and(|items| !items.is_empty())).cloned()
}

pub fn respond_with_school_state(store: &RecordStore, mut fields: Value) -> Result<Value, String> {
    fields["state"] = build_full_school_state(store)?;
    Ok(fields)
}

fn find_report_in_state(state: &Value, report_id: &str) -> Value {
    state["reports"]
        .as_array()
        .and_then(|reports| reports.iter().find(|r| r["id"] == report_id).cloned())
        .unwrap_or(Value::Null)
}

pub fn update_student_profile(store: &mut RecordStore, payload: &Value) -> Result<Value, String> {
    let mut student = read_student_profile(store)?;
    for key in ["name", "avatar"] {
        if let Some(text) = read_trimmed_text(payload, key) {
            student[key] = json!(text);
        }
    }
    // Aparência da menina que anda pela casa no jogo (escolhida no espelho da entrada).
    if let Some(look) = read_trimmed_text(payload, "playerLook") {
        if !crate::character_pack::is_safe_identifier(&look) {
            return Err("aparência inválida".into());
        }
        student["playerLook"] = json!(look);
    }
    store.put_record("student", STUDENT_PROFILE_RECORD_ID, student.clone())?;
    respond_with_school_state(store, json!({ "student": student }))
}

pub fn update_student_title(store: &mut RecordStore, report_count: usize) -> Result<(), String> {
    let mut student = read_student_profile(store)?;
    student["title"] = json!(student_title_for_report_count(report_count));
    store.put_record("student", STUDENT_PROFILE_RECORD_ID, student).map(|_| ())
}

fn unlock_report_badges(store: &mut RecordStore, badge_ids: Vec<&str>) -> Result<Vec<Value>, String> {
    let mut newly_unlocked = Vec::new();
    for badge_id in badge_ids {
        let Some(mut badge) = store.get_record("badges", badge_id)? else { continue };
        if badge["unlocked"] == json!(true) {
            continue;
        }
        badge["unlocked"] = json!(true);
        badge["unlockedAt"] = json!(iso_timestamp_now());
        store.put_record("badges", badge_id, badge.clone())?;
        newly_unlocked.push(badge);
    }
    Ok(newly_unlocked)
}

/// `hypothesisResult` só aceita os valores de `HYPOTHESIS_RESULTS`; qualquer outro vira `null`.
fn read_hypothesis_result(payload: &Value) -> Option<String> {
    read_trimmed_text(payload, "hypothesisResult").filter(|result| HYPOTHESIS_RESULTS.contains(&result.as_str()))
}

fn build_report_body(payload: &Value, discovery: String, audio_url: Option<String>, image_url: Option<String>) -> Value {
    let category = text_or_default(payload, "category", "natureza");
    json!({
        "id": new_record_id("relatorio"),
        "missionId": text_or_default(payload, "missionId", "missao-livre"),
        "missionTitle": text_or_default(payload, "missionTitle", "Descoberta Livre"),
        "category": category,
        "categoryNome": text_or_default(payload, "categoryNome", "Laboratório da Natureza"),
        "icone": text_or_default(payload, "icone", "🔍"),
        "hypothesis": text_or_default(payload, "hypothesis", ""),
        "howTested": text_or_default(payload, "howTested", ""),
        "hypothesisResult": read_hypothesis_result(payload),
        "discoveryText": discovery,
        "audioUrl": audio_url,
        "imageUrl": image_url,
        "createdAt": iso_timestamp_now(),
        "emmaFeedback": ""
    })
}

/// Relatório do formato antigo: hipótese, como testou e descoberta (obrigatória) em campos.
fn build_field_report_body(uploads_dir: &Path, payload: &Value) -> Result<Value, String> {
    let discovery = read_trimmed_text(payload, "discoveryText")
        .ok_or("O texto da descoberta é obrigatório para publicar o relatório.")?;
    let audio_url = save_base64_media(uploads_dir, payload.get("audioDataUrl").and_then(Value::as_str), "audio")?;
    let image_url = save_base64_media(uploads_dir, payload.get("imageDataUrl").and_then(Value::as_str), "desenho")?;
    Ok(build_report_body(payload, discovery, audio_url, image_url))
}

/// Relatório em blocos (texto livre do jogo): precisa de um parágrafo escrito, um desenho ou uma
/// gravação. Só com desenho ou voz também vale (o jogo pergunta antes se ela quer mandar assim).
fn build_block_report_body(payload: &Value, saved: SavedReportBlocks) -> Result<Value, String> {
    if saved.joined_text.is_empty() && saved.first_audio_url.is_none() && saved.first_image_url.is_none() {
        return Err("Escreva, desenhe ou grave alguma coisa no relatório antes de entregar.".into());
    }
    let mut report = build_report_body(payload, saved.joined_text, saved.first_audio_url, saved.first_image_url);
    report["hypothesisResult"] = json!(saved.hypothesis_result);
    report["blocks"] = json!(saved.blocks);
    Ok(report)
}

pub fn create_mission_report(store: &mut RecordStore, uploads_dir: &Path, payload: &Value) -> Result<Value, String> {
    let mut report = match save_report_blocks(uploads_dir, payload)? {
        Some(saved) => build_block_report_body(payload, saved)?,
        None => build_field_report_body(uploads_dir, payload)?,
    };
    let (has_audio, has_image) = (!report["audioUrl"].is_null(), !report["imageUrl"].is_null());
    let report_id = report["id"].as_str().unwrap_or_default().to_string();
    store.put_record("reports", &report_id, report.clone())?;
    let report_count = store.list_records("reports")?.len();
    let category = report["category"].as_str().unwrap_or_default().to_string();
    let earned = badges_earned_by_report(&category, has_audio, has_image, report_count);
    let newly_unlocked = unlock_report_badges(store, earned)?;
    update_student_title(store, report_count)?;
    send_pizzeria_invitation_if_due(store)?;
    report["stamps"] = json!([]);
    respond_with_school_state(store, json!({ "report": report, "newlyUnlockedBadges": newly_unlocked }))
}

pub fn add_report_stamp(store: &mut RecordStore, report_id: &str, payload: &Value) -> Result<Value, String> {
    store.get_record("reports", report_id)?.ok_or("Relatório não encontrado.")?;
    let stamp_id = new_record_id("stamp");
    let stamp = json!({
        "id": stamp_id,
        "reportId": report_id,
        "author": text_or_default(payload, "author", "Família"),
        "stampType": text_or_default(payload, "stampType", "orgulho"),
        "stampLabel": text_or_default(payload, "stampLabel", "Muito Orgulho!"),
        "stampIcon": text_or_default(payload, "stampIcon", "💖"),
        "comment": text_or_default(payload, "comment", ""),
        "createdAt": iso_timestamp_now()
    });
    store.put_record("stamps", &stamp_id, stamp)?;
    let state = build_full_school_state(store)?;
    Ok(json!({ "report": find_report_in_state(&state, report_id), "state": state }))
}

pub fn set_report_emma_feedback(store: &mut RecordStore, report_id: &str, payload: &Value) -> Result<Value, String> {
    let mut report = store.get_record("reports", report_id)?.ok_or("Relatório não encontrado.")?;
    let text = payload.get("emmaFeedback").or_else(|| payload.get("feedback")).and_then(Value::as_str);
    if let Some(feedback) = text {
        report["emmaFeedback"] = json!(feedback.trim());
        store.put_record("reports", report_id, report.clone())?;
        let rewritten = update_report_feedback_letters(store, report_id, feedback.trim(), payload)?;
        if rewritten == 0 && !feedback.trim().is_empty() {
            create_report_feedback_letter(store, &report, payload)?;
        }
    }
    let state = build_full_school_state(store)?;
    Ok(json!({ "report": find_report_in_state(&state, report_id), "state": state }))
}

pub fn create_student_question(store: &mut RecordStore, payload: &Value) -> Result<Value, String> {
    let question_text = read_trimmed_text(payload, "questionText").ok_or("O texto da pergunta não pode ser vazio.")?;
    let question_id = new_record_id("pergunta");
    let question = json!({
        "id": question_id, "questionText": question_text, "status": "pendente", "createdAt": iso_timestamp_now()
    });
    store.put_record("questions", &question_id, question.clone())?;
    respond_with_school_state(store, json!({ "question": question }))
}

fn mark_question_as_mission(store: &mut RecordStore, question_id: &str) -> Result<(), String> {
    if let Some(mut question) = store.get_record("questions", question_id)? {
        question["status"] = json!("transformada_em_missao");
        store.put_record("questions", question_id, question)?;
    }
    Ok(())
}

/// Quem conversa com a mentora na cena: o que os pais escolheram, senão o Chef Léo, senão o primeiro
/// personagem da escola que não é a mentora (`fallback`).
fn resolve_mission_partner(payload: &Value, mentor_id: &str, fallback: &str) -> String {
    read_trimmed_text(payload, "personagemParceiro")
        .or_else(|| payload.pointer("/personagens/direita").and_then(Value::as_str).map(str::to_string))
        .unwrap_or_else(|| if mentor_id == DEFAULT_PARTNER_CHARACTER_ID { fallback.to_string() } else { DEFAULT_PARTNER_CHARACTER_ID.to_string() })
}

fn build_mission_body(payload: &Value, title: &str, mentor: (&str, &str), partner_fallback: &str) -> Value {
    let tip = text_or_default(payload, "dicaInvestigacao", DEFAULT_MISSION_TIP);
    let partner = resolve_mission_partner(payload, mentor.0, partner_fallback);
    let roteiro = non_empty_array(payload, "roteiro")
        .or_else(|| non_empty_array(payload, "dialogo"))
        .unwrap_or_else(|| build_default_mission_roteiro(&partner, mentor, title, &tip));
    let personagens = payload
        .get("personagens")
        .filter(|v| v.is_object())
        .cloned()
        .unwrap_or_else(|| json!({ "esquerda": mentor.0, "direita": partner }));
    json!({
        "id": read_trimmed_text(payload, "id").unwrap_or_else(|| new_record_id("missao")),
        "categoria": text_or_default(payload, "categoria", "natureza"),
        "categoriaNome": text_or_default(payload, "categoriaNome", "Laboratório da Natureza"),
        "icone": text_or_default(payload, "icone", "🔍"),
        "cor": text_or_default(payload, "cor", "#6366f1"),
        "titulo": title,
        "resumo": text_or_default(payload, "resumo", "Um enigma fascinante para a nossa detetive desvendar!"),
        "dicaInvestigacao": tip,
        "sentenceStarters": non_empty_array(payload, "sentenceStarters").unwrap_or_else(|| default_sentence_starters(title, mentor.1)),
        "personagens": personagens,
        "roteiro": roteiro,
        "createdAt": iso_timestamp_now()
    })
}

pub fn create_school_mission(store: &mut RecordStore, payload: &Value) -> Result<Value, String> {
    let title = read_trimmed_text(payload, "titulo")
        .or_else(|| read_trimmed_text(payload, "title"))
        .ok_or("O título da missão é obrigatório.")?;
    if let Some(question_id) = read_trimmed_text(payload, "fromQuestionId") {
        mark_question_as_mission(store, &question_id)?;
    }
    let mentor_id = mentor_character_id();
    let mentor_name = character_display_name(store, &mentor_id)?;
    let partner_fallback = active_character_ids(store)?.into_iter().find(|id| *id != mentor_id).unwrap_or_else(|| mentor_id.clone());
    let mission = build_mission_body(payload, &title, (&mentor_id, &mentor_name), &partner_fallback);
    let mission_id = mission["id"].as_str().unwrap_or_default().to_string();
    store.put_record("missions", &mission_id, mission.clone())?;
    respond_with_school_state(store, json!({ "mission": mission }))
}

/// Os pais mudam uma missão publicada: o corpo é refeito com o mesmo id e a mesma data de criação.
/// Relatórios já entregues guardam o título que ela viu quando escreveu.
pub fn update_school_mission(store: &mut RecordStore, mission_id: &str, payload: &Value) -> Result<Value, String> {
    let old = store.get_record("missions", mission_id)?.ok_or("Missão não encontrada.")?;
    let title = read_trimmed_text(payload, "titulo").ok_or("O título da missão é obrigatório.")?;
    let mentor_id = mentor_character_id();
    let mentor_name = character_display_name(store, &mentor_id)?;
    let partner_fallback = active_character_ids(store)?.into_iter().find(|id| *id != mentor_id).unwrap_or_else(|| mentor_id.clone());
    let mut body = payload.clone();
    body["id"] = json!(mission_id);
    let mut mission = build_mission_body(&body, &title, (&mentor_id, &mentor_name), &partner_fallback);
    mission["createdAt"] = old["createdAt"].clone();
    mission["updatedAt"] = json!(iso_timestamp_now());
    store.put_record("missions", mission_id, mission.clone())?;
    respond_with_school_state(store, json!({ "mission": mission }))
}

/// Apaga a missão em todos os computadores (a remoção sincroniza). Os relatórios dela ficam na
/// estante com o título e a categoria que já guardam.
pub fn delete_school_mission(store: &mut RecordStore, mission_id: &str) -> Result<Value, String> {
    if !store.delete_record("missions", mission_id)? {
        return Err("Missão não encontrada.".into());
    }
    respond_with_school_state(store, json!({ "deletedMissionId": mission_id }))
}

#[cfg(test)]
#[path = "school_actions_tests.rs"]
mod tests;
