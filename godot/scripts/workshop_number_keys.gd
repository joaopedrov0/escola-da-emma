extends Control
## Os números no alto da oficina, em teclas desenhadas e clicáveis: os desenhos guiados (1 a 6) ou os
## níveis do treino (1 a 5). O de agora fica contornado e os já feitos ganham um sinal de certo.

signal number_chosen(number: int)

const GameTheme = preload("res://scripts/game_theme.gd")
const KeyHint = preload("res://scripts/key_hint.gd")
const KEY_STEP := 48.0
const HIGHEST_NUMBER := 6
const DONE_COLOR := Color("2f7d4a")
const LEVEL_LABEL_WIDTH := 58.0

var _keys: Array[Button] = []
var _level_label: Label
var _current_number := 1
var _done_numbers: Array = []
var _marks: Control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_level_label = Label.new()
	_level_label.text = "Nível"
	_level_label.position = Vector2(-LEVEL_LABEL_WIDTH, 5)
	_level_label.add_theme_color_override("font_color", GameTheme.GOLD)
	add_child(_level_label)
	for number in range(1, HIGHEST_NUMBER + 1):
		var number_key := KeyHint.make([str(number)], "", func(): number_chosen.emit(number))
		number_key.plain = true
		number_key.inline = true
		number_key.position = Vector2((number - 1) * KEY_STEP, 4)
		add_child(number_key)
		_keys.append(number_key)
	_marks = Control.new()
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.draw.connect(draw_marks)
	add_child(_marks)


## `names`: o que cada número abre, na ordem.
func show_numbers(names: Array, current_number: int, done_numbers: Array, are_levels: bool) -> void:
	_current_number = current_number
	_done_numbers = done_numbers
	_level_label.visible = are_levels
	for key_index in _keys.size():
		_keys[key_index].visible = key_index < names.size()
		_keys[key_index].tooltip_text = names[key_index] if key_index < names.size() else ""
	_marks.queue_redraw()


func draw_marks() -> void:
	_marks.draw_style_box(GameTheme.focus_ring(), key_place(_current_number).grow(2))
	for number in _done_numbers:
		var middle: Vector2 = key_place(number).position + Vector2(KeyHint.KEY_SIZE, 2)
		_marks.draw_circle(middle, 9.0, DONE_COLOR, true, -1.0, true)
		_marks.draw_polyline(PackedVector2Array([middle + Vector2(-4, 0), middle + Vector2(-1, 4), middle + Vector2(5, -4)]), Color.WHITE, 2.5, true)


func key_place(number: int) -> Rect2:
	return Rect2(Vector2((number - 1) * KEY_STEP, 4), Vector2(KeyHint.KEY_SIZE, KeyHint.KEY_SIZE + KeyHint.KEY_DEPTH))
