extends "res://scripts/house_decor.gd"
## Os móveis da pizzaria: o forno, o varal de pedidos, as caixas e o capacho (`art/pizzaria/`), e a pia,
## o balcão, as mesinhas e as plantas com a arte da Kenney. A mesa de máquinas e a campainha, que ela
## usa, são objetos (`pizzeria_visit.gd`).

const PIZZERIA_PIECES := [
	{"rows": [[Vector2i(1, 13), Vector2i(8, 13), Vector2i(5, 13), Vector2i(4, 13)]], "at": Vector2(5.4, 0.75), "solid": true},
	{"rows": [[Vector2i(20, 17)]], "at": Vector2(14.75, 0.8), "solid": true},
	{"rows": [[Vector2i(9, 17), Vector2i(10, 17), Vector2i(11, 17)]], "at": Vector2(1.3, 4.75), "solid": true},
	{"rows": [[Vector2i(3, 9), Vector2i(4, 9)]], "at": Vector2(5.15, 7.75), "solid": true},
	{"rows": [[Vector2i(3, 9), Vector2i(4, 9)]], "at": Vector2(9.85, 7.75), "solid": true},
	{"rows": [[Vector2i(17, 3)]], "at": Vector2(5.65, 8.55), "solid": false},
	{"rows": [[Vector2i(17, 3)]], "at": Vector2(10.35, 8.55), "solid": false},
	{"rows": [[TALL_PLANT]], "at": Vector2(5, 8.95), "solid": true},
	{"rows": [[LEAFY_PLANT]], "at": Vector2(11, 8.95), "solid": true},
	{"rows": [[LEAFY_PLANT]], "at": Vector2(1.05, 5.95), "solid": true},
	{"rows": [[TALL_PLANT]], "at": Vector2(14.95, 5.95), "solid": true},
]
## Desenhos próprios da pizzaria: a imagem e o canto de cima, em tiles.
const PIZZERIA_PICTURES := [
	{"picture": preload("res://art/pizzaria/forno-grande.png"), "at": Vector2(1.4, 0.05), "solid": true},
	{"picture": preload("res://art/pizzaria/varal-de-pedidos.png"), "at": Vector2(9.6, 0.22), "solid": false},
	{"picture": preload("res://art/pizzaria/caixas-de-pizza.png"), "at": Vector2(1.35, 4.1), "solid": false},
	{"picture": preload("res://art/pizzaria/capacho.png"), "at": Vector2(7.75, 9.42), "solid": false},
]
## Luz do forno no chão: retângulos em tiles, cada um um pouco mais forte.
const OVEN_LIGHT := [Rect2(1.6, 2.9, 3.6, 1.5), Rect2(1.95, 2.9, 2.9, 1.15), Rect2(2.3, 2.9, 2.2, 0.8)]
const OVEN_LIGHT_COLOR := Color(1.0, 0.67, 0.24, 0.1)
## Emenda entre os ladrilhos da cozinha e as tábuas do salão.
const FLOOR_SEAM := Rect2(5, 7, 7, 0.125)
const FLOOR_SEAM_COLOR := Color("7d5235")


func room_rugs() -> Array:
	return []


func room_pieces() -> Array:
	return PIZZERIA_PIECES


func _ready() -> void:
	super()
	for picture_piece in PIZZERIA_PICTURES:
		if picture_piece["solid"]:
			add_solid_picture(picture_rect_in_pixels(picture_piece))


static func picture_rect_in_pixels(picture_piece: Dictionary) -> Rect2:
	return Rect2(picture_piece["at"] * TILE, picture_piece["picture"].get_size() * PixelSheet.PIXEL)


func add_solid_picture(picture_rect: Rect2) -> void:
	var solid_body := StaticBody2D.new()
	var solid_shape := CollisionShape2D.new()
	var solid_box := RectangleShape2D.new()
	solid_box.size = picture_rect.grow(-SOLID_INSET).size
	solid_shape.shape = solid_box
	solid_shape.position = picture_rect.get_center()
	solid_body.add_child(solid_shape)
	add_child(solid_body)


func _draw() -> void:
	draw_rect(Rect2(FLOOR_SEAM.position * TILE, FLOOR_SEAM.size * TILE), FLOOR_SEAM_COLOR)
	for light_area in OVEN_LIGHT:
		draw_rect(Rect2(light_area.position * TILE, light_area.size * TILE), OVEN_LIGHT_COLOR)
	super()
	for picture_piece in PIZZERIA_PICTURES:
		draw_texture_rect(picture_piece["picture"], picture_rect_in_pixels(picture_piece), false)
