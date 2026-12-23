//! Quem está na escola: os personagens embutidos e os importados, menos os que os pais removeram, e
//! quem faz o papel de mentora (escreve as cartas sobre os relatórios e abre as cenas novas).
//! Remover só esconde: o desenho e o pacote ficam, para as cartas e missões antigas continuarem
//! legíveis, e um personagem removido pode voltar. Tudo isso fica em registros sincronizados
//! (`character_roster` e `school_settings`), então chega ao jogo e não volta numa atualização.

use crate::character_pack_sync::CHARACTER_PACKS_COLLECTION;
use crate::character_picture::BUILTIN_CHARACTER_IDS;
use crate::record_store::RecordStore;
use crate::school_actions::{read_trimmed_text, respond_with_school_state};
use crate::school_rules::{iso_timestamp_now, MENTOR_CHARACTER_ID};
use crate::school_state::letters_catalog;
use serde_json::{json, Value};

pub const ROSTER_COLLECTION: &str = "character_roster";
pub const SETTINGS_COLLECTION: &str = "school_settings";
const MENTOR_SETTING_ID: &str = "mentor";

/// Todos os personagens que a escola conhece: os embutidos e os importados, removidos ou não.
pub fn known_character_ids(store: &RecordStore) -> Result<Vec<String>, String> {
    let mut ids: Vec<String> = BUILTIN_CHARACTER_IDS.iter().map(|id| id.to_string()).collect();
    for pack in store.list_records(CHARACTER_PACKS_COLLECTION)? {
        if let Some(id) = pack.pointer("/pack/id").and_then(Value::as_str) {
            if !ids.iter().any(|known| known == id) {
                ids.push(id.to_string());
            }
        }
    }
    Ok(ids)
}

pub fn removed_character_ids(store: &RecordStore) -> Result<Vec<String>, String> {
    let removed = store.list_records(ROSTER_COLLECTION)?.into_iter().filter(|entry| entry["removed"] == json!(true));
    Ok(removed.filter_map(|entry| entry["id"].as_str().map(str::to_string)).collect())
}

pub fn active_character_ids(store: &RecordStore) -> Result<Vec<String>, String> {
    let removed = removed_character_ids(store)?;
    Ok(known_character_ids(store)?.into_iter().filter(|id| !removed.contains(id)).collect())
}

/// Quem é a mentora agora: a escolhida pelos pais, se ainda está na escola; senão a Professora Emma,
/// e se ela também saiu, o primeiro personagem que ficou.
pub fn mentor_character_id(store: &RecordStore) -> Result<String, String> {
    let active = active_character_ids(store)?;
    let chosen = store.get_record(SETTINGS_COLLECTION, MENTOR_SETTING_ID)?.and_then(|setting| setting["characterId"].as_str().map(str::to_string));
    if let Some(id) = chosen.filter(|id| active.contains(id)) {
        return Ok(id);
    }
    if active.iter().any(|id| id == MENTOR_CHARACTER_ID) {
        return Ok(MENTOR_CHARACTER_ID.to_string());
    }
    Ok(active.into_iter().next().unwrap_or_else(|| MENTOR_CHARACTER_ID.to_string()))
}

/// Nome de um personagem para os textos prontos (a assinatura do perfil de carta, ou o nome do pacote).
pub fn character_display_name(store: &RecordStore, character_id: &str) -> Result<String, String> {
    if let Some(signature) = letters_catalog().pointer(&format!("/builtinLetterProfiles/{character_id}/signature")).and_then(Value::as_str) {
        return Ok(signature.to_string());
    }
    let pack = store.get_record(CHARACTER_PACKS_COLLECTION, character_id)?;
    Ok(pack.and_then(|record| record.pointer("/pack/name").and_then(Value::as_str).map(str::to_string)).unwrap_or_else(|| character_id.to_string()))
}

/// Tira um personagem da escola. Se for a mentora, `successorId` diz quem faz o papel dela; o último
/// personagem não pode sair.
pub fn remove_school_character(store: &mut RecordStore, payload: &Value) -> Result<Value, String> {
    let character_id = read_trimmed_text(payload, "id").ok_or("Diga qual personagem remover.")?;
    let active = active_character_ids(store)?;
    if !active.contains(&character_id) {
        return Err("Esse personagem não está na escola.".into());
    }
    if active.len() <= 1 {
        return Err("A escola precisa de pelo menos um personagem.".into());
    }
    if mentor_character_id(store)? == character_id {
        let successor = read_trimmed_text(payload, "successorId").ok_or("Escolha quem fica no lugar da mentora.")?;
        if successor == character_id || !active.contains(&successor) {
            return Err("Escolha outro personagem que está na escola para ser a mentora.".into());
        }
        store.put_record(SETTINGS_COLLECTION, MENTOR_SETTING_ID, json!({ "characterId": successor }))?;
    }
    store.put_record(ROSTER_COLLECTION, &character_id, json!({ "id": character_id, "removed": true, "changedAt": iso_timestamp_now() }))?;
    respond_with_school_state(store, json!({ "removed": character_id }))
}

/// Traz de volta um personagem removido.
pub fn restore_school_character(store: &mut RecordStore, payload: &Value) -> Result<Value, String> {
    let character_id = read_trimmed_text(payload, "id").ok_or("Diga qual personagem trazer de volta.")?;
    if !removed_character_ids(store)?.contains(&character_id) {
        return Err("Esse personagem não foi removido.".into());
    }
    store.put_record(ROSTER_COLLECTION, &character_id, json!({ "id": character_id, "removed": false, "changedAt": iso_timestamp_now() }))?;
    respond_with_school_state(store, json!({ "restored": character_id }))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn store_with_builtins() -> RecordStore {
        RecordStore::open_in_memory_record_store().unwrap()
    }

    #[test]
    fn removing_emma_needs_a_successor_and_the_last_one_stays() {
        let mut store = store_with_builtins();
        assert!(remove_school_character(&mut store, &json!({ "id": "professora_emma" })).unwrap_err().contains("mentora"));
        remove_school_character(&mut store, &json!({ "id": "professora_emma", "successorId": "chef_leo" })).unwrap();
        assert_eq!(mentor_character_id(&store).unwrap(), "chef_leo");
        assert_eq!(active_character_ids(&store).unwrap(), vec!["chef_leo", "astro_robo", "jardineiro_bento"]);
        remove_school_character(&mut store, &json!({ "id": "astro_robo" })).unwrap();
        remove_school_character(&mut store, &json!({ "id": "jardineiro_bento" })).unwrap();
        assert!(remove_school_character(&mut store, &json!({ "id": "chef_leo" })).unwrap_err().contains("pelo menos um"));
        restore_school_character(&mut store, &json!({ "id": "professora_emma" })).unwrap();
        assert_eq!(mentor_character_id(&store).unwrap(), "chef_leo");
        assert!(restore_school_character(&mut store, &json!({ "id": "chef_leo" })).is_err());
        assert_eq!(character_display_name(&store, "chef_leo").unwrap(), "Chef Léo");
    }

    #[test]
    fn new_missions_open_with_the_new_mentor_and_another_partner() {
        let mut store = store_with_builtins();
        remove_school_character(&mut store, &json!({ "id": "professora_emma", "successorId": "chef_leo" })).unwrap();
        let created = crate::school_actions::create_school_mission(&mut store, &json!({ "titulo": "Pão" })).unwrap();
        assert_eq!(created["mission"]["personagens"], json!({ "esquerda": "chef_leo", "direita": "astro_robo" }));
        assert_eq!(created["mission"]["roteiro"][1]["speaker"], json!("chef_leo"));
        let feedback = crate::character_letter_actions::create_report_feedback_letter(&mut store, &json!({ "id": "r1", "emmaFeedback": "Muito bem" })).unwrap();
        assert_eq!(feedback["fromCharacterId"], json!("chef_leo"));
    }
}
