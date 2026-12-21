extends PanelContainer
## Uma carta na conversa do correio: a folha no papel, na tinta e na letra dela, do tamanho do
## texto. As recebidas ficam à esquerda; as que ela escreveu, à direita, com "esperando resposta".

const LetterCatalog = preload("res://scripts/letter_catalog.gd")
const HouseCloseupEntries = preload("res://scripts/house_closeup_entries.gd")
const CARD_WIDTH := 520.0
const FOOTER_COLOR := Color("8a7560")

var _labels: Array = []


## `writing` vem de `MailConversations.letter_writing`; `footer` é a data e, nas dela, a situação.
func show_letter(writing: Dictionary, footer: String, state: Dictionary) -> void:
	custom_minimum_size = Vector2(CARD_WIDTH, 0)
	var paper: String = writing.get("paper", LetterCatalog.DEFAULT_PAPER)
	var paper_style := StyleBoxFlat.new()
	paper_style.bg_color = LetterCatalog.paper_color(paper)
	paper_style.set_corner_radius_all(4)
	paper_style.set_content_margin_all(22)
	paper_style.shadow_color = Color(0, 0, 0, 0.3)
	paper_style.shadow_size = 5
	paper_style.shadow_offset = Vector2(2, 3)
	add_theme_stylebox_override("panel", paper_style)
	var ink := LetterCatalog.ink_color(writing.get("ink", ""), paper, state)
	var font := LetterCatalog.handwriting_font(writing.get("font", ""), paper, state)
	var column := VBoxContainer.new()
	add_child(column)
	for part in [["subject", 15, false], ["greeting", 22, true], ["body", 21, true], ["signature", 20, true]]:
		var text: String = writing.get(part[0], "")
		if text != "":
			column.add_child(card_label(text.to_upper() if part[0] == "subject" else text, part[1], ink if part[2] else Color(ink, 0.6), font if part[2] else null))
	_labels.back().horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var footer_label := card_label(footer, 14, FOOTER_COLOR if paper != "estrelado" else Color(1, 1, 1, 0.6), null)
	footer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(footer_label)


func card_label(text: String, font_size: int, color: Color, font: Font) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(CARD_WIDTH - 44, 0)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if font != null:
		label.add_theme_font_override("font", font)
	_labels.append(label)
	return label


func card_text() -> String:
	return "\n".join(PackedStringArray(_labels.map(func(label): return label.text)))


static func footer_for(item: Dictionary) -> String:
	var day := HouseCloseupEntries.format_day(item.get("at", ""))
	if item["kind"] != "sent":
		return day
	var replied: bool = item["letter"].get("status", "") == "respondida"
	return "%s  ·  %s" % [day, "respondida" if replied else "esperando resposta"]
