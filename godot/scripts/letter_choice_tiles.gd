extends RefCounted
## Ladrilhos da gaveta de escolhas da carta (para quem, papel, tinta, letra e selo), como os do app
## antigo: cada um mostra a coisa em si (retrato, folhinha, pingo de tinta, "Aa" na letra, cera) e o
## nome embaixo. Os presos ficam apagados e dizem como soltar quando tocados.

const GameTheme = preload("res://scripts/game_theme.gd")
const CharacterPortrait = preload("res://scripts/character_portrait.gd")
const LetterCatalog = preload("res://scripts/letter_catalog.gd")
const TILE_SIZE := Vector2(132, 116)
const PREVIEW_SIZE := Vector2(64, 64)
const TILE_COLOR := Color("3a2614")
const TILE_SELECTED_COLOR := Color("4d331b")
const LOCKED_ALPHA := 0.45


static func tile_box(color: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var box := GameTheme.flat_box(color, 12, 6, 8)
	box.set_border_width_all(border_width)
	box.border_color = border
	return box


## Botão do ladrilho, com a prévia e o nome por cima (os filhos não pegam o clique).
static func build_tile(preview: Control, caption: String, locked: bool, group: ButtonGroup) -> Button:
	var tile := Button.new()
	tile.toggle_mode = true
	tile.button_group = group
	tile.custom_minimum_size = TILE_SIZE
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.add_theme_stylebox_override("normal", tile_box(TILE_COLOR, Color(0, 0, 0, 0), 2))
	tile.add_theme_stylebox_override("hover", tile_box(TILE_COLOR, Color(GameTheme.GOLD, 0.5), 2))
	tile.add_theme_stylebox_override("pressed", tile_box(TILE_SELECTED_COLOR, GameTheme.GOLD, 3))
	tile.add_theme_stylebox_override("hover_pressed", tile_box(TILE_SELECTED_COLOR, GameTheme.GOLD, 3))
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tile.add_child(column)
	var preview_holder := CenterContainer.new()
	preview_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_holder.add_child(preview)
	column.add_child(preview_holder)
	var caption_label := Label.new()
	caption_label.text = caption if not locked else "%s (presa)" % caption
	caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption_label.custom_minimum_size = Vector2(TILE_SIZE.x - 12, 0)
	caption_label.add_theme_font_size_override("font_size", 15)
	caption_label.add_theme_color_override("font_color", GameTheme.CREAM)
	column.add_child(caption_label)
	for child in [preview, caption_label]:
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if locked:
		column.modulate.a = LOCKED_ALPHA
	return tile


static func round_swatch(color: Color, border: Color) -> Panel:
	var swatch := Panel.new()
	swatch.custom_minimum_size = PREVIEW_SIZE * 0.8
	var box := GameTheme.flat_box(color, int(PREVIEW_SIZE.x * 0.4), 0, 0)
	box.set_border_width_all(3)
	box.border_color = border
	swatch.add_theme_stylebox_override("panel", box)
	return swatch


static func recipient_preview(character_id: String, state: Dictionary) -> Control:
	var portrait := CharacterPortrait.build_portrait(character_id, "", state, PREVIEW_SIZE)
	portrait.custom_minimum_size = PREVIEW_SIZE
	return portrait


static func paper_preview(paper_id: String) -> Control:
	var sheet := Panel.new()
	sheet.custom_minimum_size = Vector2(50, 64)
	var box := GameTheme.flat_box(LetterCatalog.paper_color(paper_id), 3, 0, 0)
	box.set_border_width_all(1)
	box.border_color = Color(0, 0, 0, 0.25)
	sheet.add_theme_stylebox_override("panel", box)
	for line_index in 4:
		var rule := ColorRect.new()
		rule.color = Color(0.5, 0.55, 0.7, 0.45) if paper_id != "estrelado" else Color(1, 0.95, 0.7, 0.6)
		rule.position = Vector2(8, 16 + line_index * 11)
		rule.size = Vector2(34, 2)
		sheet.add_child(rule)
	return sheet


static func ink_preview(ink_color: Color) -> Control:
	return round_swatch(ink_color, Color(1, 1, 1, 0.35))


static func font_preview(font: Font) -> Control:
	var sample := Label.new()
	sample.text = "Aa"
	sample.add_theme_font_override("font", font)
	sample.add_theme_font_size_override("font_size", 40)
	sample.add_theme_color_override("font_color", GameTheme.CREAM)
	return sample


static func sticker_preview(sticker_id: String) -> Control:
	var picture := TextureRect.new()
	picture.texture = load("res://art/adesivos/%s.svg" % sticker_id)
	picture.custom_minimum_size = Vector2(56, 56)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return picture


static func stamp_preview(wax_color: Color) -> Control:
	return round_swatch(wax_color, wax_color.darkened(0.35))
