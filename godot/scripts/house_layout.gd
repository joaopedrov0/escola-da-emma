extends Node2D
## Casa em T desenhada a partir de um mapa de letras, em pixel art, com paredes sólidas.
## Entrada embaixo, com a oficina ao lado; o hall do mural em cima; biblioteca à esquerda; sala de escrita
## à direita.

const PixelSheet = preload("res://scripts/pixel_sheet.gd")
const TILE := PixelSheet.CELL * PixelSheet.PIXEL

## '#' parede, 'F' porta da frente (sólida), ' ' fora da casa.
## 'E' entrada, 'H' hall do mural, 'L' biblioteca, 'W' sala de escrita, 'O' oficina, 'D' vão de porta.
const HOUSE_MAP := [
	"#########################",
	"#LLLLLLL#HHHHHHH#WWWWWWW#",
	"#LLLLLLL#HHHHHHH#WWWWWWW#",
	"#LLLLLLL#HHHHHHH#WWWWWWW#",
	"#LLLLLLLDHHHHHHHDWWWWWWW#",
	"#LLLLLLLDHHHHHHHDWWWWWWW#",
	"#LLLLLLL#HHHHHHH#WWWWWWW#",
	"#LLLLLLL#HHHHHHH#WWWWWWW#",
	"##########EEEEE##########",
	"         #EEEEE#OOOOOOOO#",
	"         #EEEEE#OOOOOOOO#",
	"         #EEEEE#OOOOOOOO#",
	"         #EEEEE#OOOOOOOO#",
	"         #EEEEEDOOOOOOOO#",
	"         #EEEEEDOOOOOOOO#",
	"         #EEEEE#OOOOOOOO#",
	"         ###F############",
]

## Assoalho de tábuas em pixel art (cada pixel da arte vale `PIXEL` px): cor da tábua e da junta.
const FLOOR_WOOD := {
	"E": [Color("a8754a"), Color("7d5235")],
	"H": [Color("c9965f"), Color("9a6c43")],
	"L": [Color("b98a58"), Color("8c6240")],
	"W": [Color("c19a6b"), Color("94704b")],
	"O": [Color("b8895c"), Color("8b6442")],
	"D": [Color("b07f50"), Color("84593a")],
}
const PLANK_HEIGHT := 4
const WALL_FACE_COLOR := Color("6b4a35")
const WALL_JOINT_COLOR := Color("553a29")
const WALL_TOP_COLOR := Color("8f6a4c")
## Topo das paredes vistas de cima (as laterais e as de fora): liso, com a borda clara junto do chão.
const WALL_CAP_COLOR := Color("4e3526")
const WALL_CAP_GRAIN := Color("46301f")
const FRONT_DOOR_COLOR := Color("8b5a2b")
const FRONT_DOOR_DARK := Color("5e3a1c")
const DOOR_KNOB_COLOR := Color("e9c46a")
## Escuro o bastante para ler sobre o assoalho (contraste de pelo menos 3:1 na tábua mais escura).
const ROOM_NAME_COLOR := Color(0.16, 0.1, 0.05, 0.85)

## Nome de cada cômodo escrito no chão, na posição em tiles.
const ROOM_NAME_LABELS := [
	["Biblioteca", Vector2(4.5, 7.6)],
	["Sala de Escrita", Vector2(20.5, 7.6)],
	["Entrada", Vector2(12.5, 11.0)],
	["Oficina", Vector2(18.0, 15.6)],
]


## O mapa e os nomes deste cômodo; a pizzaria (`pizzeria_room.gd`) usa os dela.
func room_map() -> Array:
	return HOUSE_MAP


func room_name_labels() -> Array:
	return ROOM_NAME_LABELS


static func house_size_in_pixels() -> Vector2:
	var first_row: String = HOUSE_MAP[0]
	return Vector2(first_row.length(), HOUSE_MAP.size()) * TILE


static func is_solid_house_tile(tile_letter: String) -> bool:
	return tile_letter == "#" or tile_letter == "F"


func _ready() -> void:
	build_house_walls()


func build_house_walls() -> void:
	var walls := StaticBody2D.new()
	walls.name = "Paredes"
	add_child(walls)
	for row_index in room_map().size():
		var row: String = room_map()[row_index]
		for column_index in row.length():
			if is_solid_house_tile(row[column_index]):
				var wall_shape := CollisionShape2D.new()
				var wall_rect := RectangleShape2D.new()
				wall_rect.size = Vector2(TILE, TILE)
				wall_shape.shape = wall_rect
				wall_shape.position = (Vector2(column_index, row_index) + Vector2(0.5, 0.5)) * TILE
				walls.add_child(wall_shape)


func _draw() -> void:
	for row_index in room_map().size():
		var row: String = room_map()[row_index]
		for column_index in row.length():
			draw_house_tile(row[column_index], column_index, row_index)
	draw_room_name_labels()


func draw_house_tile(tile_letter: String, column_index: int, row_index: int) -> void:
	var tile_origin := Vector2(column_index, row_index) * TILE
	if FLOOR_WOOD.has(tile_letter):
		draw_plank_floor_tile(tile_origin, FLOOR_WOOD[tile_letter], column_index, row_index)
	elif tile_letter == "#" and is_floor_at(column_index, row_index + 1):
		draw_brick_wall_tile(tile_origin, row_index)
	elif tile_letter == "#":
		draw_wall_cap_tile(tile_origin, column_index, row_index)
	elif tile_letter == "F":
		draw_front_door_tile(tile_origin)


## Pinta um retângulo em pixels da arte (16 x 16 por tile), alinhado à grade.
func draw_art_pixels(tile_origin: Vector2, art_rect: Rect2i, color: Color) -> void:
	draw_rect(Rect2(tile_origin + Vector2(art_rect.position) * PixelSheet.PIXEL, Vector2(art_rect.size) * PixelSheet.PIXEL), color)


## Quatro tábuas por tile, com a emenda de cada uma num lugar diferente.
func draw_plank_floor_tile(tile_origin: Vector2, wood: Array, column_index: int, row_index: int) -> void:
	draw_rect(Rect2(tile_origin, Vector2(TILE, TILE)), wood[0])
	for plank_index in PixelSheet.CELL / PLANK_HEIGHT:
		var plank_top := plank_index * PLANK_HEIGHT
		draw_art_pixels(tile_origin, Rect2i(0, plank_top + PLANK_HEIGHT - 1, PixelSheet.CELL, 1), wood[1])
		var seam_x := (plank_index * 5 + row_index * 7 + column_index * 3) % PixelSheet.CELL
		draw_art_pixels(tile_origin, Rect2i(seam_x, plank_top, 1, PLANK_HEIGHT - 1), wood[1])


## Parede de tijolos vista de frente, com a borda de cima mais clara.
func draw_brick_wall_tile(tile_origin: Vector2, row_index: int) -> void:
	draw_rect(Rect2(tile_origin, Vector2(TILE, TILE)), WALL_FACE_COLOR)
	draw_art_pixels(tile_origin, Rect2i(0, 0, PixelSheet.CELL, 3), WALL_TOP_COLOR)
	for brick_row in range(1, 4):
		var row_top := brick_row * 4 + 3
		draw_art_pixels(tile_origin, Rect2i(0, row_top - 1, PixelSheet.CELL, 1), WALL_JOINT_COLOR)
		var joint_x := 4 if (brick_row + row_index) % 2 == 0 else 12
		draw_art_pixels(tile_origin, Rect2i(joint_x, row_top - 4, 1, 3), WALL_JOINT_COLOR)


func is_floor_at(column_index: int, row_index: int) -> bool:
	if row_index < 0 or row_index >= room_map().size():
		return false
	var row: String = room_map()[row_index]
	return column_index >= 0 and column_index < row.length() and FLOOR_WOOD.has(row[column_index])


## Parede vista de cima: só a frente das paredes com chão embaixo mostra os tijolos. As outras
## (as laterais dos cômodos e as de fora) mostram o topo liso, sem as faixas que os tijolos de
## frente faziam quando empilhados. A borda que encosta no chão fica mais clara.
func draw_wall_cap_tile(tile_origin: Vector2, column_index: int, row_index: int) -> void:
	draw_rect(Rect2(tile_origin, Vector2(TILE, TILE)), WALL_CAP_COLOR)
	for grain_x in [5, 11]:
		draw_art_pixels(tile_origin, Rect2i(grain_x, 0, 1, PixelSheet.CELL), WALL_CAP_GRAIN)
	if is_floor_at(column_index - 1, row_index):
		draw_art_pixels(tile_origin, Rect2i(0, 0, 2, PixelSheet.CELL), WALL_TOP_COLOR)
	if is_floor_at(column_index + 1, row_index):
		draw_art_pixels(tile_origin, Rect2i(PixelSheet.CELL - 2, 0, 2, PixelSheet.CELL), WALL_TOP_COLOR)
	if is_floor_at(column_index, row_index - 1):
		draw_art_pixels(tile_origin, Rect2i(0, 0, PixelSheet.CELL, 2), WALL_TOP_COLOR)


func draw_front_door_tile(tile_origin: Vector2) -> void:
	draw_brick_wall_tile(tile_origin, 0)
	draw_art_pixels(tile_origin, Rect2i(2, 1, 12, 15), FRONT_DOOR_DARK)
	draw_art_pixels(tile_origin, Rect2i(3, 2, 10, 14), FRONT_DOOR_COLOR)
	draw_art_pixels(tile_origin, Rect2i(7, 2, 1, 14), FRONT_DOOR_DARK)
	draw_art_pixels(tile_origin, Rect2i(10, 9, 2, 2), DOOR_KNOB_COLOR)


func draw_room_name_labels() -> void:
	var label_font := ThemeDB.fallback_font
	for room_label in room_name_labels():
		var room_name: String = room_label[0]
		var label_center: Vector2 = room_label[1] * TILE
		draw_string(label_font, label_center - Vector2(160, 0), room_name,
			HORIZONTAL_ALIGNMENT_CENTER, 320, 24, ROOM_NAME_COLOR)
