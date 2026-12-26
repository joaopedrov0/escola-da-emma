use super::*;
use crate::school_reset::{apply_school_reset_marker, reset_school};
use crate::school_state::{build_full_school_state, seed_store_if_empty};

fn seeded_store() -> RecordStore {
    let mut store = RecordStore::open_in_memory_record_store().unwrap();
    seed_store_if_empty(&mut store).unwrap();
    store
}

fn workshop_state(store: &RecordStore) -> Value {
    build_full_school_state(store).unwrap()["workshop"].clone()
}

fn send_records(from: &RecordStore, to: &mut RecordStore) {
    for record in from.records_changed_since(None).unwrap() {
        to.apply_remote_record(&record).unwrap();
    }
}

#[test]
fn drawings_are_kept_once_and_bad_values_are_refused() {
    let mut store = seeded_store();
    assert_eq!(workshop_state(&store)["completedDrawings"], json!([]));
    complete_workshop_drawing(&mut store, "escada").unwrap();
    let first = store.get_record(WORKSHOP_PROGRESS_COLLECTION, "escada").unwrap();
    complete_workshop_drawing(&mut store, "escada").unwrap();
    assert_eq!(store.get_record(WORKSHOP_PROGRESS_COLLECTION, "escada").unwrap(), first);
    assert_eq!(workshop_state(&store)["completedDrawings"], json!(["escada"]));
    assert!(complete_workshop_drawing(&mut store, "../x").is_err());
    assert!(count_workshop_training(&mut store, 0).is_err());
    assert!(count_workshop_training(&mut store, HIGHEST_TRAINING_LEVEL + 1).is_err());
}

/// Cada computador conta os treinos dele; a soma é a mesma nos dois, quantas vezes sincronizarem.
#[test]
fn two_computers_add_up_training() {
    let (mut game, mut other) = (seeded_store(), seeded_store());
    count_workshop_training(&mut game, 1).unwrap();
    count_workshop_training(&mut game, 1).unwrap();
    count_workshop_training(&mut other, 1).unwrap();
    count_workshop_training(&mut other, 3).unwrap();
    complete_workshop_drawing(&mut other, "podio").unwrap();
    for _round in 0..2 {
        send_records(&game, &mut other);
        send_records(&other, &mut game);
    }
    for store in [&game, &other] {
        let state = workshop_state(store);
        assert_eq!((&state["trainingSolvedByLevel"]["1"], &state["trainingSolvedByLevel"]["3"]), (&json!(3), &json!(1)));
        assert_eq!(state["completedDrawings"], json!(["podio"]));
    }
}

/// Os dois jeitos de recomeçar limpam a oficina, também no outro computador, e a conta recomeça do um.
#[test]
fn both_resets_clear_the_workshop_on_both_computers() {
    for mode in ["tudo", "manter_personagens"] {
        let (mut app, mut game) = (seeded_store(), seeded_store());
        complete_workshop_drawing(&mut game, "escada").unwrap();
        count_workshop_training(&mut game, 2).unwrap();
        std::thread::sleep(std::time::Duration::from_millis(5));
        reset_school(&mut app, &json!({ "mode": mode, "confirmWord": "RECOMEÇAR" })).unwrap();
        send_records(&app, &mut game);
        apply_school_reset_marker(&mut game).unwrap();
        let cleared = workshop_state(&game);
        assert_eq!((&cleared["completedDrawings"], &cleared["trainingSolvedByLevel"]["2"]), (&json!([]), &json!(0)), "{mode}");
        std::thread::sleep(std::time::Duration::from_millis(5));
        count_workshop_training(&mut game, 2).unwrap();
        apply_school_reset_marker(&mut game).unwrap();
        send_records(&game, &mut app);
        assert_eq!(workshop_state(&app)["trainingSolvedByLevel"]["2"], json!(1), "{mode}");
    }
}
