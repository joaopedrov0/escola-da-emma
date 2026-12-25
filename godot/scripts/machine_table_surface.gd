extends Control
## O tampo da mesa de máquinas: a esteira (`machine_table_belts.gd`), as máquinas (`machine_art.gd`),
## os lugares vazios, os pratos da mesa de provar e a pizza andando, em pixel art (3 px por ponto). Só
## desenha e anima o que está em `pizza_line.gd`; quem manda é o painel (`machine_table_panel.gd`).
## Clicar num lugar é o mesmo que ir até ele e apertar a tecla que aparece ali.

signal place_clicked(cell: Vector2i)
signal place_hovered(cell: Vector2i)
## As teclas ↑ e ↓ desenhadas embaixo do botão de repetir ou do portão.
signal number_clicked(change: int)
signal plate_clicked(cell: Vector2i)

const PizzaState = preload("res://scripts/pizza_state.gd")
const PizzaLine = preload("res://scripts/pizza_line.gd")
const PizzaTasting = preload("res://scripts/pizza_tasting.gd")
const PizzaPicture = preload("res://scripts/pizza_picture.gd")
const MachineArt = preload("res://scripts/machine_art.gd")
const Belts = preload("res://scripts/machine_table_belts.gd")
const TableBox = preload("res://scripts/machine_table_box.gd")
const GameTheme = preload("res://scripts/game_theme.gd")
const KeyHint = preload("res://scripts/key_hint.gd")
const PIXEL := Belts.PIXEL
const CELL := Belts.CELL
const SURFACE_SIZE := Vector2(1164, 342)
const GRID_CORNER := Vector2(6, 48)
const SHADOW := Color(0, 0, 0, 0.18)
const SPLASH := preload("res://art/pizzaria/respingo.png")
const PIZZA_PLACE := Vector2(12, 23)
const DELIVERED_PLACE := Vector2(12, 41)
const DIAL_PLACE := Vector2(60, -10)
## A máquina na mão flutua acima do lugar escolhido.
const HELD_LIFT := 30.0
const PLATE_SIZE := Vector2(180, 88)
const TRAVEL_SECONDS := 0.28
const WORK_SECONDS := 0.2

var line: PizzaLine
var tasting: PizzaTasting
var selected_cell := Vector2i(-1, -1)
## Com a mesa de provar esperando a escolha dela, o prato marcado.
var picking_plate := false
var picked_plate := Vector2i(-1, -1)
var _pizza_place := Vector2.ZERO
var _shown_pizza := {}
var _delivered := false
var _belt_shift := 0.0
var _plate_drop := 0.0
var _working_cell := Vector2i(-1, -1)
var _lights_on := 0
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
	_pizza_place = Vector2(line.pizza_cell)
	_shown_pizza = line.pizza
	_delivered = line.is_finished() and line.steps[-1]["machine"] == "window"
	_plate_drop = 0.0
	_lights_on = 0
	_splash_strength = 0.0
	queue_redraw()


func is_animating() -> bool:
	return _tween != null and _tween.is_valid()


## Um passo: a pizza anda até a máquina, a máquina trabalha (uma luz por vez) e a pizza sai.
func animate_step(step: Dictionary, on_done: Callable, speed := 1.0) -> void:
	_working_cell = step["cell"]
	_tween = create_tween()
	_tween.set_speed_scale(speed)
	add_travel(step["path"])
	for inner_step in maxi(1, step["inner"].size()):
		_tween.tween_method(lower_press_plate, 0.0, 1.0, WORK_SECONDS)
		_tween.tween_callback(change_shown_pizza.bind(step, inner_step))
		_tween.tween_method(lower_press_plate, 1.0, 0.0, WORK_SECONDS)
	if step["exit"] != step["cell"]:
		add_travel([step["cell"], step["exit"]])
	_tween.tween_callback(on_done)


func add_travel(path: Array) -> void:
	for point in range(1, path.size()):
		_tween.tween_method(move_pizza_to, Vector2(path[point - 1]), Vector2(path[point]), TRAVEL_SECONDS)


## Pula para o fim do passo (teste automático).
func finish_animation() -> void:
	if is_animating():
		_tween.custom_step(60.0)
		_tween.kill()


func stop_animation() -> void:
	for running_tween in [_tween, _splash_tween]:
		if running_tween != null:
			running_tween.kill()


func move_pizza_to(place: Vector2) -> void:
	_belt_shift = fposmod(_belt_shift + place.distance_to(_pizza_place) * 32.0, 32.0)
	_pizza_place = place
	queue_redraw()


func lower_press_plate(amount: float) -> void:
	_plate_drop = amount
	queue_redraw()


func change_shown_pizza(step: Dictionary, inner_step: int) -> void:
	_lights_on = inner_step + 1
	_shown_pizza = step["inner"][inner_step]["after"] if inner_step < step["inner"].size() else step["after"]
	_delivered = step["machine"] == "window"
	if step["inner"].size() > 1:
		GameSound.play_sound("paper_fold")
	if _shown_pizza["messy"] and not step["before"]["messy"] and _splash_strength == 0.0:
		_splash_strength = 1.0
		_splash_tween = create_tween()
		_splash_tween.tween_method(fade_splash, 1.0, 0.0, 1.1)
	queue_redraw()


func fade_splash(strength: float) -> void:
	_splash_strength = strength
	queue_redraw()


static func cell_corner(cell: Vector2) -> Vector2:
	return GRID_CORNER + cell * CELL


func _gui_input(event: InputEvent) -> void:
	if line == null or not event is InputEventMouse:
		return
	var is_click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	var plate := plate_at(event.position)
	var change := number_key_at(event.position)
	var cell := place_at(event.position)
	var is_target: bool = plate.x >= 0 or change != 0 or cell.x >= 0
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if is_target else Control.CURSOR_ARROW
	if plate.x >= 0 and is_click:
		plate_clicked.emit(plate)
	elif change != 0 and is_click:
		number_clicked.emit(change)
	elif cell.x >= 0 and is_click:
		place_clicked.emit(cell)
	elif cell.x >= 0:
		place_hovered.emit(cell)


## O lugar que ela pode mudar embaixo do mouse, ou (-1, -1). A máquina é mais alta que o quadrado dela.
func place_at(point: Vector2) -> Vector2i:
	if line.has_started():
		return Vector2i(-1, -1)
	for cell in line.focus_cells():
		var place := Rect2(cell_corner(cell) - Vector2(0, CELL / 2.0), Vector2(CELL, CELL * 1.5))
		if cell.y == PizzaLine.BOX_ROW:
			place = TableBox.slot_rect(cell)
		if place.has_point(point):
			return cell
	return Vector2i(-1, -1)


func plate_at(point: Vector2) -> Vector2i:
	if picking_plate:
		for cell in tasting.recipe:
			if plate_rect(cell).has_point(point):
				return cell
	return Vector2i(-1, -1)


func _draw() -> void:
	Belts.draw_table_top(self, SURFACE_SIZE, GRID_CORNER)
	if line == null:
		return
	Belts.draw_belts(self, line, GRID_CORNER, _belt_shift)
	for cell in line.cells:
		if line.is_slot(cell) and cell.y != PizzaLine.BOX_ROW:
			draw_slot_mark(cell)
	if line.stage.has("gate"):
		TableBox.draw_gate_sign(self, line, GRID_CORNER)
	if line.stage.has("box"):
		TableBox.draw_open_box(self, line, selected_cell, _lights_on if is_animating() and line.machine_at(_working_cell).get("name", "") == "box" else 0)
	if not _delivered:
		PizzaPicture.draw_pizza(self, _shown_pizza, cell_corner(_pizza_place) + PIZZA_PLACE, PIXEL)
	draw_machines()
	if _delivered:
		PizzaPicture.draw_pizza(self, _shown_pizza, cell_corner(_pizza_place) + DELIVERED_PLACE, PIXEL)
	if _splash_strength > 0.0:
		draw_texture_rect(SPLASH, Rect2(cell_corner(_working_cell) + Vector2(-24, 6), SPLASH.get_size() * PIXEL), false, Color(1, 1, 1, _splash_strength))
	if tasting != null:
		for cell in tasting.recipe:
			draw_tasting_plates(cell)
	draw_selected_place()


func draw_machines() -> void:
	var places := line.cells.keys().filter(func(cell): return cell.y != PizzaLine.BOX_ROW and not line.machine_at(cell).is_empty())
	places.sort_custom(func(a, b): return a.y < b.y)
	for cell in places:
		var machine := line.machine_at(cell)
		var is_working: bool = cell == _working_cell and is_animating()
		var corner := cell_corner(cell) - Vector2(0, CELL / 2.0)
		draw_rect(Rect2(cell_corner(cell) + Vector2(PIXEL, CELL - PIXEL), Vector2(CELL - 2 * PIXEL, 2 * PIXEL)), SHADOW)
		MachineArt.draw_machine(self, machine["name"], corner, PIXEL, Color.WHITE, _plate_drop if is_working else 0.0)
		if machine["name"] == "gate":
			MachineArt.draw_gate_card(self, line.gate_question()["picture"], corner, PIXEL)
	for cell in places:
		var machine := line.machine_at(cell)
		if machine["dial"]:
			MachineArt.draw_repeat_dial(self, cell_corner(cell) + DIAL_PLACE, machine["times"], _lights_on if cell == _working_cell and is_animating() else 0, PIXEL)


func draw_slot_mark(cell: Vector2i) -> void:
	if line.placed.has(cell):
		return
	var is_selected := cell == selected_cell and not line.has_started()
	var slot_rect := Rect2(cell_corner(cell), Vector2(CELL, CELL)).grow(-PIXEL)
	draw_dashed_box(slot_rect, is_selected)
	if not line.has_started() and cell != line.pizza_cell and not (is_selected and not line.hand.is_empty()):
		MachineArt.draw_outlined_text(self, "?", slot_rect.position + Vector2(0, 58), slot_rect.size.x, 38)


func draw_dashed_box(box: Rect2, is_selected: bool) -> void:
	var color := GameTheme.GOLD if is_selected else GameTheme.CREAM
	if is_selected:
		draw_rect(box, Color(GameTheme.GOLD, 0.28))
	var corners := [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
	for corner in 4:
		draw_dashed_line(corners[corner], corners[(corner + 1) % 4], color, PIXEL, 12.0)


static func plate_rect(cell: Vector2i) -> Rect2:
	return Rect2(cell_corner(Vector2(cell.x, 2)) + Vector2((CELL - PLATE_SIZE.x) / 2.0, 6), PLATE_SIZE)


## Os dois pratos embaixo de uma máquina: a receita e o que saiu (ou "?", se a pizza não chegou lá).
func draw_tasting_plates(cell: Vector2i) -> void:
	var plate := plate_rect(cell)
	var is_picked := picking_plate and cell == picked_plate
	var plate_style := GameTheme.flat_box(GameTheme.CREAM, 8, 0, 0)
	plate_style.set_border_width_all(4 if is_picked else 2)
	plate_style.border_color = GameTheme.GOLD if is_picked else GameTheme.FOCUS_BROWN
	draw_style_box(plate_style, plate)
	draw_line(plate.position + Vector2(plate.size.x / 2.0, 8), plate.position + Vector2(plate.size.x / 2.0, plate.size.y - 8), GameTheme.PAPER_EDGE, 2.0)
	var font := get_theme_default_font()
	draw_string(font, plate.position + Vector2(0, 22), "receita", HORIZONTAL_ALIGNMENT_CENTER, plate.size.x / 2.0, 18, GameTheme.HEADING_COLOR)
	draw_string(font, plate.position + Vector2(plate.size.x / 2.0, 22), "saiu", HORIZONTAL_ALIGNMENT_CENTER, plate.size.x / 2.0, 18, GameTheme.HEADING_COLOR)
	PizzaPicture.draw_pizza(self, tasting.recipe[cell], plate.position + Vector2(9, 22), PIXEL)
	if line.pizza_after_cell.has(cell):
		PizzaPicture.draw_pizza(self, line.pizza_after_cell[cell], plate.position + Vector2(plate.size.x / 2.0 + 9, 22), PIXEL)
	else:
		draw_string(font, plate.position + Vector2(plate.size.x / 2.0, 66), "?", HORIZONTAL_ALIGNMENT_CENTER, plate.size.x / 2.0, 34, GameTheme.PAPER_EDGE)


## A máquina que ela segura, por cima do lugar escolhido, e as teclas que valem ali.
func draw_selected_place() -> void:
	if line.has_started() or selected_cell.x < 0 or selected_cell.y == PizzaLine.BOX_ROW:
		return
	var is_top_row := selected_cell.y == 0
	var shows_held := line.is_slot(selected_cell) and not line.placed.has(selected_cell) and not line.hand.is_empty()
	var lift := 0.0 if is_top_row else HELD_LIFT
	if shows_held:
		MachineArt.draw_machine(self, line.hand[line.held]["name"], cell_corner(selected_cell) - Vector2(0, CELL / 2.0 + lift), PIXEL, Color(1, 1, 1, 0.92))
	elif not line.is_slot(selected_cell):
		draw_dashed_box(Rect2(cell_corner(selected_cell), Vector2(CELL, CELL)).grow(-PIXEL), true)
	var action := line.slot_action(selected_cell)
	if action != "":
		draw_place_key(action, lift if shows_held else 0.0, is_top_row)
	if has_number_keys():
		draw_number_keys()


func draw_place_key(action: String, lift: float, below: bool) -> void:
	var center := cell_corner(selected_cell) + Vector2(CELL / 2.0, 0)
	var key_top := center.y + CELL + 4.0 if below else maxf(4.0, center.y - 114.0 - lift)
	KeyHint.draw_key_cap(self, Rect2(center.x - 15, key_top, 30, 30))
	draw_string(get_theme_default_font(), Vector2(center.x - 15, key_top + 22), "E", HORIZONTAL_ALIGNMENT_CENTER, 30, 17, KeyHint.KEY_MARK)
	MachineArt.draw_outlined_text(self, action, Vector2(center.x - 90, key_top + 53), 180, 18)


func has_number_keys() -> bool:
	return line.is_gate_with_choice(selected_cell) or line.machine_at(selected_cell).get("dial", false)


func number_key_rect(change: int) -> Rect2:
	var center := cell_corner(selected_cell) + Vector2(CELL / 2.0, CELL + 12)
	return Rect2(center + Vector2(-34 if change < 0 else 4, 0), Vector2(30, 30))


func number_key_at(point: Vector2) -> int:
	if line.has_started() or selected_cell.x < 0 or selected_cell.y == PizzaLine.BOX_ROW or not has_number_keys():
		return 0
	for change in [-1, 1]:
		if number_key_rect(change).grow(4).has_point(point):
			return change
	return 0


func draw_number_keys() -> void:
	for change in [-1, 1]:
		var key_rect := number_key_rect(change)
		KeyHint.draw_key_cap(self, key_rect)
		KeyHint.draw_key_arrow(self, key_rect.get_center(), Vector2.DOWN if change < 0 else Vector2.UP)
	var caption := "trocar a pergunta" if line.is_gate_with_choice(selected_cell) else "mudar o número"
	MachineArt.draw_outlined_text(self, caption, number_key_rect(-1).position + Vector2(-66, 54), 200, 18)
