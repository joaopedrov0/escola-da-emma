//! Oficina de montar: os desenhos guiados que ela já montou e quantos treinos ela resolveu em cada
//! nível. O jogo cria e confere os desenhos; aqui fica só o que se guarda e sincroniza. Cada desenho
//! guiado é um registro (`workshop_progress`), e cada computador conta os treinos feitos nele num
//! registro próprio: assim dois computadores somam o progresso em vez de um apagar o do outro.

use crate::character_pack::is_safe_identifier;
use crate::record_store::RecordStore;
use crate::school_rules::iso_timestamp_now;
use serde_json::{json, Map, Value};

pub const WORKSHOP_PROGRESS_COLLECTION: &str = "workshop_progress";
pub const HIGHEST_TRAINING_LEVEL: u64 = 5;
const TRAINING_RECORD_PREFIX: &str = "treino-";

/// Marca um desenho guiado como montado. Montar de novo não muda a data da primeira vez.
pub fn complete_workshop_drawing(store: &mut RecordStore, drawing_id: &str) -> Result<(), String> {
    if !is_safe_identifier(drawing_id) {
        return Err("desenho da oficina inválido".into());
    }
    if store.get_record(WORKSHOP_PROGRESS_COLLECTION, drawing_id)?.is_none() {
        store.put_record(WORKSHOP_PROGRESS_COLLECTION, drawing_id, json!({ "id": drawing_id, "completedAt": iso_timestamp_now() }))?;
    }
    Ok(())
}

/// Soma um treino resolvido no nível, na conta deste computador.
pub fn count_workshop_training(store: &mut RecordStore, level: u64) -> Result<(), String> {
    if !(1..=HIGHEST_TRAINING_LEVEL).contains(&level) {
        return Err("nível de treino inválido".into());
    }
    let record_id = format!("{TRAINING_RECORD_PREFIX}{}", store.device_id());
    let mut tally = store.get_record(WORKSHOP_PROGRESS_COLLECTION, &record_id)?.unwrap_or_else(|| json!({ "id": record_id, "solvedByLevel": {} }));
    let solved = tally["solvedByLevel"][level.to_string()].as_u64().unwrap_or(0);
    tally["solvedByLevel"][level.to_string()] = json!(solved + 1);
    store.put_record(WORKSHOP_PROGRESS_COLLECTION, &record_id, tally).map(|_| ())
}

/// O que o jogo lê em `state.workshop`: os treinos já somados entre os computadores.
pub fn read_workshop_state(store: &RecordStore) -> Result<Value, String> {
    let (tallies, drawings): (Vec<Value>, Vec<Value>) =
        store.list_records(WORKSHOP_PROGRESS_COLLECTION)?.into_iter().partition(|record| record["solvedByLevel"].is_object());
    let completed: Vec<&Value> = drawings.iter().map(|drawing| &drawing["id"]).collect();
    let mut solved_by_level = Map::new();
    for level in 1..=HIGHEST_TRAINING_LEVEL {
        let solved: u64 = tallies.iter().filter_map(|tally| tally["solvedByLevel"][level.to_string()].as_u64()).sum();
        solved_by_level.insert(level.to_string(), json!(solved));
    }
    Ok(json!({ "completedDrawings": completed, "trainingSolvedByLevel": solved_by_level }))
}

#[cfg(test)]
#[path = "workshop_tests.rs"]
mod tests;
