extends Node2D
## Móveis e enfeites da casa: plantas, quadros, castiçais e a mesa da biblioteca com a arte da Kenney
## (`PixelSheet.INDOORS`), e tapetes desenhados aqui na mesma paleta (a folha não tem tapetes). Fica entre o chão e os objetos que a Emma usa.
## Posições em tiles (canto de cima à esquerda); "solid" faz a Emma desviar.

const PixelSheet = preload("res://scripts/pixel_sheet.gd")
const TILE := PixelSheet.CELL * PixelSheet.PIXEL
const ORANGE_RUG := [Color("c66527"), Color("9c4a1b")]
const GREEN_RUG := [Color("4ba86d"), Color("357a4e")]
const RUG_LINE_COLOR := Color("e6dabf")
const TALL_PLANT := Vector2i(16, 0)
const LEAFY_PLANT := Vector2i(17, 0)

## Tapetes: cor do meio e da borda, canto em tiles e tamanho em tiles.
const RUGS := [
	{"colors": ORANGE_RUG, "at": Vector2i(11, 9), "size": Vector2i(3, 6)},
	{"colors": GREEN_RUG, "at": Vector2i(10, 3), "size": Vector2i(5, 3)},
	{"colors": GREEN_RUG, "at": Vector2i(2, 3), "size": Vector2i(5, 4)},
	{"colors": ORANGE_RUG, "at": Vector2i(18, 2), "size": Vector2i(5, 4)},
]

## Peças de uma ou mais linhas: `rows` é uma lista de linhas de células.
const PIECES := [
	{"rows": [[TALL_PLANT]], "at": Vector2(14, 15), "solid": true},
	{"rows": [[LEAFY_PLANT]], "at": Vector2(10, 9), "solid": true},
	{"rows": [[Vector2i(19, 4)], [Vector2i(19, 5)]], "at": Vector2(9, 1), "solid": true},
	{"rows": [[Vector2i(19, 4)], [Vector2i(19, 5)]], "at": Vector2(15, 1), "solid": true},
	{"rows": [[Vector2i(16, 10), Vector2i(17, 10), Vector2i(18, 10)]], "at": Vector2(3, 4), "solid": true},
	{"rows": [[Vector2i(1, 2)]], "at": Vector2(4, 5), "solid": false},
	{"rows": [[TALL_PLANT]], "at": Vector2(1, 1), "solid": true},
	{"rows": [[LEAFY_PLANT]], "at": Vector2(7, 7), "solid": true},
	{"rows": [[Vector2i(19, 13)]], "at": Vector2(18, 0), "solid": false},
	{"rows": [[Vector2i(19, 14)]], "at": Vector2(22, 0), "solid": false},
	{"rows": [[TALL_PLANT]], "at": Vector2(23, 7), "solid": true},
	{"rows": [[LEAFY_PLANT]], "at": Vector2(17, 7), "solid": true},
]
## Quanto da peça sólida a Emma não atravessa (as bordas da arte são transparentes).
const SOLID_INSET := 6.0


## Os tapetes e os móveis deste cômodo; a pizzaria (`pizzeria_decor.gd`) usa os dela.
func room_rugs() -> Array:
	return RUGS


func room_pieces() -> Array:
	return PIECES


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_solid_pieces()


func add_solid_pieces() -> void:
	var furniture := StaticBody2D.new()
	furniture.name = "Moveis"
	add_child(furniture)
	for piece in room_pieces():
		if not piece["solid"]:
			continue
		var piece_rect := piece_rect_in_pixels(piece).grow(-SOLID_INSET)
		var piece_shape := CollisionShape2D.new()
		var piece_box := RectangleShape2D.new()
		piece_box.size = piece_rect.size
		piece_shape.shape = piece_box
		piece_shape.position = piece_rect.get_center()
		furniture.add_child(piece_shape)


static func piece_rect_in_pixels(piece: Dictionary) -> Rect2:
	var rows: Array = piece["rows"]
	var first_row: Array = rows[0]
	return Rect2(piece["at"] * TILE, Vector2(first_row.size(), rows.size()) * TILE)


func _draw() -> void:
	for rug in room_rugs():
		draw_rug(rug)
	for piece in room_pieces():
		var rows: Array = piece["rows"]
		for row_index in rows.size():
			PixelSheet.draw_cell_row(self, PixelSheet.INDOORS, rows[row_index], (piece["at"] + Vector2(0, row_index)) * TILE, TILE)


## Tapete com borda escura, uma linha clara por dentro e franjas nas pontas de cima e de baixo.
func draw_rug(rug: Dictionary) -> void:
	var rug_rect := Rect2(Vector2(rug["at"]) * TILE, Vector2(rug["size"]) * TILE).grow(-PixelSheet.PIXEL * 2)
	var colors: Array = rug["colors"]
	var pixel := float(PixelSheet.PIXEL)
	draw_rect(rug_rect, colors[1])
	draw_rect(rug_rect.grow(-pixel), colors[0])
	draw_rect(rug_rect.grow(-pixel * 3), RUG_LINE_COLOR, false, pixel)
	draw_rect(rug_rect.grow(-pixel * 5), colors[1], false, pixel)
	var fringe_x := rug_rect.position.x + pixel
	while fringe_x < rug_rect.end.x - pixel:
		draw_rect(Rect2(fringe_x, rug_rect.position.y - pixel * 2, pixel, pixel * 2), RUG_LINE_COLOR)
		draw_rect(Rect2(fringe_x, rug_rect.end.y, pixel, pixel * 2), RUG_LINE_COLOR)
		fringe_x += pixel * 2
