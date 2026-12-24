use super::*;
use crate::school_actions::{create_mission_report, create_school_mission};
use crate::school_admin::set_student_name;
use crate::school_state::{build_full_school_state, seed_store_if_empty};

fn school_with_history() -> RecordStore {
    let mut store = RecordStore::open_in_memory_record_store().unwrap();
    seed_store_if_empty(&mut store).unwrap();
    let uploads = std::env::temp_dir().join(format!("escola-reset-{}", std::process::id()));
    create_school_mission(&mut store, &json!({ "titulo": "Pão" })).unwrap();
    create_mission_report(&mut store, &uploads, &json!({ "discoveryText": "Cresce!", "category": "cozinha" })).unwrap();
    store.put_record("letters", "carta-1", json!({ "id": "carta-1", "subject": "Oi" })).unwrap();
    store.put_record(CHARACTER_PROFILES_COLLECTION, "chef_leo", json!({ "id": "chef_leo", "name": "Chef Leonardo" })).unwrap();
    store.put_record("categories", "fisica", json!({ "id": "fisica", "name": "Física" })).unwrap();
    set_student_name(&mut store, &json!({ "name": "Clara" })).unwrap();
    store
}

fn count(state: &Value, key: &str) -> usize {
    state[key].as_array().map(Vec::len).unwrap_or(0)
}

#[test]
fn reset_keeping_characters_erases_the_school_but_not_the_cast() {
    let mut store = school_with_history();
    let (response, removed_packs) = reset_school(&mut store, &json!({ "mode": "manter_personagens", "confirmWord": "recomeçar" })).unwrap();
    let state = &response["state"];
    for key in ["missions", "reports", "letters", "questions"] {
        assert_eq!(count(state, key), 0, "{key} devia sumir");
    }
    assert!(state["badges"].as_array().unwrap().iter().all(|badge| badge["unlocked"] == json!(false)));
    assert_eq!(state["student"]["title"], json!(student_title_for_report_count(0)));
    assert_eq!((state["student"]["name"].as_str(), count(state, "characterProfiles"), count(state, "categories")), (Some("Clara"), 1, 1));
    assert!(removed_packs.is_empty());
}

#[test]
fn reset_everything_also_brings_characters_and_name_back() {
    let mut store = school_with_history();
    let (response, _) = reset_school(&mut store, &json!({ "mode": "tudo", "confirmWord": "RECOMEÇAR" })).unwrap();
    let state = &response["state"];
    assert_eq!((count(state, "characterProfiles"), count(state, "categories"), count(state, "missions")), (0, 0, 0));
    assert_eq!(state["student"]["name"], json!("Exploradora"));
    let researcher = state["accounts"].as_array().unwrap().iter().find(|a| a["role"] == "pesquisadora").cloned().unwrap();
    assert_eq!(researcher["name"], json!("Exploradora"));
    assert!(reset_school(&mut store, &json!({ "mode": "tudo", "confirmWord": "sim" })).is_err());
    assert!(reset_school(&mut store, &json!({ "mode": "outro", "confirmWord": "RECOMEÇAR" })).is_err());
}

/// O jogo estava fora da rede: tinha um relatório que o app nunca viu. Depois da sincronização, o
/// recomeço apaga esse relatório lá, e o que ela fizer depois fica.
#[test]
fn reset_reaches_the_other_computer_and_old_unknown_data_goes_too() {
    let mut app = school_with_history();
    let mut game = RecordStore::open_in_memory_record_store().unwrap();
    for record in app.records_changed_since(None).unwrap() {
        game.apply_remote_record(&record).unwrap();
    }
    game.put_record("reports", "feito-offline", json!({ "id": "feito-offline", "createdAt": "x" })).unwrap();
    std::thread::sleep(std::time::Duration::from_millis(5));
    reset_school(&mut app, &json!({ "mode": "manter_personagens", "confirmWord": "RECOMEÇAR" })).unwrap();
    for record in app.records_changed_since(None).unwrap() {
        game.apply_remote_record(&record).unwrap();
    }
    apply_school_reset_marker(&mut game).unwrap();
    let after = build_full_school_state(&game).unwrap();
    assert_eq!((count(&after, "reports"), count(&after, "missions"), count(&after, "letters")), (0, 0, 0));
    std::thread::sleep(std::time::Duration::from_millis(5));
    game.put_record("reports", "depois", json!({ "id": "depois", "createdAt": "y" })).unwrap();
    apply_school_reset_marker(&mut game).unwrap();
    assert_eq!(count(&build_full_school_state(&game).unwrap(), "reports"), 1, "o relatório novo fica");
    for record in game.records_changed_since(None).unwrap() {
        app.apply_remote_record(&record).unwrap();
    }
    apply_school_reset_marker(&mut app).unwrap();
    let ids: Vec<Value> = build_full_school_state(&app).unwrap()["reports"].as_array().unwrap().iter().map(|r| r["id"].clone()).collect();
    assert_eq!(ids, vec![json!("depois")], "o relatório velho não volta para o app");
}
