extends RefCounted
## O livro aberto da casa: capa colorida, duas páginas de papel e a dobra no meio. O livro da
## estante e a mesa de escrita usam o mesmo livro, para o relatório ter a mesma cara enquanto ela
## escreve e depois, na estante.

const GameTheme = preload("res://scripts/game_theme.gd")
const PAGE_SIZE := Vector2(520, 560)
const PAGE_COLOR := Color("f6ecd6")
const PAGE_MARGIN := Vector2(30, 24)
## Largura do texto numa página e altura que cabe nela (o resto é margem e número da página).
const TEXT_WIDTH := 450.0
const CONTENT_HEIGHT := 470.0
const GUTTER_WIDTH := 14.0
const CAPTION_COLOR := Color("7a5534")


static func build_cover_style(cover_color: Color) -> StyleBoxFlat:
	var cover_style := GameTheme.flat_box(cover_color, 12, 14, 14)
	cover_style.set_border_width_all(3)
	cover_style.border_color = GameTheme.GOLD_SHADOW
	return cover_style


## Põe as duas páginas e a dobra dentro da capa e devolve as colunas [esquerda, direita].
static func fill_cover(cover: PanelContainer) -> Array:
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 0)
	cover.add_child(spread)
	var left_page := build_page([12, 0, 0, 12])
	spread.add_child(left_page)
	spread.add_child(build_gutter())
	var right_page := build_page([0, 12, 12, 0])
	spread.add_child(right_page)
	return [left_page.get_child(0).get_child(0), right_page.get_child(0).get_child(0)]


## Página de papel; `corners` é [cima-esq, cima-dir, baixo-dir, baixo-esq].
static func build_page(corners: Array) -> PanelContainer:
	var page := PanelContainer.new()
	page.custom_minimum_size = PAGE_SIZE
	var page_style := GameTheme.flat_box(PAGE_COLOR, 0, PAGE_MARGIN.x, PAGE_MARGIN.y)
	page_style.corner_radius_top_left = corners[0]
	page_style.corner_radius_top_right = corners[1]
	page_style.corner_radius_bottom_right = corners[2]
	page_style.corner_radius_bottom_left = corners[3]
	page.add_theme_stylebox_override("panel", page_style)
	# A coluna fica num quadro de tamanho fixo: o que não couber é cortado, e a página não cresce.
	var frame := Control.new()
	frame.custom_minimum_size = PAGE_SIZE - PAGE_MARGIN * 2
	frame.clip_contents = true
	page.add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	frame.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return page


## A dobra do meio: o papel escurece até um vinco e clareia de novo.
static func build_gutter() -> TextureRect:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 0.5, 0.55, 1.0])
	gradient.colors = PackedColorArray([PAGE_COLOR, Color("cdb98f"), Color("8a6a43"), Color("cdb98f"), PAGE_COLOR])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 16
	texture.height = 4
	var gutter := TextureRect.new()
	gutter.texture = texture
	gutter.custom_minimum_size = Vector2(GUTTER_WIDTH, PAGE_SIZE.y)
	gutter.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gutter.stretch_mode = TextureRect.STRETCH_SCALE
	return gutter


static func page_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


## Número no pé da página (empurrado para baixo por um espaço que estica).
static func add_page_number(page: VBoxContainer, number: int) -> void:
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(spacer)
	var number_label := page_label(str(number), 15, CAPTION_COLOR)
	number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(number_label)
