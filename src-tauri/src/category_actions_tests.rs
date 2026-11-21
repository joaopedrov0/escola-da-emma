use super::*;

#[test]
fn category_gets_a_safe_unique_id_and_valid_fields() {
    let mut store = RecordStore::open_in_memory_record_store().unwrap();
    let first = create_category(&mut store, &json!({ "name": "Física & Ímãs", "color": "#336699", "icon": "🧲" })).unwrap();
    assert_eq!(first["category"]["id"], json!("fisica_imas"));
    let second = create_category(&mut store, &json!({ "name": "Física & Ímãs" })).unwrap();
    assert_eq!(second["category"]["id"], json!("fisica_imas_2"));
    assert_eq!(second["category"]["color"], json!("#6b4a2e"));
    let builtin = create_category(&mut store, &json!({ "name": "Natureza" })).unwrap();
    assert_eq!(builtin["category"]["id"], json!("natureza_2"));
}

#[test]
fn category_rejects_markup_and_empty_names() {
    let mut store = RecordStore::open_in_memory_record_store().unwrap();
    assert!(create_category(&mut store, &json!({ "name": "<b>x</b>" })).is_err());
    assert!(create_category(&mut store, &json!({ "name": "   " })).is_err());
}
