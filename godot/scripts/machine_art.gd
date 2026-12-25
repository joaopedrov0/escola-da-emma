extends RefCounted
## O desenho das máquinas da mesa (`art/pizzaria/`, 32 pontos de largura; as 32 linhas de baixo são o
## quadrado da mesa), do botão de repetir e do cartão do portão. Usado no tampo e nas bandejas.

const GameTheme = preload("res://scripts/game_theme.gd")
const PICTURES := {
	"crate": preload("res://art/pizzaria/maquina-caixote.png"), "press": preload("res://art/pizzaria/maquina-prensa.png"),
	"sauce": preload("res://art/pizzaria/maquina-molho.png"), "cheese": preload("res://art/pizzaria/maquina-queijo.png"),
	"mushroom": preload("res://art/pizzaria/maquina-cogumelo.png"), "ham": preload("res://art/pizzaria/maquina-presunto.png"),
	"oven": preload("res://art/pizzaria/maquina-forno.png"), "window": preload("res://art/pizzaria/maquina-entrega.png"),
	"gate": preload("res://art/pizzaria/portao.png"), "chute": preload("res://art/pizzaria/maquina-descida.png"),
	"box": preload("res://art/pizzaria/maquina-caixa.png"),
}
const PRESS_PLATE := preload("res://art/pizzaria/maquina-prensa-chapa.png")
const GATE_CARDS := {
	"ham": preload("res://art/pizzaria/cartao-presunto.png"), "mushroom": preload("res://art/pizzaria/cartao-cogumelo.png"),
	"pale": preload("res://art/pizzaria/cartao-clara.png"), "golden": preload("res://art/pizzaria/cartao-dourada.png"),
}
const PICTURE_SIZE := Vector2(32, 48)
const PRESS_PLATE_TOP := 8
const PRESS_PLATE_DROP := 6
const GATE_CARD_PLACE := Vector2(8.5, 0)
const LIGHT_ON := Color("ffb52e")
const LIGHT_OFF := Color("d9c3a0")
const LIGHT_STEP := 5.0


## Desenha a máquina com o canto de cima em `corner`. `plate_drop` (0 a 1) baixa a chapa da prensa.
static func draw_machine(canvas: CanvasItem, machine_name: String, corner: Vector2, pixel: float, tint := Color.WHITE, plate_drop := 0.0) -> void:
	if machine_name == "press":
		var plate_top := PRESS_PLATE_TOP + roundf(plate_drop * PRESS_PLATE_DROP)
		canvas.draw_texture_rect(PRESS_PLATE, Rect2(corner + Vector2(0, plate_top * pixel), PRESS_PLATE.get_size() * pixel), false, tint)
	canvas.draw_texture_rect(PICTURES[machine_name], Rect2(corner, PICTURE_SIZE * pixel), false, tint)


static func draw_gate_card(canvas: CanvasItem, card_name: String, gate_corner: Vector2, pixel: float) -> void:
	var card: Texture2D = GATE_CARDS[card_name]
	canvas.draw_texture_rect(card, Rect2(gate_corner + GATE_CARD_PLACE * pixel, card.get_size() * pixel), false)


## O botão de repetir: uma luz para cada vez, acesas conforme a máquina trabalha, e o número ao lado.
static func draw_repeat_dial(canvas: CanvasItem, corner: Vector2, times: int, lit: int, pixel: float) -> void:
	var plate := Rect2(corner, Vector2(4 + LIGHT_STEP * times, 11) * pixel)
	canvas.draw_rect(plate, GameTheme.INK)
	canvas.draw_rect(plate.grow(-pixel), GameTheme.CREAM)
	for light in times:
		var light_rect := Rect2(corner + Vector2(2.5 + light * LIGHT_STEP, 2.5) * pixel, Vector2(4, 6) * pixel)
		canvas.draw_rect(light_rect, GameTheme.INK)
		canvas.draw_rect(light_rect.grow(-pixel * 0.8), LIGHT_ON if light < lit else LIGHT_OFF)
	draw_outlined_text(canvas, "%dx" % times, Vector2(plate.end.x + 4, plate.end.y - 2 * pixel), 60, 24, HORIZONTAL_ALIGNMENT_LEFT)


static func draw_outlined_text(canvas: CanvasItem, text: String, baseline: Vector2, width: float, font_size: int, alignment := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var font := ThemeDB.get_default_theme().default_font
	if font == null:
		font = ThemeDB.fallback_font
	canvas.draw_string_outline(font, baseline, text, alignment, width, font_size, 6, GameTheme.INK)
	canvas.draw_string(font, baseline, text, alignment, width, font_size, GameTheme.CREAM)
