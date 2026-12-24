use super::*;
use crate::school_state::{build_full_school_state, seed_store_if_empty};

fn seeded_store() -> RecordStore {
    let mut store = RecordStore::open_in_memory_record_store().unwrap();
    seed_store_if_empty(&mut store).unwrap();
    store
}

#[test]
fn parents_rename_her_and_the_game_profile_cannot_undo_it() {
    let mut store = seeded_store();
    let renamed = set_student_name(&mut store, &json!({ "name": "  Clara  " })).unwrap();
    assert_eq!(renamed["student"]["name"], json!("Clara"));
    let researcher = renamed["state"]["accounts"].as_array().unwrap().iter().find(|a| a["role"] == "pesquisadora").cloned().unwrap();
    assert_eq!(researcher["name"], json!("Clara"));
    // O jogo grava o perfil com o nome velho (título novo antes de sincronizar): o nome escolhido vence.
    let mut stale = store.get_record("student", STUDENT_PROFILE_RECORD_ID).unwrap().unwrap();
    stale["name"] = json!("Exploradora");
    store.put_record("student", STUDENT_PROFILE_RECORD_ID, stale).unwrap();
    assert_eq!(build_full_school_state(&store).unwrap()["student"]["name"], json!("Clara"));
    assert!(set_student_name(&mut store, &json!({ "name": "   " })).is_err());
    assert!(set_student_name(&mut store, &json!({ "name": "x".repeat(41) })).is_err());
}
