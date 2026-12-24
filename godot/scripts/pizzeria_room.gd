extends "res://scripts/house_layout.gd"
## A sala da pizzaria do Diego: a cozinha de ladrilhos em cima e o salão de tábuas embaixo, com a porta
## de volta para casa. Cabe inteira na tela. Mesmas paredes, porta e colisão da casa (`house_layout.gd`).

## 'K' cozinha, 'E' salão (as tábuas da entrada), 'F' porta de volta, '#' parede.
const PIZZERIA_MAP := [
	"#################",
	"#KKKKKKKKKKKKKKK#",
	"#KKKKKKKKKKKKKKK#",
	"#KKKKKKKKKKKKKKK#",
	"#KKKKKKKKKKKKKKK#",
	"#KKKKKKKKKKKKKKK#",
	"#KKKKKKKKKKKKKKK#",
	"#####LLLLLLL#####",
	"    #LLLLLLL#    ",
	"    #LLLLLLL#    ",
	"    ####F####    ",
]
const PIZZERIA_NAME_LABELS := [["Pizzaria do Diego", Vector2(8.5, 6.62)]]
const KITCHEN_TILE_LETTER := "K"
## Ladrilhos de 8 x 8 pontos, claro e escuro: a cor e o rejunte.
const KITCHEN_TILES := [[Color("d3a27c"), Color("c08e69")], [Color("e6d3b0"), Color("d6c19b")]]
const KITCHEN_TILE_SIZE := 8


func room_map() -> Array:
	return PIZZERIA_MAP


func room_name_labels() -> Array:
	return PIZZERIA_NAME_LABELS


static func room_size_in_pixels() -> Vector2:
	var first_row: String = PIZZERIA_MAP[0]
	return Vector2(first_row.length(), PIZZERIA_MAP.size()) * TILE


func is_floor_at(column_index: int, row_index: int) -> bool:
	if super(column_index, row_index):
		return true
	return row_index >= 0 and row_index < PIZZERIA_MAP.size() and column_index >= 0 and column_index < PIZZERIA_MAP[row_index].length() and PIZZERIA_MAP[row_index][column_index] == KITCHEN_TILE_LETTER


func draw_house_tile(tile_letter: String, column_index: int, row_index: int) -> void:
	if tile_letter == KITCHEN_TILE_LETTER:
		draw_kitchen_floor_tile(Vector2(column_index, row_index) * TILE)
	else:
		super(tile_letter, column_index, row_index)


func draw_kitchen_floor_tile(tile_origin: Vector2) -> void:
	for tile_row in 2:
		for tile_column in 2:
			var tile_colors: Array = KITCHEN_TILES[(tile_row + tile_column) % 2]
			var corner := Vector2i(tile_column, tile_row) * KITCHEN_TILE_SIZE
			draw_art_pixels(tile_origin, Rect2i(corner, Vector2i.ONE * KITCHEN_TILE_SIZE), tile_colors[0])
			draw_art_pixels(tile_origin, Rect2i(corner + Vector2i(0, 7), Vector2i(8, 1)), tile_colors[1])
			draw_art_pixels(tile_origin, Rect2i(corner + Vector2i(7, 0), Vector2i(1, 8)), tile_colors[1])
