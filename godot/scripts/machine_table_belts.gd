extends RefCounted
## O tampo de madeira e a esteira da mesa de máquinas: trechos retos com a seta que anda e, onde o
## caminho vira, sobe ou se encontra, os cantos de `esteira-cantos.png`.

const PixelSheet = preload("res://scripts/pixel_sheet.gd")
const PizzaLine = preload("res://scripts/pizza_line.gd")
const PIXEL := PixelSheet.PIXEL
const CELL := 32 * PIXEL
const BELT := preload("res://art/pizzaria/esteira.png")
const BELT_MARKS := preload("res://art/pizzaria/esteira-riscos.png")
const BELT_JUNCTIONS := preload("res://art/pizzaria/esteira-cantos.png")
const BELT_MARKS_TOP := 12
const SIDE_BITS := {Vector2i.LEFT: 1, Vector2i.RIGHT: 2, Vector2i.UP: 4, Vector2i.DOWN: 8}
const STRAIGHT := 3
const GRID_ROWS := 3
const TOP_COLOR := Color("c8a27c")
const TOP_EDGE := Color("8a5c38")
const TOP_LIGHT := Color("ddbd96")
const TOP_GRAIN := Color("bb946d")
const GRID_MARK := Color("a87f5a")


static func draw_table_top(canvas: CanvasItem, table_size: Vector2, grid_corner: Vector2) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, table_size), TOP_EDGE)
	canvas.draw_rect(Rect2(Vector2.ZERO, table_size).grow(-PIXEL), TOP_COLOR)
	for grain in range(1, 8):
		canvas.draw_rect(Rect2(PIXEL, roundf(grain * table_size.y / 8.0), table_size.x - 2 * PIXEL, PIXEL), TOP_GRAIN)
	canvas.draw_rect(Rect2(PIXEL, PIXEL, table_size.x - 2 * PIXEL, PIXEL), TOP_LIGHT)
	for row in GRID_ROWS + 1:
		for column in int(table_size.x / CELL) + 1:
			var mark := grid_corner + Vector2(column, row) * CELL
			canvas.draw_rect(Rect2(mark - Vector2(4.5, 1.5), Vector2(9, 3)), GRID_MARK)
			canvas.draw_rect(Rect2(mark - Vector2(1.5, 4.5), Vector2(3, 9)), GRID_MARK)


## Todos os quadrados com esteira: os retos primeiro, os cantos por cima.
static func draw_belts(canvas: CanvasItem, line: PizzaLine, grid_corner: Vector2, belt_shift: float) -> void:
	var openings := belt_openings(line)
	for cell in openings:
		if line.cells.get(cell, "") in ["crate", "window"]:
			continue
		var corner: Vector2 = grid_corner + Vector2(cell) * CELL
		if openings[cell] == STRAIGHT:
			draw_straight_belt(canvas, corner, belt_shift, line.cells[cell].begins_with("<"))
		else:
			canvas.draw_texture_rect_region(BELT_JUNCTIONS, Rect2(corner, Vector2(CELL, CELL)), Rect2(openings[cell] * 32, 0, 32, 32))


## Quadrado → soma dos lados abertos (`SIDE_BITS`), contando de onde a esteira chega e para onde vai.
static func belt_openings(line: PizzaLine) -> Dictionary:
	var openings := {}
	for cell in line.cells:
		if cell.y == PizzaLine.BOX_ROW or line.cells[cell] == "window":
			continue
		for direction in belt_exits(line, cell):
			if line.cells.has(cell + direction):
				openings[cell] = openings.get(cell, 0) | SIDE_BITS[direction]
				openings[cell + direction] = openings.get(cell + direction, 0) | SIDE_BITS[-direction]
	return openings


static func belt_exits(line: PizzaLine, cell: Vector2i) -> Array:
	var word: String = line.cells[cell]
	if word == "gate":
		return [PizzaLine.BELT_TURNS[line.stage["gate"]["yes"]], PizzaLine.BELT_TURNS[line.stage["gate"]["no"]]]
	var exits := [PizzaLine.BELT_TURNS.get(word.left(1), Vector2i.RIGHT)]
	if line.machine_at(cell).get("name", "") == "chute":
		exits.append(Vector2i.DOWN)
	return exits


## A borracha e, por cima, os riscos e a seta, que andam junto com a pizza.
static func draw_straight_belt(canvas: CanvasItem, corner: Vector2, belt_shift: float, goes_left: bool) -> void:
	canvas.draw_texture_rect(BELT, Rect2(corner, Vector2(CELL, CELL)), false)
	var shift := floorf(belt_shift)
	var marks_corner := corner + Vector2(0, BELT_MARKS_TOP * PIXEL)
	for part in [[shift, 0.0, 32.0 - shift], [0.0, 32.0 - shift, shift]]:
		if part[2] <= 0.0:
			continue
		var place := Rect2(marks_corner + Vector2(part[0] * PIXEL, 0), Vector2(part[2], 14) * PIXEL)
		var source := Rect2(part[1], 0, part[2], 14)
		if goes_left:
			place = Rect2(marks_corner + Vector2((32.0 - part[0] - part[2]) * PIXEL, 0), Vector2(-part[2], 14) * PIXEL)
		canvas.draw_texture_rect_region(BELT_MARKS, place, source)
