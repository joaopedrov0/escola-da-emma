use super::*;
use std::io::Write;
use std::path::PathBuf;

fn sample_pack() -> CharacterPack {
    CharacterPack {
        id: "chef_teste".into(),
        name: "Chef Teste".into(),
        role: "Cozinheiro".into(),
        emoji: "👨‍🍳".into(),
        color: "#ea580c".into(),
        bg_accent: "#ffedd5".into(),
        default_expression: "animado".into(),
        voice: Some(VoiceProfile {
            pitch: 310.0,
            jitter: 20.0,
            wave_type: "sine".into(),
            filter_freq: 2200.0,
            duration: 0.05,
            gain: 0.3,
        }),
        expressions: BTreeMap::from([
            ("animado".to_string(), "animado.png".to_string()),
            ("confuso".to_string(), "confuso.jpg".to_string()),
        ]),
        aliases: BTreeMap::from([("neutra".to_string(), "animado".to_string())]),
        letter: BTreeMap::new(),
    }
}

fn make_scratch_dir(label: &str) -> PathBuf {
    let dir = std::env::temp_dir().join(format!("escola-pack-{label}-{}", std::process::id()));
    let _ = fs::remove_dir_all(&dir);
    fs::create_dir_all(&dir).unwrap();
    dir
}

fn write_sample_pack_folder(dir: &Path) {
    fs::write(dir.join("pack.json"), serde_json::to_vec(&sample_pack()).unwrap()).unwrap();
    fs::write(dir.join("animado.png"), b"png-bytes").unwrap();
    fs::write(dir.join("confuso.jpg"), b"jpg-bytes").unwrap();
}

#[test]
fn accepts_valid_pack() {
    assert!(validate_character_pack(&sample_pack()).is_ok());
}

#[test]
fn rejects_path_traversal_and_foreign_extensions() {
    for bad in ["../x.png", "a/b.png", "a\\b.png", "x.svg", "x.exe", ".oculto.png"] {
        let mut pack = sample_pack();
        pack.expressions.insert("animado".into(), bad.into());
        assert!(validate_character_pack(&pack).is_err(), "deveria rejeitar {bad}");
    }
}

#[test]
fn rejects_unsafe_identifiers_and_markup() {
    for bad_id in ["Diego", "../x", "a", "chef teste"] {
        let mut pack = sample_pack();
        pack.id = bad_id.into();
        assert!(validate_character_pack(&pack).is_err(), "id {bad_id}");
    }
    let mut pack = sample_pack();
    pack.name = "<img src=x onerror=alert(1)>".into();
    assert!(validate_character_pack(&pack).is_err());
    pack.name = "Ok".into();
    pack.color = "red; background:url(x)".into();
    assert!(validate_character_pack(&pack).is_err());
}

#[test]
fn rejects_voice_above_child_comfort_limit() {
    let mut pack = sample_pack();
    pack.voice.as_mut().unwrap().gain = 0.9;
    assert!(validate_character_pack(&pack).is_err());
}

#[test]
fn rejects_dangling_default_expression_and_alias() {
    let mut pack = sample_pack();
    pack.default_expression = "inexistente".into();
    assert!(validate_character_pack(&pack).is_err());
    let mut pack = sample_pack();
    pack.aliases.insert("feliz".into(), "inexistente".into());
    assert!(validate_character_pack(&pack).is_err());
}

#[test]
fn imports_from_folder_lists_serves_and_removes() {
    let source_dir = make_scratch_dir("src-dir");
    let root = make_scratch_dir("root-dir");
    write_sample_pack_folder(&source_dir);

    let source = read_pack_from_directory(&source_dir).unwrap();
    store_character_pack(&root, &source).unwrap();

    let listed = list_stored_packs(&root);
    assert_eq!(listed.len(), 1);
    assert!(listed[0].asset_base.ends_with("/chef_teste/"));
    let (bytes, mime) = read_character_asset(&root, "/chef_teste/animado.png").unwrap();
    assert_eq!((bytes.as_slice(), mime), (b"png-bytes".as_slice(), "image/png"));

    remove_stored_pack(&root, "chef_teste").unwrap();
    assert!(list_stored_packs(&root).is_empty());
}

#[test]
fn asset_server_refuses_traversal_and_unknown_files() {
    let root = make_scratch_dir("root-asset");
    fs::write(root.join("segredo.png"), b"x").unwrap();
    for bad in ["/../segredo.png", "/chef_teste/../segredo.png", "/chef_teste", "/CHEF/x.png", "/chef_teste/pack.json"] {
        assert!(read_character_asset(&root, bad).is_none(), "deveria negar {bad}");
    }
}

#[test]
fn reimporting_replaces_previous_version() {
    let source_dir = make_scratch_dir("src-reimport");
    let root = make_scratch_dir("root-reimport");
    write_sample_pack_folder(&source_dir);
    store_character_pack(&root, &read_pack_from_directory(&source_dir).unwrap()).unwrap();
    fs::write(source_dir.join("animado.png"), b"nova-versao").unwrap();
    store_character_pack(&root, &read_pack_from_directory(&source_dir).unwrap()).unwrap();
    let (bytes, _) = read_character_asset(&root, "/chef_teste/animado.png").unwrap();
    assert_eq!(bytes, b"nova-versao");
    assert_eq!(list_stored_packs(&root).len(), 1);
}

#[test]
fn folder_missing_an_image_is_rejected() {
    let source_dir = make_scratch_dir("src-missing");
    write_sample_pack_folder(&source_dir);
    fs::remove_file(source_dir.join("confuso.jpg")).unwrap();
    assert!(read_pack_from_directory(&source_dir).unwrap_err().contains("imagem ausente"));
}

fn write_sample_pack_zip(zip_path: &Path, include_image: bool) {
    let mut writer = zip::ZipWriter::new(File::create(zip_path).unwrap());
    let options = zip::write::SimpleFileOptions::default();
    writer.start_file("pack.json", options).unwrap();
    writer.write_all(&serde_json::to_vec(&sample_pack()).unwrap()).unwrap();
    writer.start_file("animado.png", options).unwrap();
    writer.write_all(b"png-bytes").unwrap();
    if include_image {
        writer.start_file("confuso.jpg", options).unwrap();
        writer.write_all(b"jpg-bytes").unwrap();
    }
    writer.finish().unwrap();
}

#[test]
fn imports_from_zip_without_extracting_by_entry_path() {
    let scratch = make_scratch_dir("zip-ok");
    let root = make_scratch_dir("root-zip");
    let zip_path = scratch.join("pacote.zip");
    write_sample_pack_zip(&zip_path, true);
    let source = read_pack_from_zip(&zip_path).unwrap();
    store_character_pack(&root, &source).unwrap();
    assert!(read_character_asset(&root, "/chef_teste/confuso.jpg").is_some());
}

#[test]
fn zip_missing_an_image_is_rejected() {
    let scratch = make_scratch_dir("zip-missing");
    let zip_path = scratch.join("pacote.zip");
    write_sample_pack_zip(&zip_path, false);
    assert!(read_pack_from_zip(&zip_path).unwrap_err().contains("imagem ausente"));
}

#[test]
fn oversized_image_is_rejected() {
    let source_dir = make_scratch_dir("src-big");
    write_sample_pack_folder(&source_dir);
    fs::write(source_dir.join("animado.png"), vec![0u8; (MAX_FILE_BYTES + 1) as usize]).unwrap();
    assert!(read_pack_from_directory(&source_dir).unwrap_err().contains("5 MB"));
}

fn sample_letter_profile() -> BTreeMap<String, String> {
    [("signature", "Chef Teste"), ("closing", "Bom apetite,"), ("replyGreeting", "Querida {nome},"), ("sealEmblem", "tomate"), ("sealColor", "#b03a2a"), ("inkId", "vermelho"), ("fontId", "schoolbell")]
        .into_iter()
        .map(|(key, value)| (key.to_string(), value.to_string()))
        .collect()
}

#[test]
fn accepts_letter_profile_and_keeps_it_after_storing() {
    let mut pack = sample_pack();
    pack.letter = sample_letter_profile();
    assert!(validate_character_pack(&pack).is_ok());
    let source_dir = make_scratch_dir("src-letter");
    let root = make_scratch_dir("root-letter");
    fs::write(source_dir.join("pack.json"), serde_json::to_vec(&pack).unwrap()).unwrap();
    fs::write(source_dir.join("animado.png"), b"png").unwrap();
    fs::write(source_dir.join("confuso.jpg"), b"jpg").unwrap();
    store_character_pack(&root, &read_pack_from_directory(&source_dir).unwrap()).unwrap();
    assert_eq!(list_stored_packs(&root)[0].pack.letter, sample_letter_profile());
}

#[test]
fn rejects_unknown_keys_bad_colors_markup_and_bad_ids_in_letter_profile() {
    for (key, value) in [("segredo", "x"), ("sealColor", "red; background:url(x)"), ("signature", "<b>Oi</b>"), ("sealEmblem", "../x"), ("fontId", "Comic Sans")] {
        let mut pack = sample_pack();
        pack.letter.insert(key.to_string(), value.to_string());
        assert!(validate_character_pack(&pack).is_err(), "deveria rejeitar {key}={value}");
    }
}
