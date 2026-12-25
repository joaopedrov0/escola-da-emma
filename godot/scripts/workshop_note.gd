extends Control
## O bilhete na oficina: o retrato de quem cuida dela e o que ela diz agora.

const GameTheme = preload("res://scripts/game_theme.gd")
const CharacterPortrait = preload("res://scripts/character_portrait.gd")
const NOTE_FONT = preload("res://fonts/kalam-400.woff2")
const NOTE_SIZE := Vector2(720, 98)
const NOTE_COLOR := Color("fff3c9")
const NOTE_EDGE := Color("f3e2a4")
const NOTE_INK := Color("4a2a14")
const PIN_COLOR := Color("c0392b")
const SHADOW := Color(0, 0, 0, 0.24)
const PORTRAIT_SIZE := Vector2(84, 84)

var _label: Label
var _portrait_slot: Control


func _init() -> void:
	size = NOTE_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_slot = Control.new()
	_portrait_slot.position = Vector2(14, 14)
	_portrait_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_portrait_slot)
	_label = Label.new()
	_label.position = Vector2(112, 5)
	_label.size = Vector2(NOTE_SIZE.x - 126, NOTE_SIZE.y - 5)
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_override("font", NOTE_FONT)
	_label.add_theme_font_size_override("font_size", 20)
	_label.add_theme_constant_override("line_spacing", -5)
	_label.add_theme_color_override("font_color", NOTE_INK)
	add_child(_label)


func show_note(note: String, character_id: String, expression: String) -> void:
	_label.text = note
	for old_portrait in _portrait_slot.get_children():
		_portrait_slot.remove_child(old_portrait)
		old_portrait.queue_free()
	var portrait := CharacterPortrait.build_portrait(character_id, expression, SchoolCore.school_state, PORTRAIT_SIZE)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.size = PORTRAIT_SIZE
	_portrait_slot.add_child(portrait)


func note_text() -> String:
	return _label.text


## O texto inteiro cabe no bilhete (para o teste da oficina).
func does_note_fit() -> bool:
	var paper_height := NOTE_SIZE.y - 5.0
	return _label.get_line_count() * (_label.get_line_height() + _label.get_theme_constant("line_spacing")) <= paper_height


func _draw() -> void:
	draw_rect(Rect2(Vector2(4, 6), NOTE_SIZE), SHADOW)
	draw_rect(Rect2(Vector2.ZERO, NOTE_SIZE), NOTE_COLOR)
	draw_rect(Rect2(Vector2.ZERO, Vector2(NOTE_SIZE.x, 5)), NOTE_EDGE)
	draw_circle(Vector2(NOTE_SIZE.x / 2.0, 1), 7.0, PIN_COLOR, true, -1.0, true)
