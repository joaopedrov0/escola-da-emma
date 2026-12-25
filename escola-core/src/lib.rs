//! Núcleo da Escola da Emma: dados, regras, mídias, pacotes de personagem e sync na LAN.
//! Rust puro, sem Tauri e sem Godot. O app dos pais (`src-tauri`) e a extensão do jogo
//! (`escola-godot`) são camadas finas por cima desta crate.

pub mod account_letter_actions;
pub mod category_actions;
pub mod character_actions;
pub mod character_letter_actions;
pub mod character_pack;
pub mod character_pack_sync;
pub mod character_picture;
pub mod character_roster;
pub mod hybrid_clock;
pub mod legacy_import;
pub mod media_store;
pub mod pizzeria;
pub mod record_store;
pub mod report_blocks;
pub mod school_actions;
pub mod school_admin;
pub mod school_reset;
pub mod school_rules;
pub mod school_state;
pub mod sync_discovery;
pub mod sync_identity;
pub mod sync_overview;
pub mod sync_pairing;
pub mod sync_protocol;
pub mod sync_service;
pub mod sync_transport;
pub mod workshop;
