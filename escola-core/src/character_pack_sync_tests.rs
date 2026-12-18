use super::*;
use crate::character_pack::CharacterPack;
use std::fs;

fn sample_pack(id: &str, file_name: &str, name: &str) -> CharacterPack {
    CharacterPack {
        id: id.into(),
        name: name.into(),
        role: "Cozinheiro".into(),
        emoji: "🍅".into(),
        color: "#ea580c".into(),
        bg_accent: "#ffedd5".into(),
        default_expression: "animado".into(),
        voice: None,
        expressions: BTreeMap::from([("animado".into(), file_name.into())]),
        aliases: BTreeMap::new(),
        letter: BTreeMap::new(),
    }
}

fn scratch_dir(label: &str) -> std::path::PathBuf {
    let dir = std::env::temp_dir().join(format!("escola-pack-sync-{label}-{}", std::process::id()));
    let _ = fs::remove_dir_all(&dir);
    fs::create_dir_all(&dir).unwrap();
    dir
}

#[test]
fn records_imported_pack_and_reconciles_legacy_folders() {
    let dir = scratch_dir("reconcile");
    let mut store = RecordStore::open_in_memory_record_store().unwrap();
    let source = PackSource { pack: sample_pack("chef_diego", "animado.png", "Diego"), images: BTreeMap::from([("animado.png".into(), b"png-bytes".to_vec())]) };
    store_character_pack(&dir, &source).unwrap();

    reconcile_character_packs_on_startup(&mut store, &dir).unwrap();
    assert_eq!(store.list_records(CHARACTER_PACKS_COLLECTION).unwrap().len(), 1);
    assert!(list_missing_pack_assets(&store, &dir, 100).unwrap().is_empty());
}

#[test]
fn rejects_corrupted_hash_and_materializes_valid_pack() {
    let src_dir = scratch_dir("mat-src");
    let dst_dir = scratch_dir("mat-dst");
    let mut src_store = RecordStore::open_in_memory_record_store().unwrap();
    let mut dst_store = RecordStore::open_in_memory_record_store().unwrap();

    let source = PackSource { pack: sample_pack("biologa_irene", "sorrindo.png", "Irene"), images: BTreeMap::from([("sorrindo.png".into(), b"real-image".to_vec())]) };
    store_character_pack(&src_dir, &source).unwrap();
    record_imported_pack(&mut src_store, &source).unwrap();

    for rec in src_store.records_changed_since(None).unwrap() {
        dst_store.apply_remote_record(&rec).unwrap();
    }
    let missing = list_missing_pack_assets(&dst_store, &dst_dir, 100).unwrap();
    assert_eq!(missing.len(), 1);

    let bad = BTreeMap::from([(("biologa_irene".into(), "sorrindo.png".into()), b"tampered".to_vec())]);
    assert_eq!(materialize_received_pack_assets(&dst_store, &dst_dir, &bad).unwrap(), 0);
    assert!(!dst_dir.join("biologa_irene").exists());

    let good = BTreeMap::from([(("biologa_irene".into(), "sorrindo.png".into()), b"real-image".to_vec())]);
    assert_eq!(materialize_received_pack_assets(&dst_store, &dst_dir, &good).unwrap(), 1);
    assert_eq!(fs::read(dst_dir.join("biologa_irene").join("sorrindo.png")).unwrap(), b"real-image");
}

#[test]
fn applies_metadata_only_update_and_deletion() {
    let dir = scratch_dir("meta-del");
    let mut store = RecordStore::open_in_memory_record_store().unwrap();
    let v1 = PackSource { pack: sample_pack("chef_diego", "animado.png", "Diego"), images: BTreeMap::from([("animado.png".into(), b"img".to_vec())]) };
    store_character_pack(&dir, &v1).unwrap();
    record_imported_pack(&mut store, &v1).unwrap();

    let v2 = PackSource { pack: sample_pack("chef_diego", "animado.png", "Chef Diego"), images: v1.images.clone() };
    record_imported_pack(&mut store, &v2).unwrap();
    assert_eq!(apply_character_pack_records(&store, &dir).unwrap(), 1);
    let reloaded = read_pack_from_directory(&dir.join("chef_diego")).unwrap();
    assert_eq!(reloaded.pack.name, "Chef Diego");

    record_deleted_pack(&mut store, "chef_diego").unwrap();
    assert_eq!(apply_character_pack_records(&store, &dir).unwrap(), 1);
    assert!(!dir.join("chef_diego").exists());
}
