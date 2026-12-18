extends CanvasLayer
## Painel "de perto" de um objeto da casa, com conteúdo provisório. Esc (ou E) fecha.

signal closeup_closed

const PANEL_BACKGROUND_COLOR := Color("fdf6e3")
const PANEL_BORDER_COLOR := Color("8b5a2b")
const TITLE_COLOR := Color("5b3a1e")
const BODY_COLOR := Color("3b2a1d")
const HINT_COLOR := Color("8a7560")

var is_closeup_open := false

var _closeup_root: Control
var _title_label: Label
var _body_label: Label


func _ready() -> void:
	layer = 10
	_closeup_root = Control.new()
	_closeup_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_closeup_root)
	_closeup_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim_backdrop := ColorRect.new()
	dim_backdrop.color = Color(0, 0, 0, 0.45)
	_closeup_root.add_child(dim_backdrop)
	dim_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center_box := CenterContainer.new()
	_closeup_root.add_child(center_box)
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_box.add_child(build_closeup_card())
	_closeup_root.visible = false


func build_closeup_card() -> PanelContainer:
	var closeup_card := PanelContainer.new()
	closeup_card.custom_minimum_size = Vector2(720, 400)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = PANEL_BACKGROUND_COLOR
	card_style.set_corner_radius_all(18)
	card_style.set_border_width_all(4)
	card_style.border_color = PANEL_BORDER_COLOR
	card_style.set_content_margin_all(32)
	closeup_card.add_theme_stylebox_override("panel", card_style)
	var card_column := VBoxContainer.new()
	card_column.add_theme_constant_override("separation", 18)
	closeup_card.add_child(card_column)
	_title_label = build_closeup_label(36, TITLE_COLOR)
	card_column.add_child(_title_label)
	_body_label = build_closeup_label(26, BODY_COLOR)
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.custom_minimum_size = Vector2(656, 0)
	_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_column.add_child(_body_label)
	var close_hint := build_closeup_label(20, HINT_COLOR)
	close_hint.text = "Esc para fechar"
	close_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	card_column.add_child(close_hint)
	return closeup_card


func build_closeup_label(font_size: int, font_color: Color) -> Label:
	var closeup_label := Label.new()
	closeup_label.add_theme_font_size_override("font_size", font_size)
	closeup_label.add_theme_color_override("font_color", font_color)
	return closeup_label


func open_object_closeup(title_text: String, body_text: String) -> void:
	_title_label.text = title_text
	_body_label.text = body_text
	_closeup_root.visible = true
	is_closeup_open = true


func close_object_closeup() -> void:
	_closeup_root.visible = false
	is_closeup_open = false
	closeup_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not is_closeup_open:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact"):
		close_object_closeup()
		get_viewport().set_input_as_handled()
