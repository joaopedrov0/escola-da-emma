extends Control
## Guia de teclas no canto de baixo à esquerda: as teclas WASD e as setas desenhadas como teclas de
## verdade e a tecla Esc. O que cada tecla faz fica embaixo dela, na mesma linha para todas, como o
## "E" que aparece perto dos objetos, com o que ele faz embaixo.

const GameTheme = preload("res://scripts/game_theme.gd")
const KEY_SIZE := 30.0
const KEY_GAP := 4.0
const KEY_DEPTH := 4.0
const KEY_FACE := Color("fdf3dc")
const KEY_SIDE := Color("b49a74")
const KEY_MARK := Color("3b2a1d")
const BACKING := Color(0.16, 0.1, 0.05, 0.72)
const GUIDE_SIZE := Vector2(352, 118)
## Linha de base dos textos embaixo das teclas.
const CAPTION_Y := 104.0
const MARGIN := 16.0

## A disposição das teclas em T: a de cima e as três de baixo, relativas ao canto do grupo.
const KEY_SLOTS := [Vector2(1, 0), Vector2(0, 1), Vector2(1, 1), Vector2(2, 1)]
const LETTER_KEYS := ["W", "A", "S", "D"]
## Direção de cada seta, na mesma ordem das teclas (cima, esquerda, baixo, direita).
const ARROW_DIRECTIONS := [Vector2.UP, Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = GUIDE_SIZE
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	offset_left = MARGIN
	offset_right = MARGIN + GUIDE_SIZE.x
	offset_top = -MARGIN - GUIDE_SIZE.y
	offset_bottom = -MARGIN


## O texto do guia, para o teste da casa conferir o que aparece na tela.
func guide_text() -> String:
	return "W A S D  ou  setas  andar  ·  Esc  pausa"


func _draw() -> void:
	draw_style_box(GameTheme.flat_box(BACKING, 12, 0, 0), Rect2(Vector2.ZERO, GUIDE_SIZE))
	var font := get_theme_default_font()
	var letters_origin := Vector2(14, 10)
	for index in KEY_SLOTS.size():
		var key_rect := key_rect_at(letters_origin, KEY_SLOTS[index])
		draw_key(key_rect)
		draw_string(font, key_rect.position + Vector2(0, KEY_SIZE * 0.72), LETTER_KEYS[index], HORIZONTAL_ALIGNMENT_CENTER, KEY_SIZE, 17, KEY_MARK)
	draw_string(font, Vector2(118, 66), "ou", HORIZONTAL_ALIGNMENT_CENTER, 30, 15, GameTheme.CREAM)
	var arrows_origin := letters_origin + Vector2(136, 0)
	for index in KEY_SLOTS.size():
		var key_rect := key_rect_at(arrows_origin, KEY_SLOTS[index])
		draw_key(key_rect)
		draw_arrow(key_rect.get_center(), ARROW_DIRECTIONS[index])
	var movement_width := arrows_origin.x + 3 * KEY_SIZE + 2 * KEY_GAP - letters_origin.x
	draw_string(font, Vector2(letters_origin.x, CAPTION_Y), "andar", HORIZONTAL_ALIGNMENT_CENTER, movement_width, 17, GameTheme.CREAM)
	var escape_rect := Rect2(key_rect_at(Vector2(276, 10), Vector2(0, 1)).position, Vector2(56, KEY_SIZE))
	draw_key(escape_rect)
	draw_string(font, escape_rect.position + Vector2(0, KEY_SIZE * 0.7), "Esc", HORIZONTAL_ALIGNMENT_CENTER, escape_rect.size.x, 15, KEY_MARK)
	draw_string(font, Vector2(escape_rect.position.x, CAPTION_Y), "pausa", HORIZONTAL_ALIGNMENT_CENTER, escape_rect.size.x, 17, GameTheme.CREAM)


func key_rect_at(origin: Vector2, slot: Vector2) -> Rect2:
	return Rect2(origin + slot * (KEY_SIZE + KEY_GAP) + Vector2(0, slot.y * KEY_DEPTH), Vector2(KEY_SIZE, KEY_SIZE))


## Tecla com a lateral mais escura embaixo, como uma tecla de teclado vista de frente.
func draw_key(key_rect: Rect2) -> void:
	draw_style_box(GameTheme.flat_box(KEY_SIDE, 6, 0, 0), Rect2(key_rect.position + Vector2(0, KEY_DEPTH), key_rect.size))
	draw_style_box(GameTheme.flat_box(KEY_FACE, 6, 0, 0), key_rect)


func draw_arrow(center: Vector2, direction: Vector2) -> void:
	var side := Vector2(-direction.y, direction.x)
	draw_colored_polygon(PackedVector2Array([center + direction * 8, center - direction * 5 + side * 7, center - direction * 5 - side * 7]), KEY_MARK)
