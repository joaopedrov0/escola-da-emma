//! Contas (login simples por PIN, criação, edição de perfil) e Correio da Emma (envio e resposta).
//! Papéis são separação de interface, não segurança: o PIN só não é enviado ao frontend.

use crate::legacy_import::STUDENT_PROFILE_RECORD_ID;
use crate::record_store::RecordStore;
use crate::character_pack::is_safe_identifier;
use crate::school_actions::{read_trimmed_text, respond_with_school_state, text_or_default};
use crate::school_rules::{default_avatar_for_role, iso_timestamp_now, new_record_id, role_label_for, sanitize_letter_stickers, FONT_IDS, INK_IDS, MENTOR_CHARACTER_ID, PAPER_STYLES};
use crate::school_state::{read_student_profile, sanitize_account_for_state};
use serde_json::{json, Value};

const DEFAULT_ACCOUNT_PIN: &str = "1234";

fn value_as_plain_text(value: Option<&Value>) -> String {
    match value {
        Some(Value::String(text)) => text.trim().to_string(),
        Some(Value::Number(number)) => number.to_string(),
        _ => String::new(),
    }
}

fn sync_researcher_into_student(store: &mut RecordStore, account: &Value) -> Result<(), String> {
    if account["role"] != "pesquisadora" {
        return Ok(());
    }
    let mut student = read_student_profile(store)?;
    student["name"] = account["name"].clone();
    student["avatar"] = account["avatar"].clone();
    store.put_record("student", STUDENT_PROFILE_RECORD_ID, student).map(|_| ())
}

pub fn login_school_account(store: &mut RecordStore, payload: &Value) -> Result<Value, String> {
    let account_id = read_trimmed_text(payload, "accountId").ok_or("Conta não encontrada.")?;
    let account = store.get_record("accounts", &account_id)?.ok_or("Conta não encontrada.")?;
    let stored_pin = value_as_plain_text(account.get("pin"));
    if !stored_pin.is_empty() && stored_pin != value_as_plain_text(payload.get("pin")) {
        return Err("PIN incorreto. Tente novamente!".into());
    }
    respond_with_school_state(store, json!({ "account": sanitize_account_for_state(&account) }))
}

/// PIN que abre os ajustes dos pais no jogo: vale o PIN de qualquer conta `pais` ou `admin`.
/// Uma conta adulta sem PIN deixa entrar sem PIN, como no login do app.
pub fn verify_parent_pin(store: &RecordStore, pin: &str) -> Result<bool, String> {
    let typed_pin = pin.trim();
    Ok(store.list_records("accounts")?.iter().any(|account| {
        let is_adult = matches!(account.get("role").and_then(Value::as_str), Some("pais" | "admin"));
        let stored_pin = value_as_plain_text(account.get("pin"));
        is_adult && (stored_pin.is_empty() || stored_pin == typed_pin)
    }))
}

pub fn create_school_account(store: &mut RecordStore, payload: &Value) -> Result<Value, String> {
    let name = read_trimmed_text(payload, "name").ok_or("O nome da conta é obrigatório.")?;
    let role = text_or_default(payload, "role", "");
    let role_label = role_label_for(&role).ok_or("Papel inválido. Use pesquisadora, pais ou admin.")?;
    let account_id = new_record_id(&format!("acc-{role}"));
    let account = json!({
        "id": account_id,
        "name": name,
        "role": role,
        "roleLabel": role_label,
        "avatar": text_or_default(payload, "avatar", default_avatar_for_role(&role)),
        "pin": text_or_default(payload, "pin", DEFAULT_ACCOUNT_PIN),
        "createdAt": iso_timestamp_now()
    });
    store.put_record("accounts", &account_id, account.clone())?;
    sync_researcher_into_student(store, &account)?;
    respond_with_school_state(store, json!({ "account": sanitize_account_for_state(&account) }))
}

pub fn update_school_account(store: &mut RecordStore, account_id: &str, payload: &Value) -> Result<Value, String> {
    let mut account = store.get_record("accounts", account_id)?.ok_or("Conta não encontrada.")?;
    for key in ["name", "avatar"] {
        if let Some(text) = read_trimmed_text(payload, key) {
            account[key] = json!(text);
        }
    }
    let new_pin = value_as_plain_text(payload.get("pin"));
    if !new_pin.is_empty() {
        account["pin"] = json!(new_pin);
    }
    store.put_record("accounts", account_id, account.clone())?;
    sync_researcher_into_student(store, &account)?;
    respond_with_school_state(store, json!({ "account": sanitize_account_for_state(&account) }))
}

fn pick_allowed_id(payload: &Value, key: &str, allowed: &[&str]) -> Value {
    read_trimmed_text(payload, key).filter(|value| allowed.contains(&value.as_str())).map(Value::String).unwrap_or(Value::Null)
}

fn pick_addressed_character(payload: &Value) -> String {
    read_trimmed_text(payload, "toCharacterId").filter(|id| is_safe_identifier(id)).unwrap_or_else(|| MENTOR_CHARACTER_ID.to_string())
}

fn build_letter_body(payload: &Value, body_text: String, student: &Value) -> Value {
    let paper = text_or_default(payload, "paperStyle", "pergaminho");
    let student_name = student["name"].as_str().filter(|n| !n.is_empty()).unwrap_or("Exploradora");
    let student_avatar = student["avatar"].as_str().filter(|a| !a.is_empty()).unwrap_or("👩‍🔬");
    json!({
        "id": new_record_id("carta"),
        "authorId": text_or_default(payload, "authorId", "acc-pesquisadora"),
        "authorName": text_or_default(payload, "authorName", student_name),
        "authorAvatar": text_or_default(payload, "authorAvatar", student_avatar),
        "subject": text_or_default(payload, "subject", "Minha carta"),
        "toCharacterId": pick_addressed_character(payload),
        "inkId": pick_allowed_id(payload, "inkId", &INK_IDS),
        "fontId": pick_allowed_id(payload, "fontId", &FONT_IDS),
        "bodyText": body_text,
        "stickers": sanitize_letter_stickers(&payload["stickers"]),
        "paperStyle": if PAPER_STYLES.contains(&paper.as_str()) { paper } else { "pergaminho".to_string() },
        "stampId": text_or_default(payload, "stampId", "selo_lupa"),
        "stampIcon": text_or_default(payload, "stampIcon", "🔍"),
        "stampTitle": text_or_default(payload, "stampTitle", "Lupa Curiosa"),
        "status": "aguardando",
        "createdAt": iso_timestamp_now(),
        "replyText": "",
        "repliedAt": null
    })
}

pub fn create_emma_letter(store: &mut RecordStore, payload: &Value) -> Result<Value, String> {
    let body_text = read_trimmed_text(payload, "bodyText").ok_or("Escreva a mensagem da sua carta antes de enviar.")?;
    let letter = build_letter_body(payload, body_text, &read_student_profile(store)?);
    let letter_id = letter["id"].as_str().unwrap_or_default().to_string();
    store.put_record("letters", &letter_id, letter.clone())?;
    respond_with_school_state(store, json!({ "letter": letter }))
}

pub fn reply_emma_letter(store: &mut RecordStore, letter_id: &str, payload: &Value) -> Result<Value, String> {
    let mut letter = store.get_record("letters", letter_id)?.ok_or("Carta não encontrada.")?;
    let reply = read_trimmed_text(payload, "replyText").ok_or("Escreva a resposta da Professora Emma.")?;
    letter["replyText"] = json!(reply);
    letter["status"] = json!("respondida");
    letter["repliedAt"] = json!(iso_timestamp_now());
    store.put_record("letters", letter_id, letter.clone())?;
    respond_with_school_state(store, json!({ "letter": letter }))
}
