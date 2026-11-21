use super::*;
use crate::legacy_import::{import_legacy_snapshot, STUDENT_PROFILE_RECORD_ID};
use serde_json::json;

fn memory_store() -> RecordStore {
    RecordStore::open_in_memory_record_store().unwrap()
}

fn sync_all_records(from: &RecordStore, to: &mut RecordStore) {
    for record in from.records_changed_since(None).unwrap() {
        to.apply_remote_record(&record).unwrap();
    }
}

#[test]
fn puts_gets_and_lists_in_creation_order() {
    let mut store = memory_store();
    store.put_record("letters", "carta-2", json!({"subject": "B"})).unwrap();
    store.put_record("letters", "carta-1", json!({"subject": "A"})).unwrap();
    store.put_record("letters", "carta-2", json!({"subject": "B editada"})).unwrap();
    assert_eq!(store.get_record("letters", "carta-1").unwrap(), Some(json!({"subject": "A"})));
    let subjects: Vec<_> = store.list_records("letters").unwrap().iter().map(|b| b["subject"].clone()).collect();
    assert_eq!(subjects, vec![json!("B editada"), json!("A")]);
}

#[test]
fn rejects_invalid_collection_id_and_body() {
    let mut store = memory_store();
    assert!(store.put_record("Cartas", "x", json!({})).is_err());
    assert!(store.put_record("letters", "", json!({})).is_err());
    assert!(store.put_record("letters", "x", json!([1, 2])).is_err());
}

#[test]
fn delete_hides_record_but_keeps_tombstone_for_sync() {
    let mut store = memory_store();
    store.put_record("questions", "p1", json!({"questionText": "Por quê?"})).unwrap();
    assert!(store.delete_record("questions", "p1").unwrap());
    assert!(!store.delete_record("questions", "p1").unwrap());
    assert!(store.list_records("questions").unwrap().is_empty());
    let changes = store.records_changed_since(None).unwrap();
    assert_eq!(changes.len(), 1);
    assert!(changes[0].deleted && changes[0].body == json!({}));
}

#[test]
fn two_devices_converge_after_syncing_both_ways() {
    let (mut pc, mut notebook) = (memory_store(), memory_store());
    pc.put_record("letters", "c1", json!({"subject": "do PC"})).unwrap();
    notebook.put_record("reports", "r1", json!({"hypothesis": "do notebook"})).unwrap();
    sync_all_records(&pc, &mut notebook);
    sync_all_records(&notebook, &mut pc);
    assert_eq!(pc.records_changed_since(None).unwrap(), notebook.records_changed_since(None).unwrap());
    assert_eq!(pc.count_live_records().unwrap(), 2);
}

#[test]
fn concurrent_edit_resolves_to_the_newest_write_on_both_sides() {
    let (mut pc, mut notebook) = (memory_store(), memory_store());
    pc.put_record("letters", "c1", json!({"replyText": ""})).unwrap();
    sync_all_records(&pc, &mut notebook);
    pc.put_record("letters", "c1", json!({"replyText": "resposta do PC"})).unwrap();
    notebook.put_record("letters", "c1", json!({"replyText": "resposta do notebook"})).unwrap();
    sync_all_records(&pc, &mut notebook);
    sync_all_records(&notebook, &mut pc);
    let winner_pc = pc.get_record("letters", "c1").unwrap();
    assert_eq!(winner_pc, notebook.get_record("letters", "c1").unwrap());
}

#[test]
fn older_remote_record_never_overwrites_newer_local_one() {
    let (mut pc, mut notebook) = (memory_store(), memory_store());
    pc.put_record("missions", "m1", json!({"titulo": "antigo"})).unwrap();
    let stale = pc.records_changed_since(None).unwrap().remove(0);
    sync_all_records(&pc, &mut notebook);
    notebook.put_record("missions", "m1", json!({"titulo": "novo"})).unwrap();
    assert!(!notebook.apply_remote_record(&stale).unwrap());
    assert_eq!(notebook.get_record("missions", "m1").unwrap(), Some(json!({"titulo": "novo"})));
}

#[test]
fn local_write_after_sync_is_newer_than_what_was_received() {
    let (mut pc, mut notebook) = (memory_store(), memory_store());
    pc.put_record("letters", "c1", json!({"v": 1})).unwrap();
    sync_all_records(&pc, &mut notebook);
    let received = notebook.records_changed_since(None).unwrap()[0].updated_at.clone();
    let local = notebook.put_record("letters", "c1", json!({"v": 2})).unwrap();
    assert!(local.updated_at > received);
}

#[test]
fn reopening_file_keeps_data_device_id_and_clock_order() {
    let path = std::env::temp_dir().join(format!("escola-store-{}.sqlite3", std::process::id()));
    let _ = std::fs::remove_file(&path);
    let (device, first_stamp) = {
        let mut store = RecordStore::open_record_store(&path).unwrap();
        let record = store.put_record("letters", "c1", json!({"v": 1})).unwrap();
        (store.device_id().to_string(), record.updated_at)
    };
    let mut reopened = RecordStore::open_record_store(&path).unwrap();
    assert_eq!(reopened.device_id(), device);
    assert_eq!(reopened.get_record("letters", "c1").unwrap(), Some(json!({"v": 1})));
    assert!(reopened.put_record("letters", "c2", json!({})).unwrap().updated_at > first_stamp);
}

#[test]
fn imports_legacy_db_json_and_splits_report_stamps() {
    let mut store = memory_store();
    let snapshot = json!({
        "student": {"name": "Aluna", "title": "Detetive"},
        "reports": [{"id": "relatorio-1", "hypothesis": "h", "stamps": [{"id": "stamp-1", "tipo": "estrela"}]}],
        "letters": [{"id": "carta-1"}, {"semId": true}],
        "desconhecida": [{"id": "x"}]
    });
    let summary = import_legacy_snapshot(&mut store, &snapshot).unwrap();
    assert_eq!(summary.skipped_entries, 1);
    assert_eq!(summary.imported_per_collection.get("stamps"), Some(&1));
    let report = store.get_record("reports", "relatorio-1").unwrap().unwrap();
    assert!(report.get("stamps").is_none());
    assert_eq!(store.get_record("stamps", "stamp-1").unwrap().unwrap()["reportId"], json!("relatorio-1"));
    assert!(store.get_record("student", STUDENT_PROFILE_RECORD_ID).unwrap().is_some());
    assert!(store.list_records("desconhecida").unwrap().is_empty());
}
