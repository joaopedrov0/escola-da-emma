extends RefCounted
## As duas legendas desenhadas no tampo da mesa de máquinas: a caixa de receitas aberta, com os lugares
## de dentro dela, entre as duas esteiras; e a placa do portão, com a pergunta e para onde vai cada
## resposta. Os lugares da caixa são escolhidos e clicados como os da esteira.

const GameTheme = preload("res://scripts/game_theme.gd")
const KeyHint = preload("res://scripts/key_hint.gd")
const MachineArt = preload("res://scripts/machine_art.gd")
const PizzaLine = preload("res://scripts/pizza_line.gd")
const CELL := 96.0
## A caixa aberta fica na linha do meio, longe das colunas com máquinas altas na esteira de baixo.
const BOX_RECT := Rect2(300, 148, 468, 88)
const SLOTS_LEFT := 90.0
const SLOT_SIZE := Vector2(72, 80)
const SLOT_STEP := 86.0
const MINI_PIXEL := 1.5
const BOX_COLOR := Color("55397d")
const BOX_EDGE := Color("a78bd0")
const SLOT_COLOR := Color("7a5aa6")
const SIGN_SIZE := Vector2(180, 84)
const ARROW_TURNS := {">": 0.0, "v": PI / 2.0, "<": PI, "^": -PI / 2.0}


static func slot_rect(cell: Vector2i) -> Rect2:
	return Rect2(BOX_RECT.position + Vector2(SLOTS_LEFT + cell.x * SLOT_STEP, 4), SLOT_SIZE)


## `lit` é quantas máquinas de dentro já trabalharam neste passo.
static func draw_open_box(canvas: CanvasItem, line: PizzaLine, selected_cell: Vector2i, lit: int) -> void:
	var font := canvas.get_theme_default_font() as Font
	var box_style := GameTheme.flat_box(BOX_COLOR, 10, 0, 0)
	box_style.set_border_width_all(3)
	box_style.border_color = BOX_EDGE
	canvas.draw_style_box(box_style, BOX_RECT)
	canvas.draw_multiline_string(font, BOX_RECT.position + Vector2(12, 38), "Dentro\nda caixa", HORIZONTAL_ALIGNMENT_LEFT, 80, 18, -1, GameTheme.CREAM)
	var worked := 0
	for column in line.stage["box"]["size"]:
		var cell := Vector2i(column, PizzaLine.BOX_ROW)
		var is_filled: bool = line.placed.has(cell)
		worked += 1 if is_filled else 0
		draw_box_slot(canvas, line, cell, cell == selected_cell and not line.has_started(), is_filled and worked <= lit)
		if column > 0:
			var tip := Vector2(slot_rect(cell).position.x - 3, BOX_RECT.get_center().y)
			canvas.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-8, -7), tip + Vector2(-8, 7)]), GameTheme.CREAM)
	if selected_cell.y == PizzaLine.BOX_ROW and not line.has_started():
		draw_box_key(canvas, line.slot_action(selected_cell))


static func draw_box_slot(canvas: CanvasItem, line: PizzaLine, cell: Vector2i, is_selected: bool, is_lit: bool) -> void:
	var place := slot_rect(cell)
	var slot_style := GameTheme.flat_box(GameTheme.CREAM if is_lit else SLOT_COLOR, 6, 0, 0)
	slot_style.set_border_width_all(4 if is_selected or is_lit else 2)
	slot_style.border_color = GameTheme.GOLD if is_selected or is_lit else BOX_EDGE
	canvas.draw_style_box(slot_style, place)
	var machine_corner := place.position + Vector2(12, 4)
	if line.placed.has(cell):
		MachineArt.draw_machine(canvas, line.placed[cell]["name"], machine_corner, MINI_PIXEL)
	elif is_selected and not line.hand.is_empty():
		MachineArt.draw_machine(canvas, line.hand[line.held]["name"], machine_corner, MINI_PIXEL, Color(1, 1, 1, 0.6))
	else:
		MachineArt.draw_outlined_text(canvas, "?", place.position + Vector2(0, 52), place.size.x, 32)


static func draw_box_key(canvas: CanvasItem, action: String) -> void:
	if action == "":
		return
	var key_rect := Rect2(BOX_RECT.end.x - 76, BOX_RECT.position.y + 12, 30, 30)
	KeyHint.draw_key_cap(canvas, key_rect)
	canvas.draw_string(canvas.get_theme_default_font(), key_rect.position + Vector2(0, 22), "E", HORIZONTAL_ALIGNMENT_CENTER, 30, 17, KeyHint.KEY_MARK)
	MachineArt.draw_outlined_text(canvas, action.get_slice(" ", 0), Vector2(BOX_RECT.end.x - 111, BOX_RECT.end.y - 14), 100, 18)


## A placa do portão. A última resposta dele fica em destaque.
static func draw_gate_sign(canvas: CanvasItem, line: PizzaLine, grid_corner: Vector2) -> void:
	var gate: Dictionary = line.stage["gate"]
	var place := Rect2(grid_corner + gate["sign"] * CELL + Vector2(4, 6), SIGN_SIZE)
	var sign_style := GameTheme.flat_box(GameTheme.CREAM, 8, 0, 0)
	sign_style.set_border_width_all(3)
	sign_style.border_color = GameTheme.FOCUS_BROWN
	canvas.draw_style_box(sign_style, place)
	canvas.draw_string(canvas.get_theme_default_font(), place.position + Vector2(0, 30), line.gate_question()["text"], HORIZONTAL_ALIGNMENT_CENTER, place.size.x, 20, GameTheme.INK)
	var last_answer: Variant = line.steps[-1].get("answer") if line.has_started() else null
	draw_answer(canvas, "sim", gate["yes"], Rect2(place.position + Vector2(8, 42), Vector2(80, 32)), last_answer == true)
	draw_answer(canvas, "não", gate["no"], Rect2(place.position + Vector2(92, 42), Vector2(80, 32)), last_answer == false)


static func draw_answer(canvas: CanvasItem, answer: String, exit_word: String, place: Rect2, is_given: bool) -> void:
	if is_given:
		canvas.draw_style_box(GameTheme.flat_box(GameTheme.GOLD, 6, 0, 0), place)
	canvas.draw_string(canvas.get_theme_default_font(), place.position + Vector2(8, 23), answer, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, GameTheme.INK)
	var center := place.position + Vector2(61, 17)
	var arrow := PackedVector2Array()
	for point in [Vector2(9, 0), Vector2(-6, -9), Vector2(-6, 9)]:
		arrow.append(center + point.rotated(ARROW_TURNS[exit_word]))
	canvas.draw_colored_polygon(arrow, GameTheme.HEADING_COLOR)
