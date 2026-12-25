extends Control
## Pergunta por cima da mesa, antes de apagar ou de mandar algo que ela talvez não quisesse:
## a frase e duas teclas que também são botões (E faz, Esc volta), no mesmo desenho dos guias.

const GameTheme = preload("res://scripts/game_theme.gd")
const KeyHint = preload("res://scripts/key_hint.gd")

var is_open := false
var _message: Label
var _key_row: HFlowContainer
var _yes_action: Callable


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	var style := GameTheme.flat_box(GameTheme.CREAM, 14, 34, 26)
	style.set_border_width_all(4)
	style.border_color = GameTheme.GOLD_SHADOW
	card.add_theme_stylebox_override("panel", style)
	center.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 22)
	card.add_child(column)
	_message = Label.new()
	_message.custom_minimum_size.x = 520
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.add_theme_font_size_override("font_size", 26)
	_message.add_theme_color_override("font_color", GameTheme.WOOD_DARK)
	column.add_child(_message)
	_key_row = KeyHint.make_row([])
	_key_row.alignment = FlowContainer.ALIGNMENT_CENTER
	column.add_child(_key_row)


## Mostra a pergunta. `yes_action` roda só se ela confirmar; voltar não muda nada na mesa.
func ask(message: String, yes_text: String, no_text: String, yes_action: Callable) -> void:
	_message.text = message
	_yes_action = yes_action
	for old_key in _key_row.get_children():
		_key_row.remove_child(old_key)
		old_key.queue_free()
	_key_row.add_child(KeyHint.make(["E"], yes_text, answer_yes))
	_key_row.add_child(KeyHint.make(["Esc"], no_text, answer_no))
	visible = true
	is_open = true


func answer_yes() -> void:
	answer_no()
	_yes_action.call()


func answer_no() -> void:
	visible = false
	is_open = false


## O que a pergunta mostra agora (para o teste da casa): a frase e as teclas.
func describe_question() -> String:
	return "%s | %s" % [_message.text, " / ".join(_key_row.get_children().map(func(key): return key.hint_text()))] if is_open else ""


func _unhandled_input(event: InputEvent) -> void:
	if not is_open or not event is InputEventKey or not event.pressed:
		return
	if event.is_action_pressed("ui_cancel"):
		answer_no()
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		answer_yes()
	else:
		return
	get_viewport().set_input_as_handled()
