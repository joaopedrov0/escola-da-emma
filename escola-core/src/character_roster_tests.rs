use super::*;
use crate::character_pack_sync::CHARACTER_PACKS_COLLECTION;

fn empty_store() -> RecordStore {
    RecordStore::open_in_memory_record_store().unwrap()
}

#[test]
fn canonical_characters_stay_and_the_others_come_and_go() {
    let mut store = empty_store();
    assert!(remove_school_character(&mut store, &json!({ "id": "professora_emma" })).unwrap_err().contains("lugar próprio"));
    assert!(remove_school_character(&mut store, &json!({ "id": "diego" })).unwrap_err().contains("Diego"));
    remove_school_character(&mut store, &json!({ "id": "astro_robo" })).unwrap();
    assert_eq!(active_character_ids(&store).unwrap(), vec!["professora_emma", "chef_leo", "jardineiro_bento", "diego"]);
    restore_school_character(&mut store, &json!({ "id": "astro_robo" })).unwrap();
    assert!(restore_school_character(&mut store, &json!({ "id": "chef_leo" })).is_err());
    assert_eq!(character_display_name(&store, "diego").unwrap(), "Diego");
}

#[test]
fn emma_removed_by_version_0_3_3_comes_back_as_the_mentor() {
    let mut store = empty_store();
    store.put_record(ROSTER_COLLECTION, "professora_emma", json!({ "id": "professora_emma", "removed": true })).unwrap();
    store.put_record("school_settings", "mentor", json!({ "characterId": "chef_leo" })).unwrap();
    assert!(removed_character_ids(&store).unwrap().is_empty());
    assert_eq!(mentor_character_id(), "professora_emma");
    let state = crate::school_state::build_full_school_state(&store).unwrap();
    assert_eq!(state["mentorCharacterId"], json!("professora_emma"));
    assert_eq!(state["removedCharacterIds"], json!([]));
}

#[test]
fn a_diego_the_parents_made_is_the_same_character() {
    let mut store = empty_store();
    store.put_record(CHARACTER_PACKS_COLLECTION, "diego", json!({ "pack": { "id": "diego", "name": "Diego" } })).unwrap();
    let ids = known_character_ids(&store).unwrap();
    assert_eq!(ids.iter().filter(|id| *id == "diego").count(), 1);
}

#[test]
fn new_missions_open_with_emma_and_another_partner() {
    let mut store = empty_store();
    let created = crate::school_actions::create_school_mission(&mut store, &json!({ "titulo": "Pão" })).unwrap();
    assert_eq!(created["mission"]["personagens"], json!({ "esquerda": "professora_emma", "direita": "chef_leo" }));
    let feedback = crate::character_letter_actions::create_report_feedback_letter(&mut store, &json!({ "id": "r1", "emmaFeedback": "Muito bem" }), &json!({})).unwrap();
    assert_eq!(feedback["fromCharacterId"], json!("professora_emma"));
}
