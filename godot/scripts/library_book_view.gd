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
const BookSpread = preload("res://scripts/book_spread.gd")
const PAGE_SIZE := BookSpread.PAGE_SIZE
const CAPTION_COLOR := BookSpread.CAPTION_COLOR
const EMMA_TINT := Color("f0d9cf")
const HANDWRITING_FONT := "res://fonts/kalam-400.woff2"
## O quadro do recado: margem dos lados, retrato e espaço até o texto, que fica com o resto da página.
const NOTE_MARGIN := 12.0
const NOTE_PORTRAIT := 64.0
const NOTE_GAP := 12.0
const NOTE_TEXT_WIDTH := BookSpread.TEXT_WIDTH - NOTE_MARGIN * 2 - NOTE_PORTRAIT - NOTE_GAP
## Na continuação do recado não há retrato, e o texto usa a largura toda do quadro.
const CONTINUED_TEXT_WIDTH := BookSpread.TEXT_WIDTH - NOTE_MARGIN * 2
## Espaço que o Label põe entre uma linha e outra (o padrão do tema).
const LINE_SPACING := 3.0
const GOLD_MEDAL_CELL := Vector2i(33, 5)
const LOCKED_MEDAL_CELL := Vector2i(34, 1)

var _cover_style := BookSpread.build_cover_style(Color.BLACK)
var _left_page: VBoxContainer
var _right_page: VBoxContainer


func _init() -> void:
	add_theme_stylebox_override("panel", _cover_style)
	var pages := BookSpread.fill_cover(self)
	_left_page = pages[0]
	_right_page = pages[1]


func clear_pages(cover_color: Color) -> void:
	_cover_style.bg_color = cover_color
	for page in [_left_page, _right_page]:
		for child in page.get_children():
			child.queue_free()


static func page_label(text: String, font_size: int, color: Color) -> Label:
	return BookSpread.page_label(text, font_size, color)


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
		BookSpread.add_page_number(page, first_page + side + 1)
	return spread_count


## Itens do relatório em ordem, cada um com o construtor e a altura aproximada.
func build_report_items(report: Dictionary) -> Array:
	var width := BookSpread.TEXT_WIDTH
	var items: Array = [
		{"build": func(): return page_label(report.get("missionTitle", "Descoberta"), 28, GameTheme.WOOD), "height": 44.0},
		{"build": func(): return page_label("Entregue em %s" % HouseCloseupEntries.format_day(report.get("createdAt", "")), 18, CAPTION_COLOR), "height": 30.0},
	]
	for block in ReportBlocks.report_blocks(report):
		items.append({"build": ReportBlocks.build_read_block.bind(block, width), "height": ReportBlocks.estimate_read_height(block, width) + 12.0,
			"heading": block.get("type", "") == "heading"})
	var stamps: Array = report.get("stamps", [])
	if not stamps.is_empty():
		var stamp_line := "  ·  ".join(PackedStringArray(stamps.map(func(stamp): return "%s (%s)" % [stamp.get("stampLabel", ""), stamp.get("author", "")])))
		items.append({"build": func(): return page_label("CARIMBOS DA FAMÍLIA", 18, CAPTION_COLOR), "height": 30.0})
		items.append({"build": func(): return page_label(stamp_line, 18, Color("8c1f2a")), "height": 34.0})
	var feedback := str(report.get("emmaFeedback", "")).strip_edges()
	if feedback != "":
		items.append({"feedback": "\"%s\"" % feedback, "builder": build_emma_note, "author": feedback_author(report)})
	return items


## Enche cada página até a altura dela; um item maior que a página fica sozinho numa página. Um
## título no pé da página desce para a próxima, junto com o texto dele (como na mesa de escrita).
## O recado segue pelas páginas que precisar, um quadro por página (ver flow_feedback).
static func paginate_items(items: Array) -> Array:
	var pages: Array = [[]]
	for item in items:
		if item.has("feedback"):
			flow_feedback(pages, item)
			continue
		if page_used(pages[-1]) + item["height"] > BookSpread.CONTENT_HEIGHT and not pages[-1].is_empty():
			start_page(pages)
		pages[-1].append(item)
	return pages


static func page_used(page: Array) -> float:
	var used := 0.0
	for item in page:
		used += item["height"]
	return used


## Página nova, levando junto um título que tinha ficado sozinho no pé da anterior.
static func start_page(pages: Array) -> void:
	var carried: Array = []
	if pages[-1].size() > 1 and pages[-1][-1].get("heading", false):
		carried.append(pages[-1].pop_back())
	pages.append(carried)


## O recado ocupa o espaço que sobra na página e continua nas seguintes, um quadro por página e o
## retrato só no primeiro. Corta no fim de um parágrafo ou de uma frase; no meio da frase só quando
## uma frase sozinha não cabe num quadro de página inteira.
static func flow_feedback(pages: Array, item: Dictionary) -> void:
	var units := feedback_units(item["feedback"])
	var first := true
	while not units.is_empty():
		var empty_page: bool = pages[-1].all(func(other): return other.get("heading", false))
		var piece := take_piece(units, BookSpread.CONTENT_HEIGHT - page_used(pages[-1]), first, empty_page)
		if piece != "":
			pages[-1].append({"build": item["builder"].bind(piece, item["author"], not first), "height": emma_note_height(piece, first), "note": piece})
			first = false
		if not units.is_empty():
			start_page(pages)


## O recado em pedaços que terminam no fim de uma frase ou de uma linha, com o espaço depois deles.
static func feedback_units(text: String) -> Array:
	var units: Array = []
	var unit := ""
	var index := 0
	while index < text.length():
		var character := text[index]
		unit += character
		index += 1
		var ends_sentence := character in ".!?…" and (index >= text.length() or text[index] in " \n\"")
		if ends_sentence or character == "\n":
			while index < text.length() and text[index] in " \n\"":
				unit += text[index]
				index += 1
			units.append(unit)
			unit = ""
	if unit != "":
		units.append(unit)
	return units


## Tira do começo de `units` o que cabe em `room`. Numa página vazia, uma frase que não cabe sozinha
## é cortada entre palavras; numa página já começada, ela desce para a próxima.
static func take_piece(units: Array, room: float, first: bool, empty_page: bool) -> String:
	var piece := ""
	while not units.is_empty():
		if emma_note_height((piece + units[0]).strip_edges(), first) <= room:
			piece += units.pop_front()
			continue
		if piece.strip_edges() == "" and empty_page:
			var words: PackedStringArray = units.pop_front().split(" ")
			var taken := words[0]
			var next := 1
			while next < words.size() and emma_note_height(taken + " " + words[next], first) <= room:
				taken += " " + words[next]
				next += 1
			if next < words.size():
				units.push_front(" ".join(words.slice(next)))
			piece = taken
		break
	return piece.strip_edges()


## Altura de um quadro do recado medida com a letra de mão na largura em que ele aparece (para a página não transbordar).
static func emma_note_height(text: String, first := true) -> float:
	var font: Font = load(HANDWRITING_FONT)
	var text_size := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, NOTE_TEXT_WIDTH if first else CONTINUED_TEXT_WIDTH, 19)
	var line_count := ceilf(text_size.y / font.get_height(19))
	## O nome em cima, o espaço que o Label põe entre as linhas, as margens do quadro e a folga até o próximo item.
	var text_height := 30.0 + text_size.y + line_count * LINE_SPACING
	return (maxf(NOTE_PORTRAIT, text_height) if first else text_height) + 36.0


## Quem escreveu o parecer: o personagem da carta ligada ao relatório, ou a mentora de agora.
static func feedback_author(report: Dictionary) -> String:
	var state: Dictionary = SchoolCore.school_state
	for letter in state.get("letters", []):
		if letter.get("reportId", "") == report.get("id", "-") and str(letter.get("fromCharacterId", "")) != "":
			return str(letter["fromCharacterId"])
	return str(state.get("mentorCharacterId", "professora_emma"))


## O recado de quem respondeu, com o retrato ao lado. Tudo cabe na largura do texto da página: as
## margens do quadro, o retrato e o espaço entre eles saem da largura dos textos (antes o nome usava
## a largura inteira da página e empurrava o quadro para fora, cortando o fim das linhas).
func build_emma_note(text: String, author_id: String, continued := false) -> PanelContainer:
	var note := PanelContainer.new()
	var note_style := GameTheme.flat_box(EMMA_TINT, 8, NOTE_MARGIN, 10)
	note.add_theme_stylebox_override("panel", note_style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", NOTE_GAP)
	note.add_child(row)
	if not continued:
		row.add_child(CharacterPortrait.build_portrait(author_id, "", SchoolCore.school_state, Vector2(NOTE_PORTRAIT, NOTE_PORTRAIT)))
	var column := VBoxContainer.new()
	row.add_child(column)
	var name := str(CharacterPortrait.describe_character(author_id, SchoolCore.school_state)["name"]).to_upper()
	var who := page_label("continuação do recado" if continued else "%s DIZ" % name, 16 if continued else 18, CAPTION_COLOR if continued else Color("8c1f2a"))
	var words := page_label(text, 19, GameTheme.INK)
	words.add_theme_font_override("font", load(HANDWRITING_FONT))
	for label in [who, words]:
		label.custom_minimum_size.x = CONTINUED_TEXT_WIDTH if continued else NOTE_TEXT_WIDTH
		column.add_child(label)
	return note


## Os textos das duas páginas abertas (para o teste da casa).
func visible_texts() -> PackedStringArray:
	var texts := PackedStringArray()
	for page in [_left_page, _right_page]:
		for label in page.find_children("*", "Label", true, false):
			if not label.is_queued_for_deletion() and not label.get_parent().is_queued_for_deletion():
				texts.append(label.text)
	return texts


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
	var detail_label := page_label(detail, 18, CAPTION_COLOR)
	detail_label.custom_minimum_size.x = PAGE_SIZE.x - 140
	column.add_child(detail_label)
	return row
