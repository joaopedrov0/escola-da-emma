extends Control
## O tampo da mesa de máquinas: a esteira, as máquinas, os lugares vazios e a pizza andando, em pixel
## art (`art/pizzaria/`, 3 px por ponto). Só desenha e anima o que está em `pizza_line.gd`; quem manda é
## o painel (`machine_table_panel.gd`). Clicar num lugar vazio é o mesmo que ir até ele e apertar E.

signal slot_clicked(column: int)
signal slot_hovered(column: int)

const PixelSheet = preload("res://scripts/pixel_sheet.gd")
const PizzaLine = preload("res://scripts/pizza_line.gd")
const GameTheme = preload("res://scripts/game_theme.gd")
const PIXEL := PixelSheet.PIXEL
const CELL := 32 * PIXEL
const SURFACE_SIZE := Vector2(1164, 342)
const GRID_CORNER := Vector2(6, 48)
## A esteira passa pela linha do meio das três da mesa.
const BELT_ROW := 1
const GRID_ROWS := 3
const TOP_COLOR := Color("c8a27c")
const TOP_EDGE := Color("8a5c38")
const TOP_LIGHT := Color("ddbd96")
const TOP_GRAIN := Color("bb946d")
const GRID_MARK := Color("a87f5a")
const SHADOW := Color(0, 0, 0, 0.18)
const PICTURES := {
	"belt": preload("res://art/pizzaria/esteira.png"), "belt_marks": preload("res://art/pizzaria/esteira-riscos.png"),
	"crate": preload("res://art/pizzaria/maquina-caixote.png"), "press": preload("res://art/pizzaria/maquina-prensa.png"),
	"press_plate": preload("res://art/pizzaria/maquina-prensa-chapa.png"), "sauce": preload("res://art/pizzaria/maquina-molho.png"),
	"oven": preload("res://art/pizzaria/maquina-forno.png"), "window": preload("res://art/pizzaria/maquina-entrega.png"),
	"splash": preload("res://art/pizzaria/respingo.png"),
}
## Todos os estados da pizza, já carregados: uma figura carregada só na hora de desenhar sai em branco.
const PIZZA_PICTURES := {
	"massa-bola": preload("res://art/pizzaria/massa-bola.png"),
	"massa-bola-assada": preload("res://art/pizzaria/massa-bola-assada.png"),
	"massa-bola-molho": preload("res://art/pizzaria/massa-bola-molho.png"),
	"massa-bola-molho-assada": preload("res://art/pizzaria/massa-bola-molho-assada.png"),
	"massa-disco": preload("res://art/pizzaria/massa-disco.png"),
	"massa-disco-assada": preload("res://art/pizzaria/massa-disco-assada.png"),
	"massa-disco-molho": preload("res://art/pizzaria/massa-disco-molho.png"),
	"massa-disco-molho-assada": preload("res://art/pizzaria/massa-disco-molho-assada.png"),
	"massa-disco-respingo": preload("res://art/pizzaria/massa-disco-respingo.png"),
	"massa-disco-respingo-assada": preload("res://art/pizzaria/massa-disco-respingo-assada.png"),
}
const BELT_MARKS_TOP := 12
const PRESS_PLATE_TOP := 14
const PRESS_PLATE_DROP := 6
## A máquina na mão flutua acima do lugar escolhido.
const HELD_LIFT := 30.0
const TRAVEL_SECONDS := 0.55
const WORK_SECONDS := 0.22
const LEAVE_SECONDS := 0.4

var line: PizzaLine
var selected_slot := -1
var pizza_place := float(PizzaLine.START_COLUMN)
var _shown_pizza := {}
var _delivered := false
var _belt_shift := 0.0
var _plate_drop := 0.0
var _working_column := -1
var _splash_strength := 0.0
var _tween: Tween
var _splash_tween: Tween


func _init() -> void:
	custom_minimum_size = SURFACE_SIZE
	size = SURFACE_SIZE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP


## Mostra a linha como está agora, sem animação.
func show_line(new_line: PizzaLine) -> void:
	line = new_line
	pizza_place = line.pizza_column
	_shown_pizza = line.pizza
	_delivered = line.is_finished()
	_plate_drop = 0.0
	_splash_strength = 0.0
	queue_redraw()


func is_animating() -> bool:
	return _tween != null and _tween.is_valid()


## Um passo: a pizza anda até a máquina, a máquina trabalha e a pizza sai para a esteira.
func animate_step(step: Dictionary, on_done: Callable) -> void:
	_working_column = step["column"]
	_tween = create_tween()
	_tween.tween_method(move_pizza_to, pizza_place, float(step["column"]), TRAVEL_SECONDS)
	_tween.tween_method(lower_press_plate, 0.0, 1.0, WORK_SECONDS)
	_tween.tween_callback(change_shown_pizza.bind(step))
	_tween.tween_method(lower_press_plate, 1.0, 0.0, WORK_SECONDS)
	if step["machine"] != "window":
		_tween.tween_method(move_pizza_to, float(step["column"]), float(step["column"] + 1), LEAVE_SECONDS)
	_tween.tween_callback(on_done)


## Pula para o fim do passo (teste automático).
func finish_animation() -> void:
	if is_animating():
		_tween.custom_step(10.0)
		_tween.kill()


func stop_animation() -> void:
	for running_tween in [_tween, _splash_tween]:
		if running_tween != null:
			running_tween.kill()


func move_pizza_to(place: float) -> void:
	_belt_shift = fposmod(_belt_shift + (place - pizza_place) * 32.0, 32.0)
	pizza_place = place
	queue_redraw()


func lower_press_plate(amount: float) -> void:
	_plate_drop = amount
	queue_redraw()


func change_shown_pizza(step: Dictionary) -> void:
	_shown_pizza = step["after"]
	_delivered = step["machine"] == "window"
	if step["machine"] == "press" and step["after"]["sauce"] == "splashed":
		_splash_strength = 1.0
		_splash_tween = create_tween()
		_splash_tween.tween_method(fade_splash, 1.0, 0.0, 1.1)
	queue_redraw()


func fade_splash(strength: float) -> void:
	_splash_strength = strength
	queue_redraw()


func cell_corner(column: float, row := BELT_ROW) -> Vector2:
	return GRID_CORNER + Vector2(column, row) * CELL


func _gui_input(event: InputEvent) -> void:
	if line == null or not event is InputEventMouse:
		return
	var column := floori((event.position.x - GRID_CORNER.x) / CELL)
	var over_slot: bool = column in line.slot_columns() and event.position.y > cell_corner(0).y - CELL / 2.0 and event.position.y < cell_corner(0).y + CELL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if over_slot and not line.has_started() else Control.CURSOR_ARROW
	if not over_slot:
		return
	if event is InputEventMouseMotion:
		slot_hovered.emit(column)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		slot_clicked.emit(column)


func _draw() -> void:
	draw_table_top()
	if line == null:
		return
	var columns: int = line.level["cells"].size()
	for column in range(1, columns - 1):
		draw_belt_cell(column)
	for column in line.slot_columns():
		draw_slot_mark(column)
	if not _delivered:
		draw_pizza(_shown_pizza, cell_corner(pizza_place) + Vector2(12, 32))
	for column in columns:
		if line.machine_at(column) != "":
			draw_machine(line.machine_at(column), column)
	if _delivered:
		draw_pizza(_shown_pizza, cell_corner(pizza_place) + Vector2(12, 50))
	if _splash_strength > 0.0:
		var splash_corner := cell_corner(_working_column) + Vector2(-24, 6)
		draw_texture_rect(PICTURES["splash"], Rect2(splash_corner, PICTURES["splash"].get_size() * PIXEL), false, Color(1, 1, 1, _splash_strength))
	draw_held_machine()


func draw_table_top() -> void:
	draw_rect(Rect2(Vector2.ZERO, SURFACE_SIZE), TOP_EDGE)
	draw_rect(Rect2(Vector2.ZERO, SURFACE_SIZE).grow(-PIXEL), TOP_COLOR)
	for grain in range(1, 8):
		draw_rect(Rect2(PIXEL, roundf(grain * SURFACE_SIZE.y / 8.0), SURFACE_SIZE.x - 2 * PIXEL, PIXEL), TOP_GRAIN)
	draw_rect(Rect2(PIXEL, PIXEL, SURFACE_SIZE.x - 2 * PIXEL, PIXEL), TOP_LIGHT)
	for row in GRID_ROWS + 1:
		for column in int(SURFACE_SIZE.x / CELL) + 1:
			var mark := cell_corner(column, row)
			draw_rect(Rect2(mark - Vector2(4.5, 1.5), Vector2(9, 3)), GRID_MARK)
			draw_rect(Rect2(mark - Vector2(1.5, 4.5), Vector2(3, 9)), GRID_MARK)


## A borracha e, por cima, os riscos e a seta, que andam junto com a pizza.
func draw_belt_cell(column: int) -> void:
	var corner := cell_corner(column)
	draw_texture_rect(PICTURES["belt"], Rect2(corner, Vector2(CELL, CELL)), false)
	var shift := floorf(_belt_shift)
	var marks: Texture2D = PICTURES["belt_marks"]
	var marks_corner := corner + Vector2(0, BELT_MARKS_TOP * PIXEL)
	draw_texture_rect_region(marks, Rect2(marks_corner + Vector2(shift * PIXEL, 0), Vector2(32 - shift, 14) * PIXEL), Rect2(0, 0, 32 - shift, 14))
	if shift > 0.0:
		draw_texture_rect_region(marks, Rect2(marks_corner, Vector2(shift, 14) * PIXEL), Rect2(32 - shift, 0, shift, 14))


func draw_slot_mark(column: int) -> void:
	if line.placed.has(column):
		return
	var is_selected := column == selected_slot and not line.has_started()
	var slot_rect := Rect2(cell_corner(column), Vector2(CELL, CELL)).grow(-PIXEL)
	var color := GameTheme.GOLD if is_selected else GameTheme.CREAM
	if is_selected:
		draw_rect(slot_rect, Color(GameTheme.GOLD, 0.28))
	for side in [[slot_rect.position, Vector2(slot_rect.end.x, slot_rect.position.y)], [Vector2(slot_rect.position.x, slot_rect.end.y), slot_rect.end],
			[slot_rect.position, Vector2(slot_rect.position.x, slot_rect.end.y)], [Vector2(slot_rect.end.x, slot_rect.position.y), slot_rect.end]]:
		draw_dashed_line(side[0], side[1], color, PIXEL, 12.0)
	if not line.has_started() and not (is_selected and not line.hand.is_empty()):
		draw_outlined_text("?", slot_rect.position + Vector2(0, 58), slot_rect.size.x, 38)


func draw_outlined_text(text: String, baseline: Vector2, width: float, font_size: int) -> void:
	var font := get_theme_default_font()
	draw_string_outline(font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, 6, GameTheme.INK)
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, GameTheme.CREAM)


func draw_pizza(state: Dictionary, corner: Vector2) -> void:
	var picture: Texture2D = pizza_picture(state)
	draw_texture_rect(picture, Rect2(corner, picture.get_size() * PIXEL), false)


static func pizza_picture(state: Dictionary) -> Texture2D:
	return PIZZA_PICTURES[PizzaLine.pizza_picture_name(state)]


func draw_machine(machine: String, column: int, lift := 0.0, tint := Color.WHITE) -> void:
	var picture: Texture2D = PICTURES[machine]
	var corner := cell_corner(column) + Vector2(0, CELL - picture.get_height() * PIXEL - lift)
	if lift == 0.0:
		draw_rect(Rect2(cell_corner(column) + Vector2(PIXEL, CELL - PIXEL), Vector2(CELL - 2 * PIXEL, 2 * PIXEL)), SHADOW)
	if machine == "press":
		var drop := roundf(_plate_drop * PRESS_PLATE_DROP) if column == _working_column and lift == 0.0 else 0.0
		draw_texture_rect(PICTURES["press_plate"], Rect2(corner + Vector2(0, (PRESS_PLATE_TOP - PRESS_PLATE_DROP + drop) * PIXEL), PICTURES["press_plate"].get_size() * PIXEL), false, tint)
	draw_texture_rect(picture, Rect2(corner, picture.get_size() * PIXEL), false, tint)


## A máquina que ela segura, por cima do lugar escolhido, e o que a tecla E faz ali.
func draw_held_machine() -> void:
	if line.has_started() or selected_slot < 0:
		return
	if not line.hand.is_empty() and not line.placed.has(selected_slot):
		draw_machine(line.hand[0], selected_slot, HELD_LIFT, Color(1, 1, 1, 0.92))
	draw_slot_prompt("Tirar" if line.placed.has(selected_slot) else ("Colocar aqui" if not line.hand.is_empty() else "Trazer para cá"))


func draw_slot_prompt(prompt_text: String) -> void:
	var center := cell_corner(selected_slot) + Vector2(CELL / 2.0, 0)
	var key_rect := Rect2(center + Vector2(-18, -94 - (HELD_LIFT if not line.hand.is_empty() else 0.0) - 20), Vector2(36, 32))
	key_rect.position.y = maxf(key_rect.position.y, 4.0)
	draw_style_box(GameTheme.flat_box(Color("b49a74"), 8, 0, 0), Rect2(key_rect.position + Vector2(0, 4), key_rect.size))
	draw_style_box(GameTheme.flat_box(Color("fdf3dc"), 8, 0, 0), key_rect)
	draw_string(get_theme_default_font(), key_rect.position + Vector2(0, 24), "E", HORIZONTAL_ALIGNMENT_CENTER, key_rect.size.x, 20, GameTheme.INK)
	draw_outlined_text(prompt_text, key_rect.position + Vector2(-72, 54), 180, 17)
