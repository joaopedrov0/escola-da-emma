use super::*;
use crate::account_letter_actions::{create_emma_letter, create_school_account, login_school_account, reply_emma_letter, update_school_account};
use crate::school_state::seed_store_if_empty;

fn empty_store_with_badges() -> RecordStore {
    let mut store = RecordStore::open_in_memory_record_store().unwrap();
    for id in ["primeira_descoberta", "botanica_cozinha", "cientista_voz", "enciclopedista"] {
        store.put_record("badges", id, json!({ "id": id, "unlocked": false })).unwrap();
    }
    store
}

fn scratch_uploads(label: &str) -> std::path::PathBuf {
    std::env::temp_dir().join(format!("escola-actions-{label}-{}", std::process::id()))
}

#[test]
fn seed_runs_once_and_state_matches_legacy_shape() {
    let mut store = RecordStore::open_in_memory_record_store().unwrap();
    assert!(seed_store_if_empty(&mut store).unwrap());
    assert!(!seed_store_if_empty(&mut store).unwrap());
    let state = build_full_school_state(&store).unwrap();
    for key in ["student", "missions", "reports", "questions", "badges", "accounts", "letters"] {
        assert!(!state[key].is_null(), "faltou {key}");
    }
    let account = &state["accounts"][0];
    assert!(account.get("pin").is_none() && account.get("hasPin").is_none());
    assert!(state["reports"].as_array().unwrap().iter().all(|r| r["stamps"].is_array()));
}

#[test]
fn report_requires_discovery_text() {
    let mut store = empty_store_with_badges();
    let err = create_mission_report(&mut store, &scratch_uploads("vazio"), &json!({ "discoveryText": "   " })).unwrap_err();
    assert!(err.contains("descoberta"));
}

#[test]
fn report_keeps_how_tested_and_validates_hypothesis_result() {
    let mut store = empty_store_with_badges();
    let payload = json!({ "discoveryText": "Afunda!", "howTested": " Coloquei na água. ", "hypothesisResult": "em_parte" });
    let report = create_mission_report(&mut store, &scratch_uploads("metodo"), &payload).unwrap()["report"].clone();
    assert_eq!((report["howTested"].clone(), report["hypothesisResult"].clone()), (json!("Coloquei na água."), json!("em_parte")));
    let invalid = json!({ "discoveryText": "Boia!", "hypothesisResult": "talvez" });
    let report = create_mission_report(&mut store, &scratch_uploads("metodo2"), &invalid).unwrap()["report"].clone();
    assert_eq!((report["howTested"].clone(), report["hypothesisResult"].clone()), (json!(""), Value::Null));
}

#[test]
fn report_unlocks_badges_sets_title_and_feedback() {
    let mut store = empty_store_with_badges();
    let payload = json!({ "discoveryText": "O tomate é fruto!", "category": "cozinha", "audioDataUrl": "data:audio/webm;base64,aGVsbG8=" });
    let response = create_mission_report(&mut store, &scratch_uploads("relatorio"), &payload).unwrap();
    let unlocked: Vec<_> = response["newlyUnlockedBadges"].as_array().unwrap().iter().map(|b| b["id"].clone()).collect();
    assert_eq!(unlocked, vec![json!("primeira_descoberta"), json!("botanica_cozinha"), json!("cientista_voz")]);
    assert!(response["report"]["audioUrl"].as_str().unwrap().starts_with("/uploads/audio_"));
    assert_eq!(response["report"]["emmaFeedback"], json!(""), "o parecer é dos pais, nunca automático");
    assert_eq!(response["state"]["student"]["title"], json!("Investigadora Júnior da Professora Emma"));
    let again = create_mission_report(&mut store, &scratch_uploads("relatorio2"), &payload).unwrap();
    assert!(again["newlyUnlockedBadges"].as_array().unwrap().is_empty());
}

#[test]
fn stamp_is_embedded_back_into_its_report() {
    let mut store = empty_store_with_badges();
    let created = create_mission_report(&mut store, &scratch_uploads("carimbo"), &json!({ "discoveryText": "x" })).unwrap();
    let report_id = created["report"]["id"].as_str().unwrap().to_string();
    let response = add_report_stamp(&mut store, &report_id, &json!({ "stampLabel": "Genial!" })).unwrap();
    assert_eq!(response["report"]["stamps"][0]["stampLabel"], json!("Genial!"));
    assert_eq!(response["report"]["stamps"][0]["author"], json!("Família"));
    assert!(add_report_stamp(&mut store, "nao-existe", &json!({})).is_err());
}

#[test]
fn mission_from_question_marks_question_and_uses_generic_partner() {
    let mut store = empty_store_with_badges();
    let question = create_student_question(&mut store, &json!({ "questionText": "Por que o céu é azul?" })).unwrap();
    let question_id = question["question"]["id"].as_str().unwrap().to_string();
    let response = create_school_mission(&mut store, &json!({ "titulo": "Céu azul", "fromQuestionId": question_id })).unwrap();
    assert_eq!(response["mission"]["personagens"]["direita"], json!(DEFAULT_PARTNER_CHARACTER_ID));
    assert_eq!(response["mission"]["roteiro"].as_array().unwrap().len(), 3);
    assert_eq!(response["state"]["questions"][0]["status"], json!("transformada_em_missao"));
    assert!(create_school_mission(&mut store, &json!({ "titulo": " " })).is_err());
}

#[test]
fn login_needs_no_pin_and_never_returns_an_old_one() {
    let mut store = empty_store_with_badges();
    let created = create_school_account(&mut store, &json!({ "name": "Ana", "role": "pesquisadora", "pin": "4321" })).unwrap();
    let account_id = created["account"]["id"].as_str().unwrap().to_string();
    assert_eq!(created["state"]["student"]["name"], json!("Ana"));
    assert!(store.get_record("accounts", &account_id).unwrap().unwrap().get("pin").is_none());
    store.put_record("accounts", "acc-antiga", json!({ "id": "acc-antiga", "name": "Família", "role": "pais", "pin": "1234" })).unwrap();
    let old = login_school_account(&mut store, &json!({ "accountId": "acc-antiga" })).unwrap();
    assert!(old["account"].get("pin").is_none());
    assert!(old["state"]["accounts"].as_array().unwrap().iter().all(|account| account.get("pin").is_none()));
    update_school_account(&mut store, "acc-antiga", &json!({ "name": "Mamãe", "pin": "9999" })).unwrap();
    assert_eq!(store.get_record("accounts", "acc-antiga").unwrap().unwrap()["pin"], json!("1234"));
    assert!(login_school_account(&mut store, &json!({ "accountId": "acc-sumida" })).is_err());
    assert!(create_school_account(&mut store, &json!({ "name": "X", "role": "hacker" })).is_err());
}

#[test]
fn letter_flow_validates_paper_and_seal() {
    let mut store = empty_store_with_badges();
    assert!(create_emma_letter(&mut store, &json!({ "bodyText": "" })).is_err());
    let sent = create_emma_letter(&mut store, &json!({ "bodyText": "Oi Emma!", "paperStyle": "<script>" })).unwrap();
    assert_eq!(sent["letter"]["paperStyle"], json!("pergaminho"));
    assert_eq!(sent["letter"]["status"], json!("aguardando"));
    let letter_id = sent["letter"]["id"].as_str().unwrap().to_string();
    let replied = reply_emma_letter(&mut store, &letter_id, &json!({ "replyText": "Olá!" })).unwrap();
    assert!(replied["letter"].get("emmaSeal").is_none(), "o selo agora é dado do personagem, não da carta");
    assert_eq!(replied["state"]["letters"][0]["status"], json!("respondida"));
}

#[test]
fn a_letter_she_wrote_whole_keeps_its_lines_and_the_reply_keeps_its_frame() {
    let mut store = empty_store_with_badges();
    let text = "Querido Diego,\n\nQual é a pizza mais pedida?\n\nUm beijo,\nEmma";
    let sent = create_emma_letter(&mut store, &json!({ "bodyText": text, "freeForm": true, "toCharacterId": "diego" })).unwrap();
    assert_eq!((sent["letter"]["bodyText"].as_str(), sent["letter"]["freeForm"].as_bool()), (Some(text), Some(true)));
    let old_style = create_emma_letter(&mut store, &json!({ "bodyText": "Oi" })).unwrap();
    assert!(old_style["letter"].get("freeForm").is_none());
    let letter_id = sent["letter"]["id"].as_str().unwrap().to_string();
    let replied = reply_emma_letter(&mut store, &letter_id, &json!({ "replyText": "A de calabresa!", "greetingText": "Oi, Emma!", "closingText": "Abraço,\nDiego" })).unwrap();
    assert_eq!((replied["letter"]["greetingText"].as_str(), replied["letter"]["closingText"].as_str()), (Some("Oi, Emma!"), Some("Abraço,\nDiego")));
}

#[test]
fn fresh_install_seed_never_overwrites_real_data_from_the_other_machine() {
    let mut pc = RecordStore::open_in_memory_record_store().unwrap();
    seed_store_if_empty(&mut pc).unwrap();
    pc.put_record("missions", "misterio-do-tomate", json!({ "titulo": "Versão real da família" })).unwrap();
    std::thread::sleep(std::time::Duration::from_millis(5));
    let mut notebook = RecordStore::open_in_memory_record_store().unwrap();
    seed_store_if_empty(&mut notebook).unwrap();
    for record in notebook.records_changed_since(None).unwrap() {
        pc.apply_remote_record(&record).unwrap();
    }
    for record in pc.records_changed_since(None).unwrap() {
        notebook.apply_remote_record(&record).unwrap();
    }
    for store in [&pc, &notebook] {
        let mission = store.get_record("missions", "misterio-do-tomate").unwrap().unwrap();
        assert_eq!(mission["titulo"], json!("Versão real da família"));
    }
}

#[test]
fn letter_addressee_ink_and_font_are_whitelisted() {
    let mut store = empty_store_with_badges();
    let defaults = create_emma_letter(&mut store, &json!({ "bodyText": "Oi!", "toCharacterId": "../x", "inkId": "neon", "fontId": "comic sans" })).unwrap();
    assert_eq!(defaults["letter"]["toCharacterId"], json!("professora_emma"));
    assert!(defaults["letter"]["inkId"].is_null() && defaults["letter"]["fontId"].is_null());
    let custom = create_emma_letter(&mut store, &json!({ "bodyText": "Oi!", "toCharacterId": "chef_leo", "inkId": "verde", "fontId": "kalam" })).unwrap();
    assert_eq!(custom["letter"]["toCharacterId"], json!("chef_leo"));
    assert_eq!((custom["letter"]["inkId"].as_str(), custom["letter"]["fontId"].as_str()), (Some("verde"), Some("kalam")));
}

#[test]
fn letter_stickers_are_whitelisted_clamped_and_capped() {
    let mut store = empty_store_with_badges();
    let crowd: Vec<_> = (0..9).map(|i| json!({ "id": "estrela", "x": 10 + i, "y": 20, "rot": 5 })).collect();
    let mut stickers = vec![json!({ "id": "hacker", "x": 5, "y": 5 }), json!({ "id": "coruja", "x": 140.0, "y": -3.0, "rot": 99 }), json!({ "id": "lupa" })];
    stickers.extend(crowd);
    let letter = create_emma_letter(&mut store, &json!({ "bodyText": "Oi!", "stickers": stickers })).unwrap();
    let kept = letter["letter"]["stickers"].as_array().unwrap();
    assert_eq!(kept.len(), 6);
    assert_eq!(kept[0], json!({ "id": "coruja", "x": 100.0, "y": 0.0, "rot": 35.0 }));
    assert!(kept.iter().all(|sticker| sticker["id"] != "hacker" && sticker["id"] != "lupa"));
    let plain = create_emma_letter(&mut store, &json!({ "bodyText": "Oi!" })).unwrap();
    assert_eq!(plain["letter"]["stickers"], json!([]));
}

#[test]
fn report_gets_a_letter_only_when_the_parents_write_feedback() {
    let mut store = empty_store_with_badges();
    let response = create_mission_report(&mut store, &scratch_uploads("carta"), &json!({ "discoveryText": "Boia!", "missionTitle": "Gelo" })).unwrap();
    assert!(response.get("emmaLetter").is_none());
    assert_eq!(response["state"]["letters"].as_array().unwrap().len(), 0, "entregar não cria carta");
    let report_id = response["report"]["id"].as_str().unwrap();
    set_report_emma_feedback(&mut store, report_id, &json!({ "emmaFeedback": "   " })).unwrap();
    assert_eq!(build_full_school_state(&store).unwrap()["letters"].as_array().unwrap().len(), 0, "parecer vazio não vira carta");
    set_report_emma_feedback(&mut store, report_id, &json!({ "emmaFeedback": " Que ótimo teste! " })).unwrap();
    let state = build_full_school_state(&store).unwrap();
    let letters: Vec<&Value> = state["letters"].as_array().unwrap().iter().filter(|l| l["reportId"] == json!(report_id)).collect();
    assert_eq!(letters.len(), 1);
    assert_eq!((letters[0]["direction"].clone(), letters[0]["subject"].clone()), (json!("recebida"), json!("Sobre o seu relatório: Gelo")));
    assert_eq!(letters[0]["replyText"], json!("Que ótimo teste!"));
    set_report_emma_feedback(&mut store, report_id, &json!({ "emmaFeedback": "Que ótimo teste!" })).unwrap();
    assert_eq!(build_full_school_state(&store).unwrap()["letters"].as_array().unwrap().len(), 1, "editar reescreve a mesma carta");
    assert!(letters[0].get("greetingText").is_none(), "sem saudação no pedido, a carta usa a do perfil");
    set_report_emma_feedback(&mut store, report_id, &json!({ "emmaFeedback": "Muito bem", "greetingText": "Olá, cientista!", "closingText": "Beijos,\nEmma" })).unwrap();
    let letters = build_full_school_state(&store).unwrap()["letters"].clone();
    let linked = letters.as_array().unwrap().iter().find(|l| l["reportId"] == json!(report_id)).unwrap().clone();
    assert_eq!((linked["greetingText"].as_str(), linked["closingText"].as_str()), (Some("Olá, cientista!"), Some("Beijos,\nEmma")));
}

#[test]
fn block_report_saves_media_joins_text_and_keeps_result() {
    let mut store = empty_store_with_badges();
    let uploads = scratch_uploads("blocos");
    let payload = json!({ "category": "cozinha", "blocks": [
        { "type": "heading", "text": "Minha hipótese" }, { "type": "text", "text": "É legume." },
        { "type": "image", "dataUrl": "data:image/png;base64,aGVsbG8=" }, { "type": "text", "text": "  " },
        { "type": "result", "value": "em_parte" }, { "type": "audio", "dataUrl": "data:audio/wav;base64,aGVsbG8=" },
        { "type": "text", "text": "Tem sementes!" }, { "type": "script", "text": "ignorado" }
    ]});
    let response = create_mission_report(&mut store, &uploads, &payload).unwrap();
    let report = &response["report"];
    let types: Vec<&str> = report["blocks"].as_array().unwrap().iter().map(|block| block["type"].as_str().unwrap()).collect();
    assert_eq!(types, ["heading", "text", "image", "result", "audio", "text"]);
    assert_eq!(report["discoveryText"], "É legume.\n\nTem sementes!");
    assert_eq!(report["hypothesisResult"], "em_parte");
    assert_eq!(report["imageUrl"], report["blocks"][2]["url"]);
    assert!(uploads.join(report["imageUrl"].as_str().unwrap().trim_start_matches("/uploads/")).exists());
    let badges: Vec<&str> = response["newlyUnlockedBadges"].as_array().unwrap().iter().map(|badge| badge["id"].as_str().unwrap()).collect();
    assert!(badges.contains(&"botanica_cozinha") && badges.contains(&"cientista_voz"));
    assert_eq!(response["state"]["reports"][0]["blocks"].as_array().unwrap().len(), 6);
}

#[test]
fn block_report_needs_something_and_respects_limits() {
    let mut store = empty_store_with_badges();
    let only_title = json!({ "blocks": [{ "type": "heading", "text": "Só título" }, { "type": "text", "text": " " }] });
    assert!(create_mission_report(&mut store, &scratch_uploads("so-titulo"), &only_title).unwrap_err().contains("desenhe ou grave"));
    let only_voice = json!({ "blocks": [{ "type": "heading", "text": "Minha hipótese" }, { "type": "audio", "dataUrl": "data:audio/wav;base64,aGVsbG8=" }] });
    let voice_report = &create_mission_report(&mut store, &scratch_uploads("so-voz"), &only_voice).unwrap()["report"];
    assert!(voice_report["audioUrl"].is_string() && voice_report["discoveryText"] == json!(""));
    let only_drawing = json!({ "blocks": [{ "type": "image", "dataUrl": "data:image/png;base64,aGVsbG8=" }] });
    assert!(create_mission_report(&mut store, &scratch_uploads("so-desenho"), &only_drawing).unwrap()["report"]["imageUrl"].is_string());
    let too_many = json!({ "blocks": vec![json!({ "type": "text", "text": "a" }); 41] });
    assert!(create_mission_report(&mut store, &scratch_uploads("muitos"), &too_many).is_err());
    let too_long = json!({ "blocks": [{ "type": "text", "text": "a".repeat(4001) }] });
    assert!(create_mission_report(&mut store, &scratch_uploads("longo"), &too_long).is_err());
}

#[test]
fn player_look_is_kept_in_the_profile_and_checked() {
    let mut store = empty_store_with_badges();
    update_student_profile(&mut store, &json!({ "name": "Exploradora" })).unwrap();
    let response = update_student_profile(&mut store, &json!({ "playerLook": "cientista" })).unwrap();
    assert_eq!(response["student"]["playerLook"], "cientista");
    assert_eq!(response["student"]["name"], "Exploradora");
    assert!(update_student_profile(&mut store, &json!({ "playerLook": "../x" })).is_err());
}

#[test]
fn parents_edit_and_delete_a_mission_and_reports_stay() {
    let mut store = empty_store_with_badges();
    let created = create_school_mission(&mut store, &json!({ "titulo": "Pão", "dicaInvestigacao": "Olhe o forno" })).unwrap();
    let mission_id = created["mission"]["id"].as_str().unwrap().to_string();
    let report = create_mission_report(&mut store, &scratch_uploads("missao"), &json!({ "discoveryText": "Cresce!", "missionId": mission_id, "missionTitle": "Pão" })).unwrap();
    let edited = update_school_mission(&mut store, &mission_id, &json!({ "titulo": "Pão de queijo", "dicaInvestigacao": "Olhe a massa" })).unwrap();
    assert_eq!((edited["mission"]["titulo"].as_str(), edited["mission"]["createdAt"].clone()), (Some("Pão de queijo"), created["mission"]["createdAt"].clone()));
    assert_eq!(edited["state"]["missions"].as_array().unwrap().len(), 1);
    assert!(update_school_mission(&mut store, &mission_id, &json!({ "titulo": "  " })).is_err());
    let deleted = delete_school_mission(&mut store, &mission_id).unwrap();
    assert!(deleted["state"]["missions"].as_array().unwrap().is_empty());
    let reports = deleted["state"]["reports"].as_array().unwrap();
    assert!(reports.iter().any(|r| r["id"] == report["report"]["id"] && r["missionTitle"] == json!("Pão")), "o relatório fica com o título antigo");
    assert!(delete_school_mission(&mut store, &mission_id).is_err());
}
