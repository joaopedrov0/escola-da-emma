//! Extensão GDExtension do jogo: liga o núcleo da Escola da Emma (`escola-core`) ao Godot.

mod core_log_bridge;
mod core_session;
mod escola_core_node;
mod game_update;

use godot::prelude::*;

struct EscolaGodotExtension;

#[gdextension]
unsafe impl ExtensionLibrary for EscolaGodotExtension {}
