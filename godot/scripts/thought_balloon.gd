extends RefCounted
## Balão com o pensamento dela, no lugar da tecla E, quando um objeto ainda não pode ser usado (a porta
## da frente antes do convite do Diego). Centralizado acima da posição da tecla E, com o bico para baixo.

const GameTheme = preload("res://scripts/game_theme.gd")
const FONT_SIZE := 18
const BORDER := 3
const TAIL_SIZE := Vector2(20, 16)
## Distância do balão até o ponto onde a tecla E terminaria.
const BALLOON_BOTTOM := 62.0


static func build_thought_balloon(text: String, prompt_position: Vector2) -> Control:
	var holder := Control.new()
	holder.z_index = 20
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.position = prompt_position + Vector2(0, BALLOON_BOTTOM)
	holder.add_child(build_balloon_tail(TAIL_SIZE, GameTheme.PANEL_BORDER_COLOR, 0.0))
	var balloon := PanelContainer.new()
	balloon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	balloon.grow_horizontal = Control.GROW_DIRECTION_BOTH
	balloon.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var balloon_style := GameTheme.flat_box(GameTheme.PANEL_BACKGROUND_COLOR, 12, 15, 6)
	balloon_style.set_border_width_all(BORDER)
	balloon_style.border_color = GameTheme.PANEL_BORDER_COLOR
	balloon.add_theme_stylebox_override("panel", balloon_style)
	balloon.add_child(build_balloon_label(text))
	holder.add_child(balloon)
	holder.add_child(build_balloon_tail(TAIL_SIZE - Vector2(8, 6), GameTheme.PANEL_BACKGROUND_COLOR, -float(BORDER) - 1.0))
	return holder


static func build_balloon_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_constant_override("line_spacing", -6)
	label.add_theme_color_override("font_color", GameTheme.INK)
	return label


static func build_balloon_tail(tail_size: Vector2, color: Color, top: float) -> Polygon2D:
	var tail := Polygon2D.new()
	tail.color = color
	tail.polygon = PackedVector2Array([Vector2(-tail_size.x / 2, top - 1), Vector2(tail_size.x / 2, top - 1), Vector2(0, tail_size.y + top)])
	return tail
