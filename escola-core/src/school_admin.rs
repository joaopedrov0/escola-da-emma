//! O que os pais mudam na escola inteira pelo app: o nome da exploradora.

use crate::legacy_import::STUDENT_PROFILE_RECORD_ID;
use crate::record_store::RecordStore;
use crate::school_actions::{read_trimmed_text, respond_with_school_state};
use crate::school_rules::iso_timestamp_now;
use crate::school_state::{read_student_profile, STUDENT_NAME_COLLECTION};
use serde_json::{json, Value};

const MAX_STUDENT_NAME_CHARS: usize = 40;

/// Troca o nome dela em todo lugar: o registro do nome (que vence na sincronização), o perfil (que
/// as versões antigas leem) e a conta "pesquisadora" da lista de contas.
pub fn write_student_name(store: &mut RecordStore, name: &str) -> Result<(), String> {
    store.put_record(STUDENT_NAME_COLLECTION, STUDENT_PROFILE_RECORD_ID, json!({ "name": name, "updatedAt": iso_timestamp_now() }))?;
    let mut student = read_student_profile(store)?;
    student["name"] = json!(name);
    store.put_record("student", STUDENT_PROFILE_RECORD_ID, student)?;
    for mut account in store.list_records("accounts")?.into_iter().filter(|account| account["role"] == "pesquisadora") {
        if account["name"] != json!(name) {
            account["name"] = json!(name);
            let account_id = account["id"].as_str().unwrap_or_default().to_string();
            store.put_record("accounts", &account_id, account)?;
        }
    }
    Ok(())
}

pub fn set_student_name(store: &mut RecordStore, payload: &Value) -> Result<Value, String> {
    let name = read_trimmed_text(payload, "name").ok_or("Escreva o nome dela.")?;
    if name.chars().count() > MAX_STUDENT_NAME_CHARS {
        return Err(format!("O nome tem no máximo {MAX_STUDENT_NAME_CHARS} letras."));
    }
    write_student_name(store, &name)?;
    respond_with_school_state(store, json!({ "student": read_student_profile(store)? }))
}

#[cfg(test)]
#[path = "school_admin_tests.rs"]
mod tests;
