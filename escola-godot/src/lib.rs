//! Extensão GDExtension do jogo: liga o núcleo em Rust do app (`src-tauri/src`) ao Godot.
//!
//! Marco 1 (teste): os módulos do núcleo entram por caminho, sem sair de `src-tauri/src`.
//! Separar o núcleo numa crate própria (`escola-core`) é o marco 2. Até lá, parte das
//! funções desses módulos só é usada pelo app Tauri, daí o `allow(dead_code)`.

#[allow(dead_code)]
#[path = "../../src-tauri/src/hybrid_clock.rs"]
mod hybrid_clock;
#[allow(dead_code)]
#[path = "../../src-tauri/src/record_store.rs"]
mod record_store;
#[allow(dead_code)]
#[path = "../../src-tauri/src/legacy_import.rs"]
mod legacy_import;
#[allow(dead_code)]
#[path = "../../src-tauri/src/school_rules.rs"]
mod school_rules;
#[allow(dead_code)]
#[path = "../../src-tauri/src/school_state.rs"]
mod school_state;
#[allow(dead_code)]
#[path = "../../src-tauri/src/school_actions.rs"]
mod school_actions;
#[allow(dead_code)]
#[path = "../../src-tauri/src/account_letter_actions.rs"]
mod account_letter_actions;
#[allow(dead_code)]
#[path = "../../src-tauri/src/category_actions.rs"]
mod category_actions;
#[allow(dead_code)]
#[path = "../../src-tauri/src/character_letter_actions.rs"]
mod character_letter_actions;
#[allow(dead_code)]
#[path = "../../src-tauri/src/media_store.rs"]
mod media_store;
#[allow(dead_code)]
#[path = "../../src-tauri/src/character_pack.rs"]
mod character_pack;
#[allow(dead_code)]
#[path = "../../src-tauri/src/character_pack_sync.rs"]
mod character_pack_sync;
#[allow(dead_code)]
#[path = "../../src-tauri/src/sync_identity.rs"]
mod sync_identity;
#[allow(dead_code)]
#[path = "../../src-tauri/src/sync_protocol.rs"]
mod sync_protocol;
#[allow(dead_code)]
#[path = "../../src-tauri/src/sync_pairing.rs"]
mod sync_pairing;
#[allow(dead_code)]
#[path = "../../src-tauri/src/sync_transport.rs"]
mod sync_transport;
#[allow(dead_code)]
#[path = "../../src-tauri/src/sync_discovery.rs"]
mod sync_discovery;
#[allow(dead_code)]
#[path = "../../src-tauri/src/sync_service.rs"]
mod sync_service;

mod core_log_bridge;
mod core_session;
mod escola_core_node;

use godot::prelude::*;

struct EscolaGodotExtension;

#[gdextension]
unsafe impl ExtensionLibrary for EscolaGodotExtension {}
