use super::*;
use crate::character_pack_sync::CHARACTER_PACKS_COLLECTION;
use std::fs;
use std::path::PathBuf;

const PNG_DATA_URL: &str = "data:image/png;base64,aGVsbG8=";

fn scratch_characters_dir(label: &str) -> PathBuf {
    let dir = std::env::temp_dir().join(format!("escola-character-{label}-{}", std::process::id()));
    let _ = fs::remove_dir_all(&dir);
    fs::create_dir_all(&dir).unwrap();
    dir
}

fn saved_profile(store: &RecordStore, character_id: &str) -> Value {
    store.get_record(CHARACTER_PROFILES_COLLECTION, character_id).unwrap().unwrap()
}

#[test]
fn builtin_changes_name_and_letter_without_a_picture() {
    let (mut store, root) = (RecordStore::open_in_memory_record_store().unwrap(), scratch_characters_dir("builtin"));
    store.put_record(CHARACTER_PROFILES_COLLECTION, "chef_leo", json!({ "id": "chef_leo", "letter": { "greetingTo": "Oi, Chef!" } })).unwrap();
    let input = json!({ "id": "chef_leo", "name": "Chef Leonardo", "role": "Cozinheiro", "color": "#ea580c", "letter": { "signature": "Leonardo" } });
    let response = save_character(&mut store, &root, &input).unwrap();
    assert_eq!(response["saved"], json!("chef_leo"));
    let profile = saved_profile(&store, "chef_leo");
    assert_eq!(profile["identity"], json!({ "name": "Chef Leonardo", "role": "Cozinheiro", "color": "#ea580c" }));
    assert_eq!(profile["letter"], json!({ "greetingTo": "Oi, Chef!", "signature": "Leonardo" }));
    assert_eq!(response["state"]["characterProfiles"][0]["identity"]["name"], json!("Chef Leonardo"));
    assert!(list_stored_packs(&root).is_empty());
}

#[test]
fn new_character_needs_a_picture_and_keeps_it_when_renamed() {
    let (mut store, root) = (RecordStore::open_in_memory_record_store().unwrap(), scratch_characters_dir("novo"));
    assert!(save_character(&mut store, &root, &json!({ "name": "Dona Lúcia" })).is_err());
    let created = save_character(&mut store, &root, &json!({ "name": "Dona Lúcia", "pictureDataUrl": PNG_DATA_URL })).unwrap();
    assert_eq!(created["saved"], json!("dona_lucia"));
    save_character(&mut store, &root, &json!({ "id": "dona_lucia", "name": "Lúcia", "role": "Bibliotecária", "color": "#336699" })).unwrap();
    let packs = list_stored_packs(&root);
    assert_eq!((packs.len(), packs[0].pack.name.as_str(), packs[0].pack.role.as_str()), (1, "Lúcia", "Bibliotecária"));
    assert_eq!(fs::read(root.join("dona_lucia").join("retrato.png")).unwrap(), b"hello");
    assert_eq!(store.list_records(CHARACTER_PACKS_COLLECTION).unwrap()[0]["pack"]["name"], json!("Lúcia"));
}

#[test]
fn builtin_with_a_picture_goes_back_to_the_original_drawing() {
    let (mut store, root) = (RecordStore::open_in_memory_record_store().unwrap(), scratch_characters_dir("original"));
    save_character(&mut store, &root, &json!({ "id": "professora_emma", "name": "Emma", "pictureDataUrl": PNG_DATA_URL })).unwrap();
    assert_eq!(list_stored_packs(&root).len(), 1);
    save_character(&mut store, &root, &json!({ "id": "professora_emma", "name": "Emma", "restoreOriginal": true })).unwrap();
    assert!(list_stored_packs(&root).is_empty());
    assert!(store.list_records(CHARACTER_PACKS_COLLECTION).unwrap().is_empty());
    assert_eq!(saved_profile(&store, "professora_emma")["identity"]["name"], json!("Emma"));
}

#[test]
fn invalid_character_changes_nothing() {
    let (mut store, root) = (RecordStore::open_in_memory_record_store().unwrap(), scratch_characters_dir("invalido"));
    let bad_inputs = [
        json!({ "id": "chef_leo", "name": " " }),
        json!({ "id": "chef_leo", "name": "<b>Léo</b>" }),
        json!({ "id": "chef_leo", "name": "Léo", "color": "azul" }),
        json!({ "id": "chef_leo", "name": "Léo", "letter": { "signature": "<b>x</b>" } }),
        json!({ "id": "../x", "name": "Léo" }),
        json!({ "id": "quem_nao_existe", "name": "Léo" }),
        json!({ "name": "Léo", "pictureDataUrl": PNG_DATA_URL, "letter": { "sealColor": "verde" } }),
    ];
    for input in bad_inputs {
        assert!(save_character(&mut store, &root, &input).is_err(), "{input}");
    }
    assert!(store.list_records(CHARACTER_PROFILES_COLLECTION).unwrap().is_empty() && list_stored_packs(&root).is_empty());
}
