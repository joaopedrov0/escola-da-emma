extends PanelContainer
## Livro aberto da estante: capa na cor do livro e duas páginas de papel. Uma descoberta aparece como
## ela escreveu (títulos, parágrafos, desenhos, gravações, "acertei?"), seguida dos carimbos da
## família e do recado da Professora Emma, dividida em páginas pela altura. O livro de medalhas
## mostra cada medalha com a descrição.

const GameTheme = preload("res://scripts/game_theme.gd")
const PixelSheet = preload("res://scripts/pixel_sheet.gd")
const CharacterPortrait = preload("res://scripts/character_portrait.gd")
const HouseCloseupEntries = preload("res://scripts/house_closeup_entries.gd")
const ReportBlocks = preload("res://scripts/report_blocks.gd")
const PAGE_SIZE := Vector2(520, 560)
const PAGE_COLOR := Color("f6ecd6")
const CAPTION_COLOR := Color("7a5534")
const EMMA_TINT := Color("f0d9cf")
const HANDWRITING_FONT := "res://fonts/kalam-400.woff2"
const GOLD_MEDAL_CELL := Vector2i(33, 5)
const LOCKED_MEDAL_CELL := Vector2i(34, 1)

var _cover_style := StyleBoxFlat.new()
var _left_page: VBoxContainer
var _right_page: VBoxContainer


func _init() -> void:
	_cover_style.set_corner_radius_all(12)
	_cover_style.set_content_margin_all(14)
	_cover_style.set_border_width_all(3)
	_cover_style.border_color = GameTheme.GOLD_SHADOW
	add_theme_stylebox_override("panel", _cover_style)
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 0)
	add_child(spread)
	_left_page = add_page(spread, [12, 0, 0, 12])
	_right_page = add_page(spread, [0, 12, 12, 0])


## Página de papel; `corners` é [cima-esq, cima-dir, baixo-dir, baixo-esq].
func add_page(spread: HBoxContainer, corners: Array) -> VBoxContainer:
	var page := PanelContainer.new()
	page.custom_minimum_size = PAGE_SIZE
	var page_style := GameTheme.flat_box(PAGE_COLOR, 0, 30, 24)
	page_style.corner_radius_top_left = corners[0]
	page_style.corner_radius_top_right = corners[1]
	page_style.corner_radius_bottom_right = corners[2]
	page_style.corner_radius_bottom_left = corners[3]
	page_style.shadow_color = Color(0, 0, 0, 0.2)
	page_style.shadow_size = 4
	page.add_theme_stylebox_override("panel", page_style)
	spread.add_child(page)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	page.add_child(column)
	return column


func clear_pages(cover_color: Color) -> void:
	_cover_style.bg_color = cover_color
	for page in [_left_page, _right_page]:
		for child in page.get_children():
			child.queue_free()


static func page_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(PAGE_SIZE.x - 70, 0)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


## Mostra as páginas `2 × spread` e a seguinte do relatório (cabeçalho, blocos, carimbos e o recado
## da Emma, divididos pela altura) e devolve quantas aberturas o relatório ocupa.
func show_report_spread(report: Dictionary, spread: int, cover_color: Color) -> int:
	clear_pages(cover_color)
	var pages := paginate_items(build_report_items(report))
	var spread_count := ceili(pages.size() / 2.0)
	var first_page := clampi(spread, 0, spread_count - 1) * 2
	for side in 2:
		var page: VBoxContainer = [_left_page, _right_page][side]
		if first_page + side < pages.size():
			for item in pages[first_page + side]:
				page.add_child(item["build"].call())
		add_page_number(page, first_page + side + 1)
	return spread_count


## Itens do relatório em ordem, cada um com o construtor e a altura aproximada.
func build_report_items(report: Dictionary) -> Array:
	var width := PAGE_SIZE.x - 70
	var items: Array = [
		{"build": func(): return page_label(report.get("missionTitle", "Descoberta"), 28, GameTheme.WOOD), "height": 44.0},
		{"build": func(): return page_label("Entregue em %s" % HouseCloseupEntries.format_day(report.get("createdAt", "")), 15, CAPTION_COLOR), "height": 30.0},
	]
	for block in ReportBlocks.report_blocks(report):
		items.append({"build": ReportBlocks.build_read_block.bind(block, width), "height": ReportBlocks.estimate_read_height(block, width) + 12.0})
	var stamps: Array = report.get("stamps", [])
	if not stamps.is_empty():
		var stamp_line := "  ·  ".join(PackedStringArray(stamps.map(func(stamp): return "%s (%s)" % [stamp.get("stampLabel", ""), stamp.get("author", "")])))
		items.append({"build": func(): return page_label("CARIMBOS DA FAMÍLIA", 14, CAPTION_COLOR), "height": 30.0})
		items.append({"build": func(): return page_label(stamp_line, 17, Color("8c1f2a")), "height": 34.0})
	var feedback: String = report.get("emmaFeedback", "")
	if feedback != "":
		items.append({"build": build_emma_note.bind(feedback), "height": 60.0 + ceilf(feedback.length() / 42.0) * 32.0})
	return items


## Enche cada página até a altura dela; um item maior que a página fica sozinho numa página.
static func paginate_items(items: Array) -> Array:
	var page_height := PAGE_SIZE.y - 90.0
	var pages: Array = [[]]
	var used := 0.0
	for item in items:
		if used + item["height"] > page_height and not pages[-1].is_empty():
			pages.append([])
			used = 0.0
		pages[-1].append(item)
		used += item["height"]
	return pages


func build_emma_note(feedback: String) -> PanelContainer:
	var note := PanelContainer.new()
	var note_style := GameTheme.flat_box(EMMA_TINT, 8, 12, 10)
	note.add_theme_stylebox_override("panel", note_style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	note.add_child(row)
	row.add_child(CharacterPortrait.build_portrait("professora_emma", "", SchoolCore.school_state, Vector2(64, 64)))
	var column := VBoxContainer.new()
	row.add_child(column)
	column.add_child(page_label("PROFESSORA EMMA DIZ", 14, Color("8c1f2a")))
	var words := page_label("\"%s\"" % feedback, 19, GameTheme.INK)
	words.custom_minimum_size.x = PAGE_SIZE.x - 160
	words.add_theme_font_override("font", load(HANDWRITING_FONT))
	column.add_child(words)
	return note


## Os textos das duas páginas abertas (para o teste da casa).
func visible_texts() -> PackedStringArray:
	var texts := PackedStringArray()
	for page in [_left_page, _right_page]:
		for label in page.find_children("*", "Label", true, false):
			if not label.is_queued_for_deletion() and not label.get_parent().is_queued_for_deletion():
				texts.append(label.text)
	return texts


func add_page_number(page: VBoxContainer, number: int) -> void:
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(spacer)
	var number_label := page_label(str(number), 15, CAPTION_COLOR)
	number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(number_label)


## As medalhas divididas pelas duas páginas, cada uma com o desenho dourado ou apagado.
func show_medal_spread(badges: Array, cover_color: Color) -> void:
	clear_pages(cover_color)
	var unlocked_count := badges.filter(func(badge): return badge.get("unlocked", false) == true).size()
	_left_page.add_child(page_label("Medalhas (%d de %d)" % [unlocked_count, badges.size()], 28, GameTheme.WOOD))
	var half := ceili((badges.size() + 1) / 2.0) - 1
	for badge_index in badges.size():
		(_left_page if badge_index < half else _right_page).add_child(build_medal_row(badges[badge_index]))


func build_medal_row(badge: Dictionary) -> HBoxContainer:
	var unlocked: bool = badge.get("unlocked", false) == true
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var medal := PixelSheet.build_sprite_rect(PixelSheet.CHARACTERS, GOLD_MEDAL_CELL if unlocked else LOCKED_MEDAL_CELL, Vector2(56, 56))
	row.add_child(medal)
	var column := VBoxContainer.new()
	row.add_child(column)
	var title := page_label(badge.get("title", "Medalha"), 19, GameTheme.WOOD if unlocked else Color(CAPTION_COLOR, 0.7))
	title.custom_minimum_size.x = PAGE_SIZE.x - 140
	column.add_child(title)
	var detail: String = badge.get("description", "") if unlocked else "Ainda não conquistada"
	var detail_label := page_label(detail, 15, CAPTION_COLOR)
	detail_label.custom_minimum_size.x = PAGE_SIZE.x - 140
	column.add_child(detail_label)
	return row
