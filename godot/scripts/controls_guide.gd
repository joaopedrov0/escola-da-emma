extends Control
## Guia de teclas no canto de baixo à esquerda: as teclas WASD e as setas desenhadas como teclas de
## verdade, com "andar", e a tecla Esc com "pausa". O "E" para usar aparece só perto dos objetos.

const GameTheme = preload("res://scripts/game_theme.gd")
const KEY_SIZE := 30.0
const KEY_GAP := 4.0
const KEY_DEPTH := 4.0
const KEY_FACE := Color("fdf3dc")
const KEY_SIDE := Color("b49a74")
const KEY_MARK := Color("3b2a1d")
const BACKING := Color(0.16, 0.1, 0.05, 0.72)
const GUIDE_SIZE := Vector2(400, 92)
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
	var group_origin := Vector2(12, 10)
	for index in KEY_SLOTS.size():
		var key_rect := key_rect_at(group_origin, KEY_SLOTS[index])
		draw_key(key_rect)
		draw_string(font, key_rect.position + Vector2(0, KEY_SIZE * 0.72), LETTER_KEYS[index], HORIZONTAL_ALIGNMENT_CENTER, KEY_SIZE, 17, KEY_MARK)
	draw_string(font, Vector2(118, 58), "ou", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, GameTheme.CREAM)
	var arrows_origin := group_origin + Vector2(134, 0)
	for index in KEY_SLOTS.size():
		var key_rect := key_rect_at(arrows_origin, KEY_SLOTS[index])
		draw_key(key_rect)
		draw_arrow(key_rect.get_center(), ARROW_DIRECTIONS[index])
	draw_string(font, Vector2(252, 58), "andar", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, GameTheme.CREAM)
	var escape_rect := Rect2(Vector2(304, 10), Vector2(46, KEY_SIZE))
	draw_key(escape_rect)
	draw_string(font, escape_rect.position + Vector2(0, KEY_SIZE * 0.7), "Esc", HORIZONTAL_ALIGNMENT_CENTER, escape_rect.size.x, 15, KEY_MARK)
	draw_string(font, Vector2(304, 64), "pausa", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, GameTheme.CREAM)


func key_rect_at(origin: Vector2, slot: Vector2) -> Rect2:
	return Rect2(origin + slot * (KEY_SIZE + KEY_GAP) + Vector2(0, slot.y * KEY_DEPTH), Vector2(KEY_SIZE, KEY_SIZE))


## Tecla com a lateral mais escura embaixo, como uma tecla de teclado vista de frente.
func draw_key(key_rect: Rect2) -> void:
	draw_style_box(GameTheme.flat_box(KEY_SIDE, 6, 0, 0), Rect2(key_rect.position + Vector2(0, KEY_DEPTH), key_rect.size))
	draw_style_box(GameTheme.flat_box(KEY_FACE, 6, 0, 0), key_rect)


func draw_arrow(center: Vector2, direction: Vector2) -> void:
	var side := Vector2(-direction.y, direction.x)
	draw_colored_polygon(PackedVector2Array([center + direction * 8, center - direction * 5 + side * 7, center - direction * 5 - side * 7]), KEY_MARK)
