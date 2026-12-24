//! Quem está na escola: os personagens embutidos e os importados, menos os que os pais removeram.
//! Os personagens fixos (`CANONICAL_CHARACTER_IDS`) têm um lugar próprio no jogo e nunca saem: a
//! Professora Emma, a mentora (escreve as cartas sobre os relatórios e abre as cenas das missões), e
//! o Diego, da pizzaria. Um personagem fixo pode trocar de imagem, mas não pode ser removido; um
//! registro antigo que o removeu (versão 0.3.3) é ignorado, mesmo vindo de outro computador.
//! Os outros só mandam e recebem cartas e aparecem nas histórias. Remover só esconde: o desenho e o
//! pacote ficam, para as cartas e missões antigas continuarem legíveis, e ele pode voltar. A lista
//! fica no registro sincronizado `character_roster`, então chega ao jogo e não volta numa atualização.

use crate::character_pack_sync::CHARACTER_PACKS_COLLECTION;
use crate::character_picture::BUILTIN_CHARACTER_IDS;
use crate::record_store::RecordStore;
use crate::school_actions::{read_trimmed_text, respond_with_school_state};
use crate::school_rules::{iso_timestamp_now, MENTOR_CHARACTER_ID};
use crate::school_state::letters_catalog;
use serde_json::{json, Value};

pub const ROSTER_COLLECTION: &str = "character_roster";
/// Personagens com lugar próprio no jogo. Para um novo (com o mapa da escola), basta pôr o id aqui.
pub const CANONICAL_CHARACTER_IDS: [&str; 2] = [MENTOR_CHARACTER_ID, "diego"];

pub fn is_canonical_character(character_id: &str) -> bool {
    CANONICAL_CHARACTER_IDS.contains(&character_id)
}

/// Todos os personagens que a escola conhece: os embutidos e os importados, removidos ou não. Um
/// pacote com o mesmo id de um embutido (um Diego que os pais já tinham feito) é o mesmo personagem.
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

/// Quem saiu da escola; um personagem fixo nunca entra nesta lista.
pub fn removed_character_ids(store: &RecordStore) -> Result<Vec<String>, String> {
    let removed = store.list_records(ROSTER_COLLECTION)?.into_iter().filter(|entry| entry["removed"] == json!(true));
    Ok(removed.filter_map(|entry| entry["id"].as_str().map(str::to_string)).filter(|id| !is_canonical_character(id)).collect())
}

pub fn active_character_ids(store: &RecordStore) -> Result<Vec<String>, String> {
    let removed = removed_character_ids(store)?;
    Ok(known_character_ids(store)?.into_iter().filter(|id| !removed.contains(id)).collect())
}

/// A mentora é sempre a Professora Emma, que é fixa (a escolha de outra mentora da 0.3.3 é ignorada).
pub fn mentor_character_id() -> String {
    MENTOR_CHARACTER_ID.to_string()
}

/// Nome de um personagem para os textos prontos (a assinatura do perfil de carta, ou o nome do pacote).
pub fn character_display_name(store: &RecordStore, character_id: &str) -> Result<String, String> {
    if let Some(signature) = letters_catalog().pointer(&format!("/builtinLetterProfiles/{character_id}/signature")).and_then(Value::as_str) {
        return Ok(signature.to_string());
    }
    let pack = store.get_record(CHARACTER_PACKS_COLLECTION, character_id)?;
    Ok(pack.and_then(|record| record.pointer("/pack/name").and_then(Value::as_str).map(str::to_string)).unwrap_or_else(|| character_id.to_string()))
}

/// Tira um personagem da escola; os fixos não saem.
pub fn remove_school_character(store: &mut RecordStore, payload: &Value) -> Result<Value, String> {
    let character_id = read_trimmed_text(payload, "id").ok_or("Diga qual personagem remover.")?;
    if is_canonical_character(&character_id) {
        let name = character_display_name(store, &character_id)?;
        return Err(format!("{name} tem um lugar próprio no jogo e não pode sair da escola. Dá para trocar a imagem."));
    }
    if !active_character_ids(store)?.contains(&character_id) {
        return Err("Esse personagem não está na escola.".into());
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
#[path = "character_roster_tests.rs"]
mod tests;
