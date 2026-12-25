extends Node
## A oficina de montar na casa. É um protótipo: ainda não tem porta nem sala, e só abre no teste
## (`-- --teste-oficina`), logo que o jogo começa e, depois, pela tecla O no canto da casa.

const KeyHint = preload("res://scripts/key_hint.gd")
const WorkshopPanel = preload("res://scripts/workshop_panel.gd")
const HINT_POSITION := Vector2(24, 24)

var is_trial := false
var _house: Node
var _panel: WorkshopPanel
var _open_hint: Button


func build_workshop(house: Node) -> void:
	_house = house
	is_trial = SchoolCore.WORKSHOP_TRIAL_ARG in OS.get_cmdline_user_args()
	house.add_child(self)
	_panel = WorkshopPanel.new()
	add_child(_panel)
	_panel.workshop_closed.connect(house._on_object_closeup_closed)
	if is_trial:
		start_trial()


func start_trial() -> void:
	DisplayServer.window_set_title("Escola da Emma (teste da oficina)")
	var hint_layer := CanvasLayer.new()
	_open_hint = KeyHint.make(["O"], "abrir a oficina", open_workshop)
	_open_hint.position = HINT_POSITION
	hint_layer.add_child(_open_hint)
	add_child(hint_layer)
	open_workshop.call_deferred()


func workshop_panel():
	return _panel


func is_workshop_open() -> bool:
	return _panel.is_workshop_open


func open_workshop() -> void:
	if _house.is_any_panel_open():
		return
	_house._emma.can_walk = false
	GameSound.play_sound("book_place")
	_panel.open_workshop()


func _process(_delta: float) -> void:
	if _open_hint != null:
		_open_hint.visible = not _house.is_any_panel_open()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if is_trial and key and key.pressed and not key.echo and key.physical_keycode == KEY_O and not _house.is_any_panel_open():
		open_workshop()
		get_viewport().set_input_as_handled()
