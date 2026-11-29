use super::*;
use crate::character_pack::{store_character_pack, CharacterPack, PackSource};
use crate::character_pack_sync::record_imported_pack;
use crate::sync_identity::{load_or_create_device_identity, rename_local_device};
use serde_json::json;
use std::collections::BTreeMap;
use std::sync::atomic::{AtomicUsize, Ordering};

struct TestNode {
    service: Arc<SyncService>,
    address: String,
    notifications: Arc<AtomicUsize>,
}

async fn start_test_node(label: &str) -> TestNode {
    let store = RecordStore::open_in_memory_record_store().unwrap();
    let identity = load_or_create_device_identity(&store).unwrap();
    rename_local_device(&store, &format!("PC {label}")).unwrap();
    let base = std::env::temp_dir().join(format!("escola-svc-{label}-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&base);
    let uploads_dir = base.join("uploads");
    let characters_dir = base.join("characters");
    std::fs::create_dir_all(&uploads_dir).unwrap();
    std::fs::create_dir_all(&characters_dir).unwrap();
    let notifications = Arc::new(AtomicUsize::new(0));
    let counter = notifications.clone();
    let notifier: SchoolDataChangedNotifier = Arc::new(move || {
        counter.fetch_add(1, Ordering::SeqCst);
    });
    let ctx = SyncContext { store: Arc::new(Mutex::new(store)), uploads_dir, characters_dir };
    let service = Arc::new(SyncService::new(ctx, identity, notifier));
    let listener = bind_sync_listener("127.0.0.1:0").await.unwrap();
    let address = listener.local_addr().unwrap().to_string();
    tokio::spawn(serve_sync_listener(service.clone(), listener));
    TestNode { service, address, notifications }
}

fn device_id_of(node: &TestNode) -> String {
    node.service.lock_sync_service_store().unwrap().device_id().to_string()
}

async fn wait_until_paired(node: &TestNode) {
    for _ in 0..100 {
        if !list_paired_peers(&*node.service.lock_sync_service_store().unwrap()).unwrap().is_empty() {
            return;
        }
        tokio::time::sleep(Duration::from_millis(20)).await;
    }
    panic!("o pareamento não foi gravado do lado que mostrou o código");
}

async fn wait_for_notifications(node: &TestNode, at_least: usize) {
    for _ in 0..100 {
        if node.notifications.load(Ordering::SeqCst) >= at_least {
            return;
        }
        tokio::time::sleep(Duration::from_millis(20)).await;
    }
    panic!("a interface não foi avisada: pareamento e dados novos devem notificar");
}

#[tokio::test]
async fn code_pairing_then_sync_moves_records_between_machines() {
    let (pc, notebook) = (start_test_node("pc").await, start_test_node("nb").await);
    pc.service.open_pairing_window("123456".into());
    let peer = pair_with_remote_device(&notebook.service, &pc.address, "123456").await.unwrap();
    assert_eq!(peer.device_name, "PC pc");
    wait_until_paired(&pc).await;
    assert!(pc.service.pairing_window_status().is_none(), "o código deve valer uma vez só");

    let pack = PackSource {
        pack: CharacterPack {
            id: "biologa_irene".into(),
            name: "Irene".into(),
            role: "Bióloga".into(),
            emoji: "🌿".into(),
            color: "#16a34a".into(),
            bg_accent: "#dcfce7".into(),
            default_expression: "sorrindo".into(),
            voice: None,
            expressions: BTreeMap::from([("sorrindo".into(), "sorrindo.png".into())]),
            aliases: BTreeMap::new(),
            letter: BTreeMap::new(),
        },
        images: BTreeMap::from([("sorrindo.png".into(), b"irene-png-bytes".to_vec())]),
    };
    store_character_pack(&notebook.service.ctx.characters_dir, &pack).unwrap();
    record_imported_pack(&mut notebook.service.lock_sync_service_store().unwrap(), &pack).unwrap();
    notebook.service.lock_sync_service_store().unwrap().put_record("letters", "c1", json!({ "subject": "do notebook" })).unwrap();
    let outcome = sync_with_all_paired_peers(&notebook.service).await.unwrap();
    assert!(outcome.peers[0].ok, "{}", outcome.peers[0].message);
    assert_eq!(outcome.peers[0].report.as_ref().unwrap().sent_records, 2);
    assert_eq!(outcome.peers[0].report.as_ref().unwrap().sent_pack_assets, 1);
    wait_for_notifications(&pc, 2).await;
    assert!(pc.service.lock_sync_service_store().unwrap().get_record("letters", "c1").unwrap().is_some());
    assert_eq!(std::fs::read(pc.service.ctx.characters_dir.join("biologa_irene").join("sorrindo.png")).unwrap(), b"irene-png-bytes");
    assert!(notebook.service.last_sync_outcome().is_some());
}

#[tokio::test]
async fn pairing_code_is_single_use_and_a_wrong_attempt_closes_the_window() {
    let (pc, notebook, intruder) = (start_test_node("once-pc").await, start_test_node("once-nb").await, start_test_node("once-x").await);
    pc.service.open_pairing_window("654321".into());
    assert!(pair_with_remote_device(&intruder.service, &pc.address, "000000").await.is_err());
    assert!(pair_with_remote_device(&notebook.service, &pc.address, "654321").await.is_err());
    assert!(list_paired_peers(&*pc.service.lock_sync_service_store().unwrap()).unwrap().is_empty());
}

#[tokio::test]
async fn a_machine_that_never_paired_cannot_sync_even_forging_the_peer_entry() {
    let (pc, stranger) = (start_test_node("forge-pc").await, start_test_node("forge-x").await);
    let forged = PairedPeer {
        device_id: device_id_of(&pc),
        device_name: "PC".into(),
        fingerprint: pc.service.identity.fingerprint.clone(),
        last_address: Some(pc.address.clone()),
        paired_at: iso_timestamp_now(),
    };
    save_paired_peer(&*stranger.service.lock_sync_service_store().unwrap(), forged).unwrap();
    stranger.service.lock_sync_service_store().unwrap().put_record("letters", "intruso", json!({})).unwrap();
    let outcome = sync_with_all_paired_peers(&stranger.service).await.unwrap();
    assert!(!outcome.peers[0].ok);
    assert!(pc.service.lock_sync_service_store().unwrap().get_record("letters", "intruso").unwrap().is_none());
}

#[tokio::test]
async fn pairing_with_its_own_address_is_refused() {
    let pc = start_test_node("self").await;
    pc.service.open_pairing_window("111222".into());
    let err = pair_with_remote_device(&pc.service, &pc.address, "111222").await.unwrap_err();
    assert!(err.contains("próprio computador"), "{err}");
}

#[test]
fn peer_addresses_get_the_default_port() {
    assert_eq!(normalize_peer_address(" 192.168.0.5 ").unwrap(), format!("192.168.0.5:{SYNC_TCP_PORT}"));
    assert_eq!(normalize_peer_address("192.168.0.5:5000").unwrap(), "192.168.0.5:5000");
    assert!(normalize_peer_address("").is_err());
}
