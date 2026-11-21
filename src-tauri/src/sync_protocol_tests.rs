use super::*;
use serde_json::json;
use std::fs;

const TINY_CHANNEL_BYTES: usize = 512;

fn make_sync_context(label: &str) -> SyncContext {
    let uploads_dir = std::env::temp_dir().join(format!("escola-sync-{label}-{}", std::process::id()));
    let _ = fs::remove_dir_all(&uploads_dir);
    fs::create_dir_all(&uploads_dir).unwrap();
    SyncContext { store: Arc::new(Mutex::new(RecordStore::open_in_memory_record_store().unwrap())), uploads_dir }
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
