use super::*;
use crate::school_actions::create_mission_report;
use crate::school_state::{build_full_school_state, seed_store_if_empty};

fn seeded_store() -> RecordStore {
    let mut store = RecordStore::open_in_memory_record_store().unwrap();
    seed_store_if_empty(&mut store).unwrap();
    store
}

fn write_report(store: &mut RecordStore, text: &str) {
    create_mission_report(store, std::path::Path::new("/nao-usada"), &json!({ "discoveryText": text })).unwrap();
}

fn is_invited(store: &RecordStore) -> bool {
    build_full_school_state(store).unwrap()["pizzeria"]["invited"] == json!(true)
}

#[test]
fn invitation_comes_with_her_third_report_and_the_sample_one_does_not_count() {
    let mut store = seeded_store();
    assert_eq!(count_own_reports(&store).unwrap(), 0);
    write_report(&mut store, "um");
    write_report(&mut store, "dois");
    assert!(!is_invited(&store), "com o de exemplo são três, mas só dois são dela");
    write_report(&mut store, "três");
    assert!(is_invited(&store));
    let letter = store.get_record("letters", PIZZERIA_INVITATION_ID).unwrap().unwrap();
    assert_eq!(letter["fromCharacterId"], json!(PIZZERIA_HOST_ID));
    assert_eq!(letter["direction"], json!("recebida"));
}

#[test]
fn old_save_with_three_reports_is_invited_once() {
    let mut store = seeded_store();
    for id in ["r1", "r2", "r3", "r4"] {
        store.put_record("reports", id, json!({ "id": id, "discoveryText": "antigo" })).unwrap();
    }
    assert!(send_pizzeria_invitation_if_due(&mut store).unwrap());
    let first = store.get_record("letters", PIZZERIA_INVITATION_ID).unwrap();
    assert!(!send_pizzeria_invitation_if_due(&mut store).unwrap());
    assert_eq!(store.get_record("letters", PIZZERIA_INVITATION_ID).unwrap(), first);
}

#[test]
fn completed_levels_are_kept_once_and_bad_ids_are_refused() {
    let mut store = seeded_store();
    complete_pizzeria_level(&mut store, "capitulo_1_prensa").unwrap();
    let first = store.list_records(PIZZERIA_LEVELS_COLLECTION).unwrap();
    complete_pizzeria_level(&mut store, "capitulo_1_prensa").unwrap();
    assert_eq!(store.list_records(PIZZERIA_LEVELS_COLLECTION).unwrap(), first);
    assert_eq!(read_pizzeria_state(&store).unwrap()["completedLevels"], json!(["capitulo_1_prensa"]));
    assert!(complete_pizzeria_level(&mut store, "../x").is_err());
}

#[test]
fn two_computers_add_up_levels_and_share_one_invitation() {
    let (mut game, mut other) = (seeded_store(), seeded_store());
    for store in [&mut game, &mut other] {
        for id in ["r1", "r2", "r3"] {
            store.put_record("reports", id, json!({ "id": id })).unwrap();
        }
        send_pizzeria_invitation_if_due(store).unwrap();
    }
    complete_pizzeria_level(&mut game, "capitulo_1_prensa").unwrap();
    complete_pizzeria_level(&mut other, "capitulo_2_prova").unwrap();
    let (from_game, from_other) = (game.records_changed_since(None).unwrap(), other.records_changed_since(None).unwrap());
    for record in &from_game {
        other.apply_remote_record(record).unwrap();
    }
    for record in &from_other {
        game.apply_remote_record(record).unwrap();
    }
    for store in [&game, &other] {
        assert_eq!(read_pizzeria_state(store).unwrap()["completedLevels"].as_array().unwrap().len(), 2);
        let invitations = store.list_records("letters").unwrap().iter().filter(|letter| letter["id"] == json!(PIZZERIA_INVITATION_ID)).count();
        assert_eq!(invitations, 1);
    }
}
