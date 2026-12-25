//! Recomeçar do zero, pelo app dos pais. Dois jeitos: `tudo` apaga tudo o que a escola juntou e
//! volta os personagens, as categorias e o nome dela ao começo; `manter_personagens` apaga o mesmo
//! menos os personagens, as categorias, o nome e a roupa dela. Os dois apagam missões, relatórios,
//! carimbos, cartas, perguntas, a pizzaria, a oficina, as medalhas e o título. Contas e pareamento ficam.
//!
//! As remoções viram tombstones e chegam ao outro computador na sincronização. Para o que o outro
//! computador tinha e este nunca viu (um relatório feito com o jogo fora da rede), fica o registro
//! `school_resets/ultimo` com o carimbo do recomeço: depois de cada sincronização,
//! `apply_school_reset_marker` apaga, em cada computador, o que for mais velho que ele.

use crate::character_pack_sync::CHARACTER_PACKS_COLLECTION;
use crate::character_actions::CHARACTER_PROFILES_COLLECTION;
use crate::character_roster::ROSTER_COLLECTION;
use crate::legacy_import::STUDENT_PROFILE_RECORD_ID;
use crate::pizzeria::PIZZERIA_LEVELS_COLLECTION;
use crate::record_store::RecordStore;
use crate::school_actions::{read_trimmed_text, respond_with_school_state};
use crate::school_rules::{iso_timestamp_now, student_title_for_report_count};
use crate::school_state::STUDENT_NAME_COLLECTION;
use crate::workshop::WORKSHOP_PROGRESS_COLLECTION;
use serde_json::{json, Value};

const RESETS_COLLECTION: &str = "school_resets";
const RESET_RECORD_ID: &str = "ultimo";
const EVERYTHING: &str = "tudo";
const KEEP_CHARACTERS: &str = "manter_personagens";
const DEFAULT_STUDENT_NAME: &str = "Exploradora";
const ALWAYS_ERASED: [&str; 7] =
    ["missions", "reports", "stamps", "letters", "questions", PIZZERIA_LEVELS_COLLECTION, WORKSHOP_PROGRESS_COLLECTION];
const ERASED_WITH_EVERYTHING: [&str; 5] =
    [CHARACTER_PROFILES_COLLECTION, CHARACTER_PACKS_COLLECTION, ROSTER_COLLECTION, "categories", STUDENT_NAME_COLLECTION];

fn erased_collections(mode: &str) -> Vec<&'static str> {
    let mut collections = ALWAYS_ERASED.to_vec();
    if mode == EVERYTHING {
        collections.extend(ERASED_WITH_EVERYTHING);
    }
    collections
}

/// Registros vivos da coleção mais velhos que `reset_at`.
fn stamps_older_than(store: &RecordStore, collection: &str, reset_at: &str) -> Result<Vec<String>, String> {
    Ok(store.list_live_record_stamps(collection)?.into_iter().filter(|(_, at)| at.as_str() < reset_at).map(|(id, _)| id).collect())
}

/// Apaga o que é mais velho que o recomeço gravado (se houver um). Devolve os pacotes de personagem
/// apagados, para quem chama tirar as imagens do disco.
pub fn apply_school_reset_marker(store: &mut RecordStore) -> Result<Vec<String>, String> {
    let Some(marker) = store.get_record(RESETS_COLLECTION, RESET_RECORD_ID)? else { return Ok(Vec::new()) };
    let (Some(mode), Some(reset_at)) = (marker["mode"].as_str(), marker["resetAt"].as_str()) else { return Ok(Vec::new()) };
    let (mode, reset_at) = (mode.to_string(), reset_at.to_string());
    let mut removed_packs = Vec::new();
    for collection in erased_collections(&mode) {
        for id in stamps_older_than(store, collection, &reset_at)? {
            store.delete_record(collection, &id)?;
            if collection == CHARACTER_PACKS_COLLECTION {
                removed_packs.push(id);
            }
        }
    }
    lock_old_badges(store, &reset_at)?;
    reset_old_student_profile(store, &mode, &reset_at)?;
    Ok(removed_packs)
}

fn lock_old_badges(store: &mut RecordStore, reset_at: &str) -> Result<(), String> {
    for id in stamps_older_than(store, "badges", reset_at)? {
        let Some(mut badge) = store.get_record("badges", &id)? else { continue };
        if badge["unlocked"] == json!(true) {
            badge["unlocked"] = json!(false);
            badge.as_object_mut().map(|fields| fields.remove("unlockedAt"));
            store.put_record("badges", &id, badge)?;
        }
    }
    Ok(())
}

fn reset_old_student_profile(store: &mut RecordStore, mode: &str, reset_at: &str) -> Result<(), String> {
    if stamps_older_than(store, "student", reset_at)?.iter().all(|id| id != STUDENT_PROFILE_RECORD_ID) {
        return Ok(());
    }
    let mut student = store.get_record("student", STUDENT_PROFILE_RECORD_ID)?.unwrap_or_else(|| json!({}));
    student["title"] = json!(student_title_for_report_count(0));
    if mode == EVERYTHING {
        student["name"] = json!(DEFAULT_STUDENT_NAME);
        student.as_object_mut().map(|fields| fields.remove("playerLook"));
        rename_researcher_accounts(store)?;
    }
    store.put_record("student", STUDENT_PROFILE_RECORD_ID, student).map(|_| ())
}

fn rename_researcher_accounts(store: &mut RecordStore) -> Result<(), String> {
    for mut account in store.list_records("accounts")?.into_iter().filter(|account| account["role"] == "pesquisadora") {
        account["name"] = json!(DEFAULT_STUDENT_NAME);
        let account_id = account["id"].as_str().unwrap_or_default().to_string();
        store.put_record("accounts", &account_id, account)?;
    }
    Ok(())
}

/// O botão do app: grava o recomeço e já apaga aqui. A confirmação (três passos e a palavra
/// digitada) fica no app; aqui só se exige o modo e `confirmWord` "RECOMEÇAR".
pub fn reset_school(store: &mut RecordStore, payload: &Value) -> Result<(Value, Vec<String>), String> {
    let mode = read_trimmed_text(payload, "mode").filter(|mode| mode == EVERYTHING || mode == KEEP_CHARACTERS).ok_or("Escolha como recomeçar.")?;
    if read_trimmed_text(payload, "confirmWord").map(|word| word.to_uppercase()) != Some("RECOMEÇAR".to_string()) {
        return Err("Digite RECOMEÇAR para confirmar.".into());
    }
    let first = store.put_record(RESETS_COLLECTION, RESET_RECORD_ID, json!({ "mode": mode }))?;
    store.put_record(RESETS_COLLECTION, RESET_RECORD_ID, json!({ "mode": mode, "resetAt": first.updated_at, "requestedAt": iso_timestamp_now() }))?;
    let removed_packs = apply_school_reset_marker(store)?;
    Ok((respond_with_school_state(store, json!({ "mode": mode }))?, removed_packs))
}

#[cfg(test)]
#[path = "school_reset_tests.rs"]
mod tests;
