extends Control
## Os números dos desenhos no alto da oficina: teclas 1 a 6 desenhadas, clicáveis, com o de agora
## contornado e os já montados com um sinal de certo.

signal puzzle_chosen(index: int)

const GameTheme = preload("res://scripts/game_theme.gd")
const KeyHint = preload("res://scripts/key_hint.gd")
const WorkshopPuzzles = preload("res://scripts/workshop_puzzles.gd")
const KEY_STEP := 48.0
const DONE_COLOR := Color("2f7d4a")

var _current_index := 0
var _done_ids: Array = []
var _marks: Control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for index in WorkshopPuzzles.PUZZLES.size():
		var number := KeyHint.make([str(index + 1)], "", func(): puzzle_chosen.emit(index))
		number.plain = true
		number.inline = true
		number.tooltip_text = WorkshopPuzzles.PUZZLES[index]["title"]
		number.position = Vector2(index * KEY_STEP, 4)
		add_child(number)
	_marks = Control.new()
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.draw.connect(draw_marks)
	add_child(_marks)


func show_puzzles(current_index: int, done_ids: Array) -> void:
	_current_index = current_index
	_done_ids = done_ids
	_marks.queue_redraw()


func draw_marks() -> void:
	for index in WorkshopPuzzles.PUZZLES.size():
		var key_place := Rect2(Vector2(index * KEY_STEP, 4), Vector2(KeyHint.KEY_SIZE, KeyHint.KEY_SIZE + KeyHint.KEY_DEPTH))
		if index == _current_index:
			_marks.draw_style_box(GameTheme.focus_ring(), key_place.grow(2))
		if WorkshopPuzzles.PUZZLES[index]["id"] in _done_ids:
			var middle := key_place.position + Vector2(KeyHint.KEY_SIZE, 2)
			_marks.draw_circle(middle, 9.0, DONE_COLOR, true, -1.0, true)
			_marks.draw_polyline(PackedVector2Array([middle + Vector2(-4, 0), middle + Vector2(-1, 4), middle + Vector2(5, -4)]), Color.WHITE, 2.5, true)
