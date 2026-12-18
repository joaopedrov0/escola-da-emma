use super::*;
use crate::record_store::RecordStore;
use crate::sync_identity::load_or_create_device_identity;
use crate::sync_protocol::{run_sync_session, SyncContext, SyncRole};
use serde_json::json;
use std::sync::Mutex;
use tokio::net::TcpListener;

struct TestDevice {
    ctx: SyncContext,
    identity: DeviceIdentity,
    device_id: String,
}

fn make_test_device(label: &str) -> TestDevice {
    let store = RecordStore::open_in_memory_record_store().unwrap();
    let identity = load_or_create_device_identity(&store).unwrap();
    let device_id = store.device_id().to_string();
    let base = std::env::temp_dir().join(format!("escola-tls-{label}-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&base);
    let uploads_dir = base.join("uploads");
    let characters_dir = base.join("characters");
    TestDevice { ctx: SyncContext { store: Arc::new(Mutex::new(store)), uploads_dir, characters_dir }, identity, device_id }
}

fn pinned_to(fingerprint: &str) -> PeerTrust {
    PeerTrust::Pinned(BTreeSet::from([fingerprint.to_string()]))
}

async fn spawn_accept_once(config: Arc<ServerConfig>) -> (String, tokio::task::JoinHandle<Result<(server::TlsStream<TcpStream>, String), String>>) {
    let listener = TcpListener::bind("127.0.0.1:0").await.unwrap();
    let address = listener.local_addr().unwrap().to_string();
    let task = tokio::spawn(async move {
        let (tcp, _) = listener.accept().await.unwrap();
        accept_sync_peer(tcp, config).await
    });
    (address, task)
}

#[tokio::test]
async fn paired_devices_sync_records_over_mutual_tls() {
    let (pc, notebook) = (make_test_device("ok-pc"), make_test_device("ok-nb"));
    pc.ctx.store.lock().unwrap().put_record("letters", "c1", json!({ "subject": "pelo TLS" })).unwrap();
    let server_config = build_sync_server_config(&notebook.identity, pinned_to(&pc.identity.fingerprint)).unwrap();
    let (address, accept_task) = spawn_accept_once(server_config).await;

    let (nb_ctx, pc_device_id) = (notebook.ctx.clone(), pc.device_id.clone());
    let responder = tokio::spawn(async move {
        let (mut tls, seen) = accept_task.await.unwrap().unwrap();
        run_sync_session(&mut tls, &nb_ctx, &pc_device_id, SyncRole::Responder).await.map(|report| (report, seen))
    });
    let client_config = build_sync_client_config(&pc.identity, pinned_to(&notebook.identity.fingerprint)).unwrap();
    let (mut tls, server_fingerprint) = connect_sync_peer(&address, client_config).await.unwrap();
    let report = run_sync_session(&mut tls, &pc.ctx, &notebook.device_id, SyncRole::Initiator).await.unwrap();

    let (_, client_fingerprint_seen_by_server) = responder.await.unwrap().unwrap();
    assert_eq!(server_fingerprint, notebook.identity.fingerprint);
    assert_eq!(client_fingerprint_seen_by_server, pc.identity.fingerprint);
    assert_eq!(report.sent_records, 1);
    assert!(notebook.ctx.store.lock().unwrap().get_record("letters", "c1").unwrap().is_some());
}

#[tokio::test]
async fn server_rejects_a_client_that_was_never_paired() {
    let (notebook, stranger, someone_else) = (make_test_device("rej-nb"), make_test_device("rej-x"), make_test_device("rej-y"));
    let server_config = build_sync_server_config(&notebook.identity, pinned_to(&someone_else.identity.fingerprint)).unwrap();
    let (address, accept_task) = spawn_accept_once(server_config).await;
    let client_config = build_sync_client_config(&stranger.identity, pinned_to(&notebook.identity.fingerprint)).unwrap();
    let _ = connect_sync_peer(&address, client_config).await;
    assert!(accept_task.await.unwrap().is_err());
}

#[tokio::test]
async fn client_refuses_an_impostor_server() {
    let (pc, impostor, real_notebook) = (make_test_device("imp-pc"), make_test_device("imp-x"), make_test_device("imp-nb"));
    let server_config = build_sync_server_config(&impostor.identity, PeerTrust::AnyForPairing).unwrap();
    let (address, _accept_task) = spawn_accept_once(server_config).await;
    let client_config = build_sync_client_config(&pc.identity, pinned_to(&real_notebook.identity.fingerprint)).unwrap();
    let err = connect_sync_peer(&address, client_config).await.unwrap_err();
    assert!(err.contains("recusada"), "{err}");
}

#[tokio::test]
async fn pairing_mode_accepts_and_reports_both_fingerprints() {
    let (pc, notebook) = (make_test_device("pair-pc"), make_test_device("pair-nb"));
    let server_config = build_sync_server_config(&notebook.identity, PeerTrust::AnyForPairing).unwrap();
    let (address, accept_task) = spawn_accept_once(server_config).await;
    let client_config = build_sync_client_config(&pc.identity, PeerTrust::AnyForPairing).unwrap();
    let (_tls, server_fingerprint) = connect_sync_peer(&address, client_config).await.unwrap();
    let (_server_tls, client_fingerprint) = accept_task.await.unwrap().unwrap();
    assert_eq!((server_fingerprint, client_fingerprint), (notebook.identity.fingerprint, pc.identity.fingerprint));
}
