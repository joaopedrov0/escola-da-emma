use super::*;
use std::time::{Duration, Instant};

fn scratch_game_data_dir(label: &str) -> std::path::PathBuf {
    let dir = std::env::temp_dir().join(format!("escola-godot-{label}-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    dir
}

fn count_in_state(session: &CoreSession, key: &str) -> usize {
    let state: Value = serde_json::from_str(&session.school_state_json().unwrap()).unwrap();
    state[key].as_array().map(Vec::len).unwrap_or(0)
}

fn wait_for_listener_status(session: &CoreSession) -> String {
    let deadline = Instant::now() + Duration::from_secs(5);
    loop {
        let overview: Value = serde_json::from_str(&session.sync_overview_json().unwrap()).unwrap();
        let status = overview["listener"].as_str().unwrap_or_default().to_string();
        if !status.starts_with("abrindo") || Instant::now() > deadline {
            return status;
        }
        std::thread::sleep(Duration::from_millis(50));
    }
}

#[test]
fn game_session_seeds_writes_and_keeps_data_across_reopen() {
    let dir = scratch_game_data_dir("reopen");
    let session = CoreSession::open_core_session(&dir).unwrap();
    assert!(count_in_state(&session, "missions") > 0, "o seed deve trazer missões");
    let questions_before = count_in_state(&session, "questions");
    session.create_question_from_game("Por que o céu é azul?").unwrap();
    assert_eq!(count_in_state(&session, "questions"), questions_before + 1);
    let status = wait_for_listener_status(&session);
    assert!(!status.starts_with("abrindo"), "a porta deve abrir ou falhar com motivo: {status}");
    assert_eq!(session.open_pairing_window_from_game().len(), 6);
    drop(session);
    let reopened = CoreSession::open_core_session(&dir).unwrap();
    assert_eq!(count_in_state(&reopened, "questions"), questions_before + 1);
    assert!(!reopened.take_school_data_changed());
}

#[test]
fn creates_report_with_method_fields_from_game() {
    let dir = scratch_game_data_dir("relatorio");
    let session = CoreSession::open_core_session(&dir).unwrap();
    let payload = json!({ "discoveryText": "A pedra afunda.", "howTested": "Pus na bacia.", "hypothesisResult": "sim", "category": "invencoes" });
    let response: Value = serde_json::from_str(&session.create_report_from_game(&payload.to_string()).unwrap()).unwrap();
    assert_eq!(response["report"]["hypothesisResult"], json!("sim"));
    assert!(response.get("state").is_none());
    assert_eq!(count_in_state(&session, "reports"), 2);
    assert!(session.create_report_from_game("não é json").unwrap_err().contains("inválido"));
}

#[test]
fn creates_letter_from_game_with_catalog_ids() {
    let dir = scratch_game_data_dir("carta");
    let session = CoreSession::open_core_session(&dir).unwrap();
    let payload = json!({ "bodyText": "Oi, Chef!", "toCharacterId": "chef_leo", "inkId": "azul", "fontId": "nao-existe" });
    let response: Value = serde_json::from_str(&session.create_letter_from_game(&payload.to_string()).unwrap()).unwrap();
    assert_eq!((response["letter"]["toCharacterId"].clone(), response["letter"]["inkId"].clone()), (json!("chef_leo"), json!("azul")));
    assert_eq!(response["letter"]["fontId"], Value::Null);
    let state: Value = serde_json::from_str(&session.school_state_json().unwrap()).unwrap();
    assert!(state["lettersCatalog"]["builtinLetterProfiles"]["chef_leo"].is_object());
}

#[test]
fn lists_character_packs_with_their_image_folder() {
    let dir = scratch_game_data_dir("pacotes");
    let session = CoreSession::open_core_session(&dir).unwrap();
    assert_eq!(session.character_packs_json(), "[]");
    let pack_dir = dir.join("characters").join("vovo_lia");
    std::fs::create_dir_all(&pack_dir).unwrap();
    let pack = json!({ "id": "vovo_lia", "name": "Vovó Lia", "role": "Avó", "color": "#aa3355", "bgAccent": "#ffeeee",
        "defaultExpression": "feliz", "expressions": { "feliz": "feliz.png" } });
    std::fs::write(pack_dir.join("pack.json"), pack.to_string()).unwrap();
    let packs: Value = serde_json::from_str(&session.character_packs_json()).unwrap();
    assert_eq!((packs[0]["id"].clone(), packs[0]["expressions"]["feliz"].clone()), (json!("vovo_lia"), json!("feliz.png")));
    assert_eq!(packs[0]["imageDir"], json!(pack_dir.to_string_lossy()));
}

#[test]
fn old_game_save_gets_the_pizzeria_invitation_and_keeps_levels_across_reopen() {
    let dir = scratch_game_data_dir("pizzaria");
    let session = CoreSession::open_core_session(&dir).unwrap();
    for id in ["r1", "r2", "r3"] {
        session.lock_core_store().unwrap().put_record("reports", id, json!({ "id": id })).unwrap();
    }
    session.complete_pizzeria_level_from_game("capitulo_1_prensa").unwrap();
    drop(session);
    let reopened = CoreSession::open_core_session(&dir).unwrap();
    let state: Value = serde_json::from_str(&reopened.school_state_json().unwrap()).unwrap();
    assert_eq!(state["pizzeria"]["invited"], json!(true));
    assert_eq!(state["pizzeria"]["completedLevels"], json!(["capitulo_1_prensa"]));
}
