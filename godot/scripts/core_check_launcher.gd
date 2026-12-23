extends Node
## Atalhos de teste (sempre carregado): F9 abre o painel do núcleo em Rust (só fora do jogo
## exportado, porque ele mexe no banco sem passar pela casa); na linha de comando,
## `-- --core-check` roda o teste do núcleo e `-- --house-check` o teste da casa, e o jogo fecha
## com código 0 (passou) ou 1.

const CORE_CHECK_SCENE := "res://scenes/core_check.tscn"
const HouseCheckRunner = preload("res://scripts/house_check_runner.gd")


func _ready() -> void:
	var user_args := OS.get_cmdline_user_args()
	if "--core-check" in user_args:
		get_tree().change_scene_to_file.call_deferred(CORE_CHECK_SCENE)
	elif "--house-check" in user_args:
		run_house_check.call_deferred()


func run_house_check() -> void:
	var passed: bool = await HouseCheckRunner.new().run_house_check(get_tree())
	print("HOUSE CHECK %s" % ("PASSOU" if passed else "FALHOU"))
	if SchoolCore.core:
		SchoolCore.core.queue_free()
	await get_tree().process_frame
	get_tree().quit(0 if passed else 1)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if OS.is_debug_build() and key and key.pressed and not key.echo and key.keycode == KEY_F9:
		get_tree().change_scene_to_file(CORE_CHECK_SCENE)
