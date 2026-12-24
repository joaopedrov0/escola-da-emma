use super::*;
use crate::record_store::RecordStore;

fn store_with_student() -> RecordStore {
    let mut store = RecordStore::open_in_memory_record_store().unwrap();
    store.put_record("student", "perfil", json!({ "name": "Emma" })).unwrap();
    store
}

#[test]
fn character_letter_is_stored_as_received_and_already_answered() {
    let mut store = store_with_student();
    let result = create_character_letter(&mut store, &json!({ "fromCharacterId": "chef_leo", "subject": "Receita", "bodyText": "Oi, Emma!" })).unwrap();
    let letter = &result["letter"];
    assert_eq!((letter["direction"].as_str(), letter["status"].as_str()), (Some("recebida"), Some("respondida")));
    assert_eq!((letter["replyText"].as_str(), letter["authorName"].as_str()), (Some("Oi, Emma!"), Some("Emma")));
    assert!(create_character_letter(&mut store, &json!({ "fromCharacterId": "../x", "bodyText": "Oi" })).is_err());
    assert!(create_character_letter(&mut store, &json!({ "fromCharacterId": "chef_leo", "bodyText": "  " })).is_err());
}

#[test]
fn letter_profile_is_validated_before_saving() {
    let mut store = store_with_student();
    let good = BTreeMap::from([("signature".to_string(), "Chef Léo".to_string()), ("sealColor".to_string(), "#aa3322".to_string())]);
    assert!(save_character_letter_profile(&mut store, "chef_leo", &good).is_ok());
    assert!(store.get_record("character_profiles", "chef_leo").unwrap().is_some());
    let bad = BTreeMap::from([("signature".to_string(), "<b>x</b>".to_string())]);
    assert!(save_character_letter_profile(&mut store, "chef_leo", &bad).is_err());
    assert!(save_character_letter_profile(&mut store, "../x", &good).is_err());
}

#[test]
fn greeting_and_closing_written_by_the_parents_stay_in_that_letter() {
    let mut store = store_with_student();
    let plain = create_character_letter(&mut store, &json!({ "fromCharacterId": "chef_leo", "bodyText": "Oi" })).unwrap();
    assert!(plain["letter"].get("greetingText").is_none(), "sem os campos, a carta usa o perfil, como antes");
    let framed = create_character_letter(&mut store, &json!({ "fromCharacterId": "chef_leo", "bodyText": "Oi",
        "greetingText": " Querida Emma! ", "closingText": "Até logo,\nChef Léo", "replyText": "ignorado" })).unwrap();
    assert_eq!((framed["letter"]["greetingText"].as_str(), framed["letter"]["closingText"].as_str()), (Some("Querida Emma!"), Some("Até logo,\nChef Léo")));
    let mut letter = framed["letter"].clone();
    apply_letter_frame(&mut letter, &json!({ "greetingText": "" }));
    assert_eq!((letter["greetingText"].as_str(), letter["closingText"].as_str()), (Some(""), Some("Até logo,\nChef Léo")));
    assert!(store.get_record("character_profiles", "chef_leo").unwrap().is_none(), "o perfil do personagem não muda");
}
