//! Salvar um personagem inteiro (tela Editar da página Personagens): imagem, nome, papel, cor e o
//! perfil de carta, de uma vez. A imagem vive no pacote do personagem; o resto fica no registro dele
//! em `character_profiles` (`{ id, letter, identity }`), então nome, papel e cor mudam sem mandar a
//! imagem de novo, também nos embutidos, que nem têm pacote.

use crate::character_pack::{
    is_hex_color, is_plain_text, list_stored_packs, read_pack_from_directory, remove_stored_pack, store_character_pack,
    validate_letter_profile, CharacterPack, PackSource,
};
use crate::character_pack_sync::{record_deleted_pack, record_imported_pack};
use crate::character_picture::{build_pack_from_picture, BUILTIN_CHARACTER_IDS, DEFAULT_COLOR, DEFAULT_ROLE};
use crate::record_store::RecordStore;
use crate::school_actions::{read_trimmed_text, respond_with_school_state, text_or_default};
use serde_json::{json, Map, Value};
use std::collections::BTreeMap;
use std::path::Path;

pub const CHARACTER_PROFILES_COLLECTION: &str = "character_profiles";

struct CharacterIdentity {
    name: String,
    role: String,
    color: String,
}

fn read_character_identity(input: &Value) -> Result<CharacterIdentity, String> {
    let name = read_trimmed_text(input, "name").ok_or("Escreva o nome do personagem.")?;
    let role = text_or_default(input, "role", DEFAULT_ROLE);
    let color = text_or_default(input, "color", DEFAULT_COLOR);
    if !is_plain_text(&name) || !is_plain_text(&role) {
        return Err("O nome e o papel precisam ter até 80 letras, sem < nem >.".into());
    }
    if !is_hex_color(&color) {
        return Err("A cor do personagem é inválida.".into());
    }
    Ok(CharacterIdentity { name, role, color })
}

fn read_letter_profile(input: &Value) -> Result<BTreeMap<String, String>, String> {
    let letter: BTreeMap<String, String> = match input.get("letter") {
        Some(letter) => serde_json::from_value(letter.clone()).map_err(|_| "O papel de carta veio em formato inválido.")?,
        None => BTreeMap::new(),
    };
    validate_letter_profile(&letter)?;
    Ok(letter)
}

/// O pacote que o personagem já tem, com as mesmas imagens e o nome, o papel e a cor novos.
fn rename_stored_pack(characters_root: &Path, character_id: &str, identity: &CharacterIdentity) -> Result<PackSource, String> {
    let mut source = read_pack_from_directory(&characters_root.join(character_id))?;
    source.pack.name = identity.name.clone();
    source.pack.role = identity.role.clone();
    source.pack.color = identity.color.clone();
    Ok(source)
}

/// Pacote feito com a imagem nova; sem `id`, um personagem novo com um id que ninguém usa.
fn build_pack_with_new_picture(input: &Value, stored: &[CharacterPack], existing: Option<&CharacterPack>) -> Result<PackSource, String> {
    let stored_ids = stored.iter().map(|pack| pack.id.clone());
    let taken_ids: Vec<String> = stored_ids.chain(BUILTIN_CHARACTER_IDS.iter().map(|id| id.to_string())).collect();
    build_pack_from_picture(input, existing, &taken_ids)
}

/// Atualiza o pacote de imagens, quando há um, e devolve o id do personagem. `restoreOriginal` apaga
/// o pacote de um embutido, que volta ao desenho do app.
fn save_character_images(store: &mut RecordStore, characters_root: &Path, input: &Value, identity: &CharacterIdentity) -> Result<String, String> {
    let requested_id = read_trimmed_text(input, "id").unwrap_or_default();
    let stored: Vec<CharacterPack> = list_stored_packs(characters_root).into_iter().map(|view| view.pack).collect();
    let existing = stored.iter().find(|pack| pack.id == requested_id);
    let is_builtin = BUILTIN_CHARACTER_IDS.contains(&requested_id.as_str());
    let has_new_picture = input["pictureDataUrl"].as_str().is_some_and(|picture| !picture.is_empty());
    if !requested_id.is_empty() && existing.is_none() && !is_builtin {
        return Err("Esse personagem não existe mais.".into());
    }
    if is_builtin && !has_new_picture && input["restoreOriginal"] == json!(true) {
        remove_stored_pack(characters_root, &requested_id)?;
        record_deleted_pack(store, &requested_id)?;
        return Ok(requested_id);
    }
    let source = if has_new_picture {
        build_pack_with_new_picture(input, &stored, existing)?
    } else if existing.is_some() {
        rename_stored_pack(characters_root, &requested_id, identity)?
    } else if is_builtin {
        return Ok(requested_id);
    } else {
        return Err("Escolha a imagem do personagem.".into());
    };
    store_character_pack(characters_root, &source)?;
    record_imported_pack(store, &source)?;
    Ok(source.pack.id)
}

/// Junta o perfil novo ao que já estava salvo: uma chave que a tela não mostra (`greetingTo`) fica.
fn save_character_profile(store: &mut RecordStore, character_id: &str, identity: &CharacterIdentity, letter: BTreeMap<String, String>) -> Result<(), String> {
    let saved = store.get_record(CHARACTER_PROFILES_COLLECTION, character_id)?;
    let mut merged: Map<String, Value> = saved.and_then(|profile| profile["letter"].as_object().cloned()).unwrap_or_default();
    merged.extend(letter.into_iter().map(|(key, value)| (key, Value::String(value))));
    let identity = json!({ "name": identity.name, "role": identity.role, "color": identity.color });
    let profile = json!({ "id": character_id, "letter": merged, "identity": identity });
    store.put_record(CHARACTER_PROFILES_COLLECTION, character_id, profile)?;
    Ok(())
}

/// `input`: `{ id?, name, role?, color?, letter?, pictureDataUrl?, restoreOriginal? }`. Um personagem
/// novo (sem `id`) precisa da imagem. Nada é gravado se o nome, a cor ou o perfil forem inválidos.
pub fn save_character(store: &mut RecordStore, characters_root: &Path, input: &Value) -> Result<Value, String> {
    let identity = read_character_identity(input)?;
    let letter = read_letter_profile(input)?;
    let character_id = save_character_images(store, characters_root, input, &identity)?;
    save_character_profile(store, &character_id, &identity, letter)?;
    respond_with_school_state(store, json!({ "saved": character_id }))
}

#[cfg(test)]
#[path = "character_actions_tests.rs"]
mod tests;
