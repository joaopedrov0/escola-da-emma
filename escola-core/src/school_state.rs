//! Monta o estado completo consumido pelo frontend (mesmo formato do `getFullState()` legado)
//! e semeia o banco na primeira execução a partir de `data/seed.json` embutido no executável.

use crate::character_roster::{mentor_character_id, removed_character_ids, CANONICAL_CHARACTER_IDS};
use crate::legacy_import::{build_legacy_record_items, STUDENT_PROFILE_RECORD_ID};
use crate::pizzeria::read_pizzeria_state;
use crate::record_store::RecordStore;
use crate::workshop::read_workshop_state;
use serde_json::{json, Value};
use std::sync::OnceLock;

const SEED_JSON: &str = include_str!("../../data/seed.json");
const LETTERS_CATALOG_JSON: &str = include_str!("../../data/letters-catalog.json");

/// Catálogo do Correio (papéis, tintas, letras, adesivos, selos e perfis de carta dos personagens
/// embutidos): fonte única para o núcleo, o app e o jogo, entregue em `lettersCatalog`.
pub fn letters_catalog() -> &'static Value {
    static CATALOG: OnceLock<Value> = OnceLock::new();
    CATALOG.get_or_init(|| serde_json::from_str(LETTERS_CATALOG_JSON).expect("data/letters-catalog.json inválido"))
}

/// Ids dos relatórios de exemplo do seed, para as regras que só contam os que ela escreveu.
pub fn seed_report_ids() -> &'static [String] {
    static IDS: OnceLock<Vec<String>> = OnceLock::new();
    IDS.get_or_init(|| {
        let seed: Value = serde_json::from_str(SEED_JSON).expect("data/seed.json inválido");
        let reports = seed["reports"].as_array().cloned().unwrap_or_default();
        reports.iter().filter_map(|report| report["id"].as_str().map(str::to_string)).collect()
    })
}

/// Nome da exploradora que os pais escolheram no app: fica num registro só dele, para o jogo, que
/// grava o perfil (título, roupa) ao mesmo tempo, não desfazer a troca na sincronização.
pub const STUDENT_NAME_COLLECTION: &str = "student_name";

pub fn read_student_profile(store: &RecordStore) -> Result<Value, String> {
    let mut student = store.get_record("student", STUDENT_PROFILE_RECORD_ID)?.unwrap_or_else(|| json!({}));
    let chosen = store.get_record(STUDENT_NAME_COLLECTION, STUDENT_PROFILE_RECORD_ID)?;
    if let Some(name) = chosen.as_ref().and_then(|record| record["name"].as_str()).filter(|name| !name.is_empty()) {
        student["name"] = json!(name);
    }
    Ok(student)
}

fn created_at_of(item: &Value) -> &str {
    item.get("createdAt").and_then(Value::as_str).unwrap_or("")
}

fn sort_newest_first(mut items: Vec<Value>) -> Vec<Value> {
    items.sort_by(|a, b| created_at_of(b).cmp(created_at_of(a)));
    items
}

pub fn sanitize_account_for_state(account: &Value) -> Value {
    let mut safe = account.clone();
    if let Some(fields) = safe.as_object_mut() {
        fields.remove("pin");
    }
    safe
}

fn embed_report_stamps(reports: Vec<Value>, stamps: &[Value]) -> Vec<Value> {
    reports
        .into_iter()
        .map(|mut report| {
            let report_id = report.get("id").and_then(Value::as_str).unwrap_or("").to_string();
            let mut own: Vec<Value> = stamps
                .iter()
                .filter(|s| s.get("reportId").and_then(Value::as_str) == Some(report_id.as_str()))
                .cloned()
                .collect();
            own.sort_by(|a, b| created_at_of(a).cmp(created_at_of(b)));
            if let Some(fields) = report.as_object_mut() {
                fields.insert("stamps".into(), Value::Array(own));
            }
            report
        })
        .collect()
}

pub fn build_full_school_state(store: &RecordStore) -> Result<Value, String> {
    let stamps = store.list_records("stamps")?;
    let reports = embed_report_stamps(store.list_records("reports")?, &stamps);
    let accounts: Vec<Value> = store.list_records("accounts")?.iter().map(sanitize_account_for_state).collect();
    Ok(json!({
        "student": read_student_profile(store)?,
        "missions": store.list_records("missions")?,
        "reports": sort_newest_first(reports),
        "questions": sort_newest_first(store.list_records("questions")?),
        "badges": store.list_records("badges")?,
        "accounts": accounts,
        "letters": sort_newest_first(store.list_records("letters")?),
        "characterProfiles": store.list_records("character_profiles")?,
        "categories": store.list_records("categories")?,
        "removedCharacterIds": removed_character_ids(store)?,
        "mentorCharacterId": mentor_character_id(),
        "canonicalCharacterIds": CANONICAL_CHARACTER_IDS,
        "pizzeria": read_pizzeria_state(store)?,
        "lettersCatalog": letters_catalog(),
        "workshop": read_workshop_state(store)?
    }))
}

pub fn seed_store_if_empty(store: &mut RecordStore) -> Result<bool, String> {
    if store.count_live_records()? > 0 {
        return Ok(false);
    }
    let seed: Value = serde_json::from_str(SEED_JSON).map_err(|e| format!("seed.json inválido: {e}"))?;
    let (items, _) = build_legacy_record_items(&seed)?;
    store.put_baseline_records(items)?;
    Ok(true)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::school_rules::{FONT_IDS, INK_IDS, PAPER_STYLES, STICKER_IDS};

    fn catalog_keys(section: &str) -> Vec<String> {
        let mut keys: Vec<String> = letters_catalog()[section].as_object().unwrap().keys().cloned().collect();
        keys.sort();
        keys
    }

    fn sorted(ids: &[&str]) -> Vec<String> {
        let mut keys: Vec<String> = ids.iter().map(|id| id.to_string()).collect();
        keys.sort();
        keys
    }

    #[test]
    fn letters_catalog_matches_rust_validation_lists() {
        assert_eq!(catalog_keys("papers"), sorted(&PAPER_STYLES));
        assert_eq!(catalog_keys("inks"), sorted(&INK_IDS));
        assert_eq!(catalog_keys("fonts"), sorted(&FONT_IDS));
        assert_eq!(catalog_keys("stickers"), sorted(&STICKER_IDS));
        assert!(letters_catalog()["builtinLetterProfiles"]["professora_emma"]["signature"].is_string());
    }
}
