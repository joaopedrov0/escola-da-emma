extends Control
## O desenho de uma pizza, empilhado em camadas (`art/pizzaria/`, feitas por
## `tools/gerar-arte-da-pizzaria.py`): massa, molho, porções de cobertura e respingos. Serve para a
## esteira (`draw_pizza`) e, como controle, para o pedido, os cartões e os pratos.

const PizzaState = preload("res://scripts/pizza_state.gd")
const PICTURE_SIZE := Vector2(24, 20)
const DOUGHS := {
	"ball": {"raw": preload("res://art/pizzaria/massa-bola-crua.png"), "pale": preload("res://art/pizzaria/massa-bola-clara.png"),
		"golden": preload("res://art/pizzaria/massa-bola-dourada.png"), "burnt": preload("res://art/pizzaria/massa-bola-queimada.png")},
	"thin": {"raw": preload("res://art/pizzaria/massa-fina-crua.png"), "pale": preload("res://art/pizzaria/massa-fina-clara.png"),
		"golden": preload("res://art/pizzaria/massa-fina-dourada.png"), "burnt": preload("res://art/pizzaria/massa-fina-queimada.png")},
	"thick": {"raw": preload("res://art/pizzaria/massa-grossa-crua.png"), "pale": preload("res://art/pizzaria/massa-grossa-clara.png"),
		"golden": preload("res://art/pizzaria/massa-grossa-dourada.png"), "burnt": preload("res://art/pizzaria/massa-grossa-queimada.png")},
}
const SAUCES := {"ball": preload("res://art/pizzaria/molho-bola.png"), "disc": preload("res://art/pizzaria/molho-disco.png")}
const MESS := preload("res://art/pizzaria/respingo-disco.png")
const RAW_CHEESE := preload("res://art/pizzaria/queijo.png")
const PIECES := {
	"cheese": preload("res://art/pizzaria/queijo-derretido.png"), "mushroom": preload("res://art/pizzaria/cogumelo.png"),
	"ham": preload("res://art/pizzaria/presunto.png"),
}
## Onde fica cada porção, a partir do meio do disco, arrumadas como os pontos de um dado.
const PORTION_PLACES := {
	1: [Vector2(0, 0)], 2: [Vector2(-4, -1), Vector2(4, 1)], 3: [Vector2(0, -3), Vector2(-5, 2), Vector2(5, 2)],
	4: [Vector2(-5, -2), Vector2(4, -3), Vector2(-4, 3), Vector2(5, 2)],
	5: [Vector2(-6, -1), Vector2(0, -3), Vector2(6, -1), Vector2(-4, 3), Vector2(4, 3)],
}
const MAX_PORTIONS := 5
const DISC_CENTER := Vector2(12, 9)
const BALL_CENTER := Vector2(12, 11)
## A massa grossa é mais alta: tudo em cima dela sobe estes pontos.
const THICK_LIFT := 3.0

var pizza := {}
var picture_scale := 3.0


func _init(shown_pizza := {}, new_scale := 3.0) -> void:
	picture_scale = new_scale
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = PICTURE_SIZE * picture_scale
	size = custom_minimum_size
	show_pizza(shown_pizza)


func show_pizza(shown_pizza: Dictionary) -> void:
	pizza = shown_pizza
	queue_redraw()


func _draw() -> void:
	if not pizza.is_empty():
		draw_pizza(self, pizza, Vector2.ZERO, picture_scale)


static func draw_pizza(canvas: CanvasItem, shown: Dictionary, corner: Vector2, pixel: float) -> void:
	var is_ball: bool = shown["shape"] == "ball"
	var lift := THICK_LIFT if shown["crust"] == "thick" and not is_ball else 0.0
	var look := PizzaState.dough_look(shown)
	draw_layer(canvas, DOUGHS["ball" if is_ball else shown["crust"]][look], corner, pixel)
	var top := corner - Vector2(0, lift * pixel)
	if shown["sauce"] and not shown["buried"] and not shown["messy"]:
		draw_layer(canvas, SAUCES[shown["shape"]], top, pixel)
	for topping in PizzaState.TOPPINGS:
		draw_portions(canvas, shown, topping, top, pixel)
	if shown["sauce"] and shown["buried"] and not shown["messy"]:
		draw_layer(canvas, SAUCES[shown["shape"]], top, pixel)
	if shown["messy"]:
		draw_layer(canvas, MESS, top, pixel)


static func draw_portions(canvas: CanvasItem, shown: Dictionary, topping: String, top: Vector2, pixel: float) -> void:
	if shown[topping] == 0:
		return
	var piece: Texture2D = PIECES[topping]
	if topping == "cheese" and (shown["heat"] == 0 or shown["cold"]):
		piece = RAW_CHEESE
	var center := BALL_CENTER if shown["shape"] == "ball" else DISC_CENTER
	var spread := 0.5 if shown["shape"] == "ball" else 1.0
	for place in PORTION_PLACES[mini(shown[topping], MAX_PORTIONS)]:
		var piece_corner: Vector2 = (center + place * spread - piece.get_size() / 2.0).floor()
		canvas.draw_texture_rect(piece, Rect2(top + piece_corner * pixel, piece.get_size() * pixel), false)


static func draw_layer(canvas: CanvasItem, layer: Texture2D, corner: Vector2, pixel: float) -> void:
	canvas.draw_texture_rect(layer, Rect2(corner, layer.get_size() * pixel), false)
