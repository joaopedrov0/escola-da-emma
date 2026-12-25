extends "res://scripts/house_decor.gd"
## Os enfeites da sala da oficina, à direita da entrada: os três desenhos na parede, a caixa e a estante
## de blocos (`art/oficina/`), um tapete e as plantas da Kenney. A bancada, que ela usa, é um objeto
## (`workshop_visit.gd`).

const BLUE_RUG := [Color("4a7fa8"), Color("356083")]
const WORKSHOP_RUGS := [{"colors": BLUE_RUG, "at": Vector2i(17, 11), "size": Vector2i(6, 4)}]
const WORKSHOP_PIECES := [
	{"rows": [[TALL_PLANT]], "at": Vector2(23, 15), "solid": true},
	{"rows": [[LEAFY_PLANT]], "at": Vector2(16, 15), "solid": true},
]
## A imagem e o canto de cima, em tiles.
const WORKSHOP_PICTURES := [
	{"picture": preload("res://art/oficina/desenhos-na-parede.png"), "at": Vector2(17.87, 8.05), "solid": false},
	{"picture": preload("res://art/oficina/caixa-de-blocos.png"), "at": Vector2(16.15, 8.65), "solid": true},
	{"picture": preload("res://art/oficina/estante-de-blocos.png"), "at": Vector2(21.55, 8.55), "solid": true},
]


func room_rugs() -> Array:
	return WORKSHOP_RUGS


func room_pieces() -> Array:
	return WORKSHOP_PIECES


func _ready() -> void:
	super()
	for picture_piece in WORKSHOP_PICTURES:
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
	super()
	for picture_piece in WORKSHOP_PICTURES:
		draw_texture_rect(picture_piece["picture"], picture_rect_in_pixels(picture_piece), false)
