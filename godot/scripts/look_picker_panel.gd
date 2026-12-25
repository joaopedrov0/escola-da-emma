extends CanvasLayer
## O espelho da entrada: as três aparências da menina lado a lado, grandes, cada uma de frente,
## de costas e de lado. Ela escolhe com as setas e E (ou Enter, ou clicando) e a escolha fica no perfil
## dela (`playerLook`, pelo núcleo), então vale também no outro computador depois da sincronização.

signal picker_closed
## Ela escolheu uma aparência (já guardada no perfil).
signal look_chosen(look: String)

const GameTheme = preload("res://scripts/game_theme.gd")
const PlayerLooks = preload("res://scripts/player_looks.gd")
const KeyHint = preload("res://scripts/key_hint.gd")
const PIXEL_SCALE := 7.0
const CARD_COLOR := Color("fdf6e3")
const CARD_CHOSEN_COLOR := Color("fff4cf")

var is_picker_open := false

var _root: Control
var _cards: Dictionary = {}
var _status_label: Label
var _looks: Array = PlayerLooks.LOOKS.keys()
var _highlighted := 0
var _current_look := PlayerLooks.DEFAULT_LOOK


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim_backdrop := ColorRect.new()
	dim_backdrop.color = Color(0, 0, 0, 0.6)
	_root.add_child(dim_backdrop)
	dim_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center_box := CenterContainer.new()
	_root.add_child(center_box)
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_box.add_child(build_mirror_frame())
	_root.visible = false


func build_mirror_frame() -> PanelContainer:
	var frame := PanelContainer.new()
	var frame_style := GameTheme.flat_box(Color("bfe3f0"), 16, 28, 22)
	frame_style.set_border_width_all(12)
	frame_style.border_color = GameTheme.WOOD
	frame.add_theme_stylebox_override("panel", frame_style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	frame.add_child(column)
	column.add_child(mirror_label("Espelho: como você quer ser?", 28, GameTheme.WOOD_DARK))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	column.add_child(row)
	for look_index in _looks.size():
		_cards[_looks[look_index]] = build_look_card(look_index)
		row.add_child(_cards[_looks[look_index]])
	_status_label = mirror_label("", 20, GameTheme.WOOD_DARK)
	column.add_child(_status_label)
	var hints := KeyHint.make_row([KeyHint.make(["←", "→"], "escolher"), KeyHint.make(["E"], "vestir", wear_highlighted_look),
		KeyHint.make(["Esc"], "fechar", close_look_picker)])
	hints.alignment = FlowContainer.ALIGNMENT_CENTER
	column.add_child(hints)
	return frame


static func mirror_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


## Cartão de uma aparência: o nome, a menina grande de frente e, embaixo, de costas e de lado.
func build_look_card(look_index: int) -> PanelContainer:
	var look: String = _looks[look_index]
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			highlight_look(look_index)
			wear_highlighted_look())
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 6)
	card.add_child(column)
	column.add_child(mirror_label(PlayerLooks.LOOKS[look]["name"], 22, GameTheme.WOOD))
	column.add_child(look_picture(look, "down", PIXEL_SCALE))
	var small_views := HBoxContainer.new()
	small_views.alignment = BoxContainer.ALIGNMENT_CENTER
	small_views.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(small_views)
	for view in ["up", "side"]:
		small_views.add_child(look_picture(look, view, PIXEL_SCALE / 2.0))
	return card


static func look_picture(look: String, view: String, pixel_scale: float) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = PlayerLooks.frame_texture(look, view, 0)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.custom_minimum_size = picture.texture.get_size() * pixel_scale
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture


func card_box(chosen: bool, highlighted: bool) -> StyleBoxFlat:
	var box := GameTheme.flat_box(CARD_CHOSEN_COLOR if chosen else CARD_COLOR, 8, 22, 16)
	box.set_border_width_all(5 if highlighted else 0)
	box.border_color = GameTheme.GOLD
	return box


func open_look_picker(current_look: String) -> void:
	_current_look = current_look if PlayerLooks.is_known_look(current_look) else PlayerLooks.DEFAULT_LOOK
	highlight_look(_looks.find(_current_look))
	_root.visible = true
	is_picker_open = true


func highlight_look(look_index: int) -> void:
	_highlighted = wrapi(look_index, 0, _looks.size())
	for index in _looks.size():
		_cards[_looks[index]].add_theme_stylebox_override("panel", card_box(_looks[index] == _current_look, index == _highlighted))


## Veste a aparência marcada: guarda no perfil pelo núcleo e avisa a casa.
func wear_highlighted_look() -> String:
	var look: String = _looks[_highlighted]
	var save_error: String = SchoolCore.core.set_player_look(look) if SchoolCore.is_core_open() else SchoolCore.open_error
	if save_error != "":
		_status_label.text = "Não deu para guardar: " + save_error
		return save_error
	SchoolCore.reload_school_state()
	_current_look = look
	highlight_look(_highlighted)
	_status_label.text = "Agora você é a %s!" % PlayerLooks.LOOKS[look]["name"]
	GameSound.play_sound("paper_focus")
	look_chosen.emit(look)
	return ""


func close_look_picker() -> void:
	_root.visible = false
	is_picker_open = false
	picker_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not is_picker_open or not event is InputEventKey or not event.pressed:
		return
	if event.is_action_pressed("ui_cancel"):
		close_look_picker()
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		wear_highlighted_look()
	elif event.is_action_pressed("move_left") or event.is_action_pressed("move_right"):
		highlight_look(_highlighted + (1 if event.is_action_pressed("move_right") else -1))
	else:
		return
	get_viewport().set_input_as_handled()
