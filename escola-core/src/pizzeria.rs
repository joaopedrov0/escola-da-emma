//! Pizzaria do Diego: o convite (uma carta) depois de três relatórios da aluna e as fases que ela já
//! terminou na mesa de máquinas. O jogo desenha e simula a esteira; aqui fica só o que se guarda e
//! sincroniza. Cada fase é um registro próprio (`pizzeria_levels`), para dois computadores somarem o
//! progresso em vez de um apagar o do outro.

use crate::character_pack::is_safe_identifier;
use crate::legacy_import::STUDENT_PROFILE_RECORD_ID;
use crate::record_store::RecordStore;
use crate::school_rules::iso_timestamp_now;
use crate::school_state::{read_student_profile, seed_report_ids};
use serde_json::{json, Value};

pub const PIZZERIA_LEVELS_COLLECTION: &str = "pizzeria_levels";
/// Sempre o mesmo id: dois computadores que mandam o convite gravam a mesma carta.
pub const PIZZERIA_INVITATION_ID: &str = "carta-convite-pizzaria";
/// O dono da pizzaria é um personagem fixo (`character_roster::CANONICAL_CHARACTER_IDS`), então sempre existe.
pub const PIZZERIA_HOST_ID: &str = "diego";
/// Quantos relatórios dela (sem contar o de exemplo) trazem o convite.
pub const REPORTS_FOR_INVITATION: usize = 3;
const INVITATION_SUBJECT: &str = "Socorro, muitos pedidos!";
const INVITATION_TEXT: &str = "Abri minha pizzaria e os pedidos não param de chegar!\n\
    Você me ajuda a montar uma máquina de pizza?\n\
    Saia pela porta da frente. Espero você no balcão!";

/// Relatórios escritos por ela: o de exemplo, que vem com o jogo, não conta.
fn count_own_reports(store: &RecordStore) -> Result<usize, String> {
    let sample_ids = seed_report_ids();
    let reports = store.list_records("reports")?;
    Ok(reports.iter().filter(|report| !sample_ids.iter().any(|id| report["id"] == json!(id))).count())
}

/// Manda o convite do Diego quando ela já tem relatórios suficientes. Pode ser chamada a qualquer hora
/// (a cada relatório e ao abrir o jogo, para quem já tinha três): a carta vai uma vez só. Devolve se
/// mandou agora.
pub fn send_pizzeria_invitation_if_due(store: &mut RecordStore) -> Result<bool, String> {
    if store.get_record("letters", PIZZERIA_INVITATION_ID)?.is_some() || count_own_reports(store)? < REPORTS_FOR_INVITATION {
        return Ok(false);
    }
    let student = read_student_profile(store)?;
    let student_name = student["name"].as_str().filter(|name| !name.is_empty()).unwrap_or("Exploradora");
    let now = iso_timestamp_now();
    let letter = json!({
        "id": PIZZERIA_INVITATION_ID, "direction": "recebida", "fromCharacterId": PIZZERIA_HOST_ID, "toCharacterId": PIZZERIA_HOST_ID,
        "authorId": STUDENT_PROFILE_RECORD_ID, "authorName": student_name, "authorAvatar": "",
        "subject": INVITATION_SUBJECT, "bodyText": "", "replyText": INVITATION_TEXT,
        "paperStyle": "pergaminho", "stickers": [], "stampId": "selo_lupa", "stampIcon": "", "stampTitle": "",
        "status": "respondida", "createdAt": now, "repliedAt": now
    });
    store.put_record("letters", PIZZERIA_INVITATION_ID, letter)?;
    Ok(true)
}

/// Marca uma fase como feita. Refazer a mesma fase não muda a data da primeira vez.
pub fn complete_pizzeria_level(store: &mut RecordStore, level_id: &str) -> Result<(), String> {
    if !is_safe_identifier(level_id) {
        return Err("fase da pizzaria inválida".into());
    }
    if store.get_record(PIZZERIA_LEVELS_COLLECTION, level_id)?.is_none() {
        store.put_record(PIZZERIA_LEVELS_COLLECTION, level_id, json!({ "id": level_id, "completedAt": iso_timestamp_now() }))?;
    }
    Ok(())
}

/// O que o jogo lê em `state.pizzeria`.
pub fn read_pizzeria_state(store: &RecordStore) -> Result<Value, String> {
    let levels = store.list_records(PIZZERIA_LEVELS_COLLECTION)?;
    let completed: Vec<&Value> = levels.iter().map(|level| &level["id"]).collect();
    Ok(json!({
        "hostId": PIZZERIA_HOST_ID,
        "invitationLetterId": PIZZERIA_INVITATION_ID,
        "invited": store.get_record("letters", PIZZERIA_INVITATION_ID)?.is_some(),
        "completedLevels": completed,
        "ownReports": count_own_reports(store)?,
        "reportsForInvitation": REPORTS_FOR_INVITATION
    }))
}

#[cfg(test)]
#[path = "pizzeria_tests.rs"]
mod tests;
