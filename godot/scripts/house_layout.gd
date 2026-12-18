extends Node2D
## Casa em T desenhada a partir de um mapa de letras, com paredes sólidas.
## Entrada embaixo; o hall do mural em cima; biblioteca à esquerda; sala de escrita à direita.

const TILE := 48

## '#' parede, 'F' porta da frente (sólida), ' ' fora da casa.
## 'E' entrada, 'H' hall do mural, 'L' biblioteca, 'W' sala de escrita, 'D' vão de porta.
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
	"         #EEEEE#         ",
	"         #EEEEE#         ",
	"         #EEEEE#         ",
	"         #EEEEE#         ",
	"         #EEEEE#         ",
	"         #EEEEE#         ",
	"         #EEEEE#         ",
	"         ###F###         ",
]

const FLOOR_COLORS := {
	"E": Color("c9a27e"),
	"H": Color("d8c3a5"),
	"L": Color("a7c4a0"),
	"W": Color("b7c7e0"),
	"D": Color("bfa98a"),
}
const WALL_COLOR := Color("5b4636")
const WALL_TOP_COLOR := Color("7a5f48")
const FRONT_DOOR_COLOR := Color("8b5a2b")
const ROOM_NAME_COLOR := Color(0.2, 0.13, 0.08, 0.45)

## Nome de cada cômodo escrito no chão, na posição em tiles.
const ROOM_NAME_LABELS := [
	["Biblioteca", Vector2(4.5, 7.6)],
	["Sala de Escrita", Vector2(20.5, 7.6)],
	["Entrada", Vector2(12.5, 11.0)],
]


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
	for row_index in HOUSE_MAP.size():
		var row: String = HOUSE_MAP[row_index]
		for column_index in row.length():
			if is_solid_house_tile(row[column_index]):
				var wall_shape := CollisionShape2D.new()
				var wall_rect := RectangleShape2D.new()
				wall_rect.size = Vector2(TILE, TILE)
				wall_shape.shape = wall_rect
				wall_shape.position = (Vector2(column_index, row_index) + Vector2(0.5, 0.5)) * TILE
				walls.add_child(wall_shape)


func _draw() -> void:
	for row_index in HOUSE_MAP.size():
		var row: String = HOUSE_MAP[row_index]
		for column_index in row.length():
			draw_house_tile(row[column_index], column_index, row_index)
	draw_room_name_labels()


func draw_house_tile(tile_letter: String, column_index: int, row_index: int) -> void:
	var tile_rect := Rect2(Vector2(column_index, row_index) * TILE, Vector2(TILE, TILE))
	if FLOOR_COLORS.has(tile_letter):
		var floor_color: Color = FLOOR_COLORS[tile_letter]
		if (column_index + row_index) % 2 == 1:
			floor_color = floor_color.darkened(0.05)
		draw_rect(tile_rect, floor_color)
	elif tile_letter == "#":
		draw_rect(tile_rect, WALL_COLOR)
		draw_rect(Rect2(tile_rect.position, Vector2(TILE, TILE * 0.35)), WALL_TOP_COLOR)
	elif tile_letter == "F":
		draw_rect(tile_rect, WALL_COLOR)
		draw_rect(tile_rect.grow(-6), FRONT_DOOR_COLOR)


func draw_room_name_labels() -> void:
	var label_font := ThemeDB.fallback_font
	for room_label in ROOM_NAME_LABELS:
		var room_name: String = room_label[0]
		var label_center: Vector2 = room_label[1] * TILE
		draw_string(label_font, label_center - Vector2(160, 0), room_name,
			HORIZONTAL_ALIGNMENT_CENTER, 320, 24, ROOM_NAME_COLOR)
