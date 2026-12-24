//! Contas (entrar escolhendo a conta, criação, edição de perfil) e Correio da Emma (envio e resposta).
//! Papéis são separação de interface, não segurança. Não há mais PIN: o app dos pais e o jogo são
//! programas separados. Contas antigas podem ainda ter um campo `pin`, que fica guardado (as versões
//! 0.3.2 e anteriores ainda o leem na sincronização) mas não é pedido nem enviado ao frontend.

use crate::legacy_import::STUDENT_PROFILE_RECORD_ID;
use crate::record_store::RecordStore;
use crate::character_letter_actions::apply_letter_frame;
use crate::character_pack::is_safe_identifier;
use crate::school_actions::{read_trimmed_text, respond_with_school_state, text_or_default};
use crate::school_rules::{default_avatar_for_role, iso_timestamp_now, new_record_id, role_label_for, sanitize_letter_stickers, FONT_IDS, INK_IDS, MENTOR_CHARACTER_ID, PAPER_STYLES};
use crate::school_state::{read_student_profile, sanitize_account_for_state};
use serde_json::{json, Value};

fn sync_researcher_into_student(store: &mut RecordStore, account: &Value) -> Result<(), String> {
    if account["role"] != "pesquisadora" {
        return Ok(());
    }
    if let Some(name) = account["name"].as_str().filter(|name| !name.is_empty()) {
        crate::school_admin::write_student_name(store, name)?;
    }
    let mut student = read_student_profile(store)?;
    student["avatar"] = account["avatar"].clone();
    store.put_record("student", STUDENT_PROFILE_RECORD_ID, student).map(|_| ())
}

pub fn login_school_account(store: &mut RecordStore, payload: &Value) -> Result<Value, String> {
    let account_id = read_trimmed_text(payload, "accountId").ok_or("Conta não encontrada.")?;
    let account = store.get_record("accounts", &account_id)?.ok_or("Conta não encontrada.")?;
    respond_with_school_state(store, json!({ "account": sanitize_account_for_state(&account) }))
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

/// A carta dela. Com `freeForm`, ela mesma escreveu a saudação, a despedida e o nome no texto, e a
/// folha mostra o texto como está; sem isso (as cartas de antes), a folha põe a saudação e a assinatura.
pub fn create_emma_letter(store: &mut RecordStore, payload: &Value) -> Result<Value, String> {
    let body_text = read_trimmed_text(payload, "bodyText").ok_or("Escreva a mensagem da sua carta antes de enviar.")?;
    let mut letter = build_letter_body(payload, body_text, &read_student_profile(store)?);
    if payload["freeForm"] == json!(true) {
        letter["freeForm"] = json!(true);
    }
    let letter_id = letter["id"].as_str().unwrap_or_default().to_string();
    store.put_record("letters", &letter_id, letter.clone())?;
    respond_with_school_state(store, json!({ "letter": letter }))
}

pub fn reply_emma_letter(store: &mut RecordStore, letter_id: &str, payload: &Value) -> Result<Value, String> {
    let mut letter = store.get_record("letters", letter_id)?.ok_or("Carta não encontrada.")?;
    let reply = read_trimmed_text(payload, "replyText").ok_or("Escreva a resposta da Professora Emma.")?;
    letter["replyText"] = json!(reply);
    apply_letter_frame(&mut letter, payload);
    letter["status"] = json!("respondida");
    letter["repliedAt"] = json!(iso_timestamp_now());
    store.put_record("letters", letter_id, letter.clone())?;
    respond_with_school_state(store, json!({ "letter": letter }))
}
