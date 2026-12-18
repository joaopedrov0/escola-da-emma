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
