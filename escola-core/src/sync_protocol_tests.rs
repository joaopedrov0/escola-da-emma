use super::*;
use crate::character_pack::{store_character_pack, CharacterPack, PackSource};
use crate::character_pack_sync::{record_deleted_pack, record_imported_pack};
use serde_json::json;
use std::fs;

const TINY_CHANNEL_BYTES: usize = 512;

fn make_sync_context(label: &str) -> SyncContext {
    let base = std::env::temp_dir().join(format!("escola-sync-{label}-{}", std::process::id()));
    let _ = fs::remove_dir_all(&base);
    let uploads_dir = base.join("uploads");
    let characters_dir = base.join("characters");
    fs::create_dir_all(&uploads_dir).unwrap();
    fs::create_dir_all(&characters_dir).unwrap();
    SyncContext { store: Arc::new(Mutex::new(RecordStore::open_in_memory_record_store().unwrap())), uploads_dir, characters_dir }
}

fn build_test_pack(id: &str, file_name: &str, name: &str, image_bytes: &[u8]) -> PackSource {
    PackSource {
        pack: CharacterPack {
            id: id.into(),
            name: name.into(),
            role: "Parceira".into(),
            emoji: "🔬".into(),
            color: "#16a34a".into(),
            bg_accent: "#dcfce7".into(),
            default_expression: "neutra".into(),
            voice: None,
            expressions: BTreeMap::from([("neutra".into(), file_name.into())]),
            aliases: BTreeMap::new(),
            letter: BTreeMap::new(),
        },
        images: BTreeMap::from([(file_name.into(), image_bytes.to_vec())]),
    }
}

fn device_id_of(ctx: &SyncContext) -> String {
    ctx.store.lock().unwrap().device_id().to_string()
}

async fn sync_pair(initiator: &SyncContext, responder: &SyncContext) -> (SyncReport, SyncReport) {
    let (mut a, mut b) = tokio::io::duplex(TINY_CHANNEL_BYTES);
    let (initiator_id, responder_id) = (device_id_of(initiator), device_id_of(responder));
    let responder_ctx = responder.clone();
    let responder_task =
        tokio::spawn(async move { run_sync_session(&mut b, &responder_ctx, &initiator_id, SyncRole::Responder).await });
    let initiator_report = run_sync_session(&mut a, initiator, &responder_id, SyncRole::Initiator).await.unwrap();
    (initiator_report, responder_task.await.unwrap().unwrap())
}

#[tokio::test]
async fn two_devices_exchange_records_and_media_over_a_tiny_channel() {
    let (pc, notebook) = (make_sync_context("conv-pc"), make_sync_context("conv-nb"));
    pc.store.lock().unwrap().put_record("letters", "c1", json!({ "subject": "do PC" })).unwrap();
    notebook.store.lock().unwrap().put_record("reports", "r1", json!({ "hypothesis": "do notebook" })).unwrap();
    fs::write(pc.uploads_dir.join("desenho_1_aaaaaa.png"), vec![7u8; 40_000]).unwrap();
    fs::write(notebook.uploads_dir.join("audio_2_bbbbbb.webm"), b"audio").unwrap();

    let (pc_report, nb_report) = sync_pair(&pc, &notebook).await;

    assert_eq!((pc_report.received_records, pc_report.sent_records), (1, 1));
    assert_eq!((nb_report.received_media, nb_report.sent_media), (1, 1));
    assert!(pc.store.lock().unwrap().get_record("reports", "r1").unwrap().is_some());
    assert!(notebook.store.lock().unwrap().get_record("letters", "c1").unwrap().is_some());
    assert_eq!(fs::read(notebook.uploads_dir.join("desenho_1_aaaaaa.png")).unwrap().len(), 40_000);
    assert!(pc.uploads_dir.join("audio_2_bbbbbb.webm").exists());
}

#[tokio::test]
async fn second_sync_only_sends_what_changed_since_the_cursor() {
    let (pc, notebook) = (make_sync_context("cur-pc"), make_sync_context("cur-nb"));
    pc.store.lock().unwrap().put_record("letters", "c1", json!({ "v": 1 })).unwrap();
    sync_pair(&pc, &notebook).await;
    let (idle_pc, idle_nb) = sync_pair(&pc, &notebook).await;
    assert_eq!(idle_pc.sent_records + idle_pc.received_records + idle_nb.sent_media + idle_nb.received_media, 0);

    notebook.store.lock().unwrap().put_record("letters", "c1", json!({ "v": 2 })).unwrap();
    let (after_edit, _) = sync_pair(&notebook, &pc).await;
    assert_eq!(after_edit.sent_records, 1);
    assert_eq!(pc.store.lock().unwrap().get_record("letters", "c1").unwrap(), Some(json!({ "v": 2 })));
}

#[tokio::test]
async fn deletion_travels_to_the_other_device() {
    let (pc, notebook) = (make_sync_context("del-pc"), make_sync_context("del-nb"));
    pc.store.lock().unwrap().put_record("questions", "q1", json!({ "questionText": "?" })).unwrap();
    sync_pair(&pc, &notebook).await;
    pc.store.lock().unwrap().delete_record("questions", "q1").unwrap();
    sync_pair(&notebook, &pc).await;
    assert!(notebook.store.lock().unwrap().get_record("questions", "q1").unwrap().is_none());
}

#[tokio::test]
async fn responder_refuses_unexpected_device_and_old_versions() {
    let responder = make_sync_context("ref");
    for (device, schema) in [("intruso", RECORD_SCHEMA_VERSION), ("esperado", RECORD_SCHEMA_VERSION + 1)] {
        let (mut a, mut b) = tokio::io::duplex(TINY_CHANNEL_BYTES);
        let ctx = responder.clone();
        let task = tokio::spawn(async move { run_sync_session(&mut b, &ctx, "esperado", SyncRole::Responder).await });
        let hello = SyncMessage::Hello {
            device_id: device.into(),
            protocol_version: SYNC_PROTOCOL_VERSION,
            schema_version: schema,
            cursor_for_you: None,
            upload_names: vec![],
        };
        write_sync_message(&mut a, &hello).await.unwrap();
        let answer = read_sync_message(&mut a).await.unwrap();
        assert!(matches!(answer, SyncMessage::Refused { .. }), "{device}/{schema}");
        assert!(task.await.unwrap().is_err());
    }
}

#[tokio::test]
async fn media_with_unsafe_names_is_never_requested_or_stored() {
    let ctx = make_sync_context("unsafe");
    let wanted = missing_upload_names(&ctx, &["../segredo.png".into(), "ok_1_x.png".into(), "x.svg".into()]);
    assert_eq!(wanted, vec!["ok_1_x.png".to_string()]);
    assert!(store_received_upload(&ctx.uploads_dir, "../fora.png", b"x").is_err());
}

#[tokio::test]
async fn character_pack_syncs_updates_image_and_propagates_deletion() {
    let (pc, notebook) = (make_sync_context("pack-pc"), make_sync_context("pack-nb"));
    let v1 = build_test_pack("biologa_irene", "neutra.png", "Irene", b"png-v1");
    store_character_pack(&pc.characters_dir, &v1).unwrap();
    record_imported_pack(&mut pc.store.lock().unwrap(), &v1).unwrap();

    let (pc_rep, nb_rep) = sync_pair(&pc, &notebook).await;
    assert_eq!((pc_rep.sent_pack_assets, nb_rep.received_pack_assets), (1, 1));
    assert_eq!(fs::read(notebook.characters_dir.join("biologa_irene").join("neutra.png")).unwrap(), b"png-v1");

    let v2 = build_test_pack("biologa_irene", "neutra.png", "Irene Atualizada", b"png-v2");
    store_character_pack(&pc.characters_dir, &v2).unwrap();
    record_imported_pack(&mut pc.store.lock().unwrap(), &v2).unwrap();

    let (nb_rep2, pc_rep2) = sync_pair(&notebook, &pc).await;
    assert_eq!((pc_rep2.sent_pack_assets, nb_rep2.received_pack_assets), (1, 1));
    assert_eq!(fs::read(notebook.characters_dir.join("biologa_irene").join("neutra.png")).unwrap(), b"png-v2");

    record_deleted_pack(&mut pc.store.lock().unwrap(), "biologa_irene").unwrap();
    sync_pair(&pc, &notebook).await;
    assert!(!notebook.characters_dir.join("biologa_irene").exists());
}

#[tokio::test]
async fn unsafe_or_hash_mismatched_pack_assets_are_rejected() {
    let (pc, notebook) = (make_sync_context("bad-pack-pc"), make_sync_context("bad-pack-nb"));
    let pack = build_test_pack("chef_diego", "neutra.png", "Diego", b"expected-bytes");
    store_character_pack(&pc.characters_dir, &pack).unwrap();
    record_imported_pack(&mut pc.store.lock().unwrap(), &pack).unwrap();

    // Corrompe imagem na origem para o hash não bater no destino
    fs::write(pc.characters_dir.join("chef_diego").join("neutra.png"), b"tampered-bytes").unwrap();
    let (_, nb_rep) = sync_pair(&pc, &notebook).await;
    assert_eq!(nb_rep.received_pack_assets, 0);
    assert!(!notebook.characters_dir.join("chef_diego").exists());

    assert!(read_pack_asset_for_sync(&pc.characters_dir, &PackAssetRef { pack_id: "../x".into(), file_name: "neutra.png".into() }).is_none());
    assert!(read_pack_asset_for_sync(&pc.characters_dir, &PackAssetRef { pack_id: "chef_diego".into(), file_name: "x.svg".into() }).is_none());
}

#[tokio::test]
async fn picture_sent_in_the_parents_app_reaches_the_game_computer() {
    let (parents_pc, game_pc) = (make_sync_context("picture-pais"), make_sync_context("picture-jogo"));
    let input = serde_json::json!({ "id": "professora_emma", "name": "Professora Emma", "pictureDataUrl": "data:image/jpeg;base64,aGVsbG8=" });
    let source = crate::character_picture::build_pack_from_picture(&input, None, &[]).unwrap();
    store_character_pack(&parents_pc.characters_dir, &source).unwrap();
    record_imported_pack(&mut parents_pc.store.lock().unwrap(), &source).unwrap();

    let (pais_rep, jogo_rep) = sync_pair(&parents_pc, &game_pc).await;
    assert_eq!((pais_rep.sent_pack_assets, jogo_rep.received_pack_assets), (1, 1));
    assert_eq!(fs::read(game_pc.characters_dir.join("professora_emma").join("retrato.jpg")).unwrap(), b"hello");
    let game_packs = crate::character_pack::list_stored_packs(&game_pc.characters_dir);
    assert_eq!(game_packs.iter().map(|view| view.pack.default_expression.as_str()).collect::<Vec<_>>(), ["retrato"]);
}
