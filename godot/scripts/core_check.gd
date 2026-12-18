extends Control
## Painel do marco 1 (F9 na casa): mostra o núcleo em Rust rodando dentro do Godot, com o banco
## real do jogo (`user://`) e a sincronização com o app dos pais. Com `-- --core-check`, roda o
## teste automático (`core_check_runner.gd`) e fecha o jogo com código 0 (passou) ou 1.

const CoreCheckRunner = preload("res://scripts/core_check_runner.gd")
const GAME_DATA_DIR := "user://"
const HOUSE_SCENE := "res://scenes/school_house.tscn"

var _core: Node
var _info_label: Label
var _log_label: Label
var _spinner: ColorRect


func _ready() -> void:
	if "--core-check" in OS.get_cmdline_user_args():
		var passed: bool = await CoreCheckRunner.new().run_core_check(self)
		print("CORE CHECK %s" % ("PASSOU" if passed else "FALHOU"))
		get_tree().quit(0 if passed else 1)
		return
	_build_panel()
	_open_game_core()


func _process(delta: float) -> void:
	if _spinner:
		_spinner.rotation += delta * TAU * 0.5


func _open_game_core() -> void:
	if not ClassDB.class_exists("EscolaCore"):
		_info_label.text = "A biblioteca Rust não carregou. Compile escola-godot (veja godot/README.md)."
		return
	_core = ClassDB.instantiate("EscolaCore")
	add_child(_core)
	_core.core_log.connect(_append_log_line)
	_core.school_data_changed.connect(_refresh_info)
	var open_error: String = _core.open_store(GAME_DATA_DIR)
	if open_error != "":
		_info_label.text = "Erro ao abrir o banco: " + open_error
		return
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_refresh_info)
	add_child(timer)
	_refresh_info()


func _refresh_info() -> void:
	if not _core or not _core.is_store_open():
		return
	var state: Dictionary = JSON.parse_string(_core.school_state_json())
	var sync: Dictionary = JSON.parse_string(_core.sync_overview_json())
	var pairing = sync.get("pairing")
	var lines := [
		"Missões: %d   Relatórios: %d   Perguntas: %d   Cartas: %d" % [state.missions.size(), state.reports.size(), state.questions.size(), state.letters.size()],
		"Este computador: %s (%s…)" % [sync.deviceName, sync.fingerprint],
		"Endereço para os pais: %s   porta %d" % [sync.get("primaryAddress", "?"), sync.port],
		"Porta de sincronização: %s" % sync.listener,
		"Computadores pareados: %d   na rede: %d" % [sync.peers.size(), sync.discoveredPeers.size()],
		"Código de pareamento: %s" % ("%s (vale mais %d s)" % [pairing.code, pairing.expiresInSeconds] if pairing else "fechado"),
		"Última sincronização: %s" % JSON.stringify(sync.get("lastOutcome")),
		"Quadros por segundo: %d" % Engine.get_frames_per_second(),
	]
	_info_label.text = "\n".join(lines)


func _append_log_line(line: String) -> void:
	_log_label.text = (line + "\n" + _log_label.text).left(2000)


func _build_panel() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 32)
	add_child(box)
	var title := Label.new()
	title.text = "Núcleo em Rust dentro do Godot (marco 1)"
	title.add_theme_font_size_override("font_size", 28)
	box.add_child(title)
	_spinner = ColorRect.new()
	_spinner.custom_minimum_size = Vector2(24, 24)
	_spinner.pivot_offset = Vector2(12, 12)
	_spinner.color = Color("c8a45a")
	box.add_child(_spinner)
	_info_label = Label.new()
	_info_label.text = "Abrindo o banco…"
	box.add_child(_info_label)
	box.add_child(_build_button_row())
	_log_label = Label.new()
	_log_label.modulate = Color(1, 1, 1, 0.7)
	box.add_child(_log_label)


func _build_button_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	_add_button(row, "Criar pergunta de teste", _on_create_question_pressed)
	_add_button(row, "Abrir pareamento", _on_open_pairing_pressed)
	_add_button(row, "Sincronizar agora", _on_sync_now_pressed)
	_add_button(row, "Voltar para a casa", _on_back_to_house_pressed)
	return row


func _add_button(row: HBoxContainer, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	row.add_child(button)


func _on_create_question_pressed() -> void:
	if _core and _core.is_store_open():
		var error: String = _core.create_question("Pergunta criada no jogo às " + Time.get_time_string_from_system())
		_append_log_line("Pergunta criada." if error == "" else error)
		_refresh_info()


func _on_open_pairing_pressed() -> void:
	if _core and _core.is_store_open():
		_core.open_pairing()
		_refresh_info()


func _on_sync_now_pressed() -> void:
	if _core and _core.is_store_open():
		_core.sync_now()
		_append_log_line("Sincronização pedida.")


func _on_back_to_house_pressed() -> void:
	get_tree().change_scene_to_file(HOUSE_SCENE)
