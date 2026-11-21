//! Converte o `data/db.json` do servidor Node legado em registros da tabela única.
//! Carimbos saem de dentro de `reports[].stamps` e viram a coleção `stamps` (com `reportId`).

use crate::record_store::RecordStore;
use serde_json::{Map, Value};
use std::collections::BTreeMap;

const LEGACY_LIST_COLLECTIONS: [&str; 6] = ["missions", "reports", "questions", "badges", "accounts", "letters"];
pub const STUDENT_PROFILE_RECORD_ID: &str = "perfil";

type RecordItem = (String, String, Value);

fn read_string_id(item: &Value) -> Option<String> {
    item.get("id")?.as_str().filter(|id| !id.is_empty()).map(str::to_string)
}

fn split_report_stamps(report: &Value, report_id: &str) -> (Value, Vec<RecordItem>) {
    let mut body: Map<String, Value> = report.as_object().cloned().unwrap_or_default();
    let stamps = body.remove("stamps").and_then(|v| v.as_array().cloned()).unwrap_or_default();
    let stamp_items = stamps
        .into_iter()
        .filter_map(|mut stamp| {
            let stamp_id = read_string_id(&stamp)?;
            stamp.as_object_mut()?.insert("reportId".into(), Value::String(report_id.to_string()));
            Some(("stamps".to_string(), stamp_id, stamp))
        })
        .collect();
    (Value::Object(body), stamp_items)
}

fn collect_legacy_list(collection: &str, list: &[Value], skipped: &mut usize) -> Vec<RecordItem> {
    let mut items = Vec::new();
    for entry in list {
        let Some(id) = read_string_id(entry).filter(|_| entry.is_object()) else {
            *skipped += 1;
            continue;
        };
        if collection == "reports" {
            let (report_body, stamp_items) = split_report_stamps(entry, &id);
            items.push((collection.to_string(), id, report_body));
            items.extend(stamp_items);
        } else {
            items.push((collection.to_string(), id, entry.clone()));
        }
    }
    items
}

pub struct LegacyImportSummary {
    pub imported_per_collection: BTreeMap<String, usize>,
    pub skipped_entries: usize,
}

pub fn build_legacy_record_items(snapshot: &Value) -> Result<(Vec<RecordItem>, usize), String> {
    let root = snapshot.as_object().ok_or("o db.json precisa ser um objeto")?;
    let mut skipped = 0;
    let mut items = Vec::new();
    if let Some(student) = root.get("student").filter(|s| s.is_object()) {
        items.push(("student".to_string(), STUDENT_PROFILE_RECORD_ID.to_string(), student.clone()));
    }
    for collection in LEGACY_LIST_COLLECTIONS {
        if let Some(list) = root.get(collection).and_then(Value::as_array) {
            items.extend(collect_legacy_list(collection, list, &mut skipped));
        }
    }
    Ok((items, skipped))
}

pub fn import_legacy_snapshot(store: &mut RecordStore, snapshot: &Value) -> Result<LegacyImportSummary, String> {
    let (items, skipped_entries) = build_legacy_record_items(snapshot)?;
    let mut imported_per_collection = BTreeMap::new();
    for (collection, _, _) in &items {
        *imported_per_collection.entry(collection.clone()).or_insert(0) += 1;
    }
    store.put_records_atomically(items)?;
    Ok(LegacyImportSummary { imported_per_collection, skipped_entries })
}
