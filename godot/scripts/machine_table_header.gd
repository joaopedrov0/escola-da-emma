extends Control
## O alto da mesa de máquinas: o título do capítulo, em que passo ela está e uma tecla para cada
## capítulo (1 a 6), com os feitos marcados e os fechados apagados. Clicar na tecla abre o capítulo.

signal chapter_clicked(level_index: int)

const GameTheme = preload("res://scripts/game_theme.gd")
const KeyHint = preload("res://scripts/key_hint.gd")
const PizzeriaLevels = preload("res://scripts/pizzeria_levels.gd")
## Os cinco passos de um capítulo; assistir e adivinhar são a mesma etapa (`watch`).
const STEP_NAMES := ["Assistir", "Adivinhar", "Consertar", "Montar", "Explicar"]
const STEP_DOTS_LEFT := 500.0
const DOT_STEP := 22.0
const CHAPTER_KEYS_RIGHT := 990.0
const CHAPTER_KEY_STEP := 40.0
const DONE_COLOR := Color("4f8f4a")

var _title := ""
var _step := -1
var _open_index := 0
var _pizzeria := {}


func show_chapter(level: Dictionary, step: int, pizzeria: Dictionary) -> void:
	_open_index = PizzeriaLevels.level_index(level["id"])
	_title = PizzeriaLevels.level_title(level)
	_step = step if level["stages"].size() > 1 else -1
	_pizzeria = pizzeria
	queue_redraw()


func header_text() -> String:
	return _title if _step < 0 else "%s | %s" % [_title, STEP_NAMES[_step]]


static func chapter_key_rect(level_index: int) -> Rect2:
	return Rect2(CHAPTER_KEYS_RIGHT - (PizzeriaLevels.LEVELS.size() - level_index) * CHAPTER_KEY_STEP, 13, KeyHint.KEY_SIZE, KeyHint.KEY_SIZE)


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouse:
		return
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	for level_index in PizzeriaLevels.LEVELS.size():
		if chapter_key_rect(level_index).grow(4).has_point(event.position):
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				chapter_clicked.emit(level_index)


func _draw() -> void:
	var font := get_theme_default_font()
	draw_string(font, Vector2(24, 40), _title, HORIZONTAL_ALIGNMENT_LEFT, STEP_DOTS_LEFT - 34, 26, GameTheme.CREAM)
	if _step >= 0:
		for step in STEP_NAMES.size():
			var center := Vector2(STEP_DOTS_LEFT + step * DOT_STEP, 31)
			draw_circle(center, 7.0, GameTheme.GOLD if step <= _step else GameTheme.WOOD_DARK, true, -1.0, true)
		draw_string(font, Vector2(STEP_DOTS_LEFT + STEP_NAMES.size() * DOT_STEP + 2, 38), STEP_NAMES[_step], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, GameTheme.GOLD)
	for level_index in PizzeriaLevels.LEVELS.size():
		draw_chapter_key(level_index)


func draw_chapter_key(level_index: int) -> void:
	var key_rect := chapter_key_rect(level_index)
	var is_open := PizzeriaLevels.lock_reason(level_index, _pizzeria) == ""
	if level_index == _open_index:
		draw_style_box(GameTheme.flat_box(GameTheme.GOLD, 8, 0, 0), key_rect.grow_individual(3, 3, 3, 7))
	if is_open:
		KeyHint.draw_key_cap(self, key_rect)
	else:
		draw_style_box(GameTheme.flat_box(GameTheme.WOOD_DARK, 6, 0, 0), key_rect)
	draw_string(get_theme_default_font(), key_rect.position + Vector2(0, 22), str(level_index + 1), HORIZONTAL_ALIGNMENT_CENTER, key_rect.size.x, 18,
		KeyHint.KEY_MARK if is_open else GameTheme.PAPER_EDGE)
	if PizzeriaLevels.LEVELS[level_index]["id"] in _pizzeria.get("completedLevels", []):
		draw_done_mark(key_rect.position + Vector2(KeyHint.KEY_SIZE - 2, 0))


func draw_done_mark(center: Vector2) -> void:
	draw_circle(center, 9.0, DONE_COLOR, true, -1.0, true)
	draw_polyline(PackedVector2Array([center + Vector2(-4, 0), center + Vector2(-1, 4), center + Vector2(5, -4)]), GameTheme.CREAM, 2.5, true)
