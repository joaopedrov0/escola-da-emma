extends Control
## Teclas desenhadas como no guia de teclas da casa, com o que elas fazem ao lado (ou embaixo, como a
## tecla E perto dos objetos). `keys` aceita textos ("E", "Espaço") e as setas "left" e "right".

const ControlsGuide = preload("res://scripts/controls_guide.gd")
const GameTheme = preload("res://scripts/game_theme.gd")
const FONT_SIZE := 16
const KEY_FONT_SIZE := 15
const CAPTION_GAP := 10.0
const ARROWS := {"left": Vector2.LEFT, "right": Vector2.RIGHT}

var _keys: Array = []
var caption := "":
	set(new_caption):
		caption = new_caption
		queue_redraw()


func _init(keys: Array, first_caption: String) -> void:
	_keys = keys
	caption = first_caption
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func key_width(key_text: String) -> float:
	if ARROWS.has(key_text):
		return ControlsGuide.KEY_SIZE
	return maxf(ControlsGuide.KEY_SIZE, get_theme_default_font().get_string_size(key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, KEY_FONT_SIZE).x + 18.0)


func _draw() -> void:
	var font := get_theme_default_font()
	var left := 0.0
	for key_text in _keys:
		var key_rect := Rect2(left, 0, key_width(key_text), ControlsGuide.KEY_SIZE)
		draw_style_box(GameTheme.flat_box(ControlsGuide.KEY_SIDE, 6, 0, 0), Rect2(key_rect.position + Vector2(0, ControlsGuide.KEY_DEPTH), key_rect.size))
		draw_style_box(GameTheme.flat_box(ControlsGuide.KEY_FACE, 6, 0, 0), key_rect)
		if ARROWS.has(key_text):
			draw_key_arrow(key_rect.get_center(), ARROWS[key_text])
		else:
			draw_string(font, key_rect.position + Vector2(0, key_rect.size.y * 0.7), key_text, HORIZONTAL_ALIGNMENT_CENTER, key_rect.size.x, KEY_FONT_SIZE, ControlsGuide.KEY_MARK)
		left += key_rect.size.x + ControlsGuide.KEY_GAP
	draw_string(font, Vector2(left + CAPTION_GAP - ControlsGuide.KEY_GAP, ControlsGuide.KEY_SIZE * 0.72), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, GameTheme.CREAM)


func draw_key_arrow(center: Vector2, direction: Vector2) -> void:
	var side := Vector2(-direction.y, direction.x)
	draw_colored_polygon(PackedVector2Array([center + direction * 8, center - direction * 5 + side * 7, center - direction * 5 - side * 7]), ControlsGuide.KEY_MARK)
