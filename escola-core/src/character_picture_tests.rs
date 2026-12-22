use super::*;
use serde_json::json;

const PNG_DATA_URL: &str = "data:image/png;base64,aGVsbG8=";

#[test]
fn new_character_gets_an_id_from_the_name_and_one_picture() {
    let input = json!({ "name": "Dona Lúcia", "role": "Bibliotecária", "color": "#336699", "pictureDataUrl": PNG_DATA_URL });
    let source = build_pack_from_picture(&input, None, &["dona_lucia".to_string()]).unwrap();
    assert_eq!(source.pack.id, "dona_lucia_2");
    assert_eq!(source.pack.default_expression, "retrato");
    assert_eq!(source.pack.expressions.get("retrato").map(String::as_str), Some("retrato.png"));
    assert_eq!(source.images.get("retrato.png").map(Vec::as_slice), Some(&b"hello"[..]));
}

#[test]
fn replacing_a_character_keeps_its_letter_profile_and_voice() {
    let first = build_pack_from_picture(&json!({ "name": "Chef Léo", "pictureDataUrl": PNG_DATA_URL }), None, &[]).unwrap();
    let mut existing = first.pack.clone();
    existing.letter.insert("signature".into(), "Chef Léo".into());
    let input = json!({ "id": "chef_leo", "name": "Chef Léo", "pictureDataUrl": "data:image/jpeg;base64,aGVsbG8=" });
    let replaced = build_pack_from_picture(&input, Some(&existing), &[]).unwrap();
    assert_eq!(replaced.pack.id, "chef_leo");
    assert_eq!(replaced.pack.role, "Personagem da escola");
    assert_eq!(replaced.pack.letter.get("signature").map(String::as_str), Some("Chef Léo"));
    assert!(replaced.images.contains_key("retrato.jpg"));
}

#[test]
fn refuses_svg_missing_name_and_bad_color() {
    let svg = json!({ "name": "Astro", "pictureDataUrl": "data:image/svg+xml;base64,PHN2Zz4=" });
    assert!(build_pack_from_picture(&svg, None, &[]).is_err());
    let nameless = json!({ "name": "", "pictureDataUrl": PNG_DATA_URL });
    assert!(build_pack_from_picture(&nameless, None, &[]).is_err());
    let bad_color = json!({ "name": "Astro", "color": "azul", "pictureDataUrl": PNG_DATA_URL });
    assert!(build_pack_from_picture(&bad_color, None, &[]).is_err());
    assert_eq!(character_id_from_name("!!", &[]), "personagem");
}
