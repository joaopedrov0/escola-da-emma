extends Node
## Atalho do marco 1 (sempre carregado): F9 abre o painel do núcleo em Rust, e
## `-- --core-check` na linha de comando roda o teste automático e fecha o jogo.

const CORE_CHECK_SCENE := "res://scenes/core_check.tscn"


func _ready() -> void:
	if "--core-check" in OS.get_cmdline_user_args():
		get_tree().change_scene_to_file.call_deferred(CORE_CHECK_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == KEY_F9:
		get_tree().change_scene_to_file(CORE_CHECK_SCENE)
