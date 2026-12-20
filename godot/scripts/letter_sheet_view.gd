extends PanelContainer
## Folha de carta desenhada no jogo: papel do catálogo, saudação, texto, despedida e assinatura na
## letra e na tinta escolhidas. Usada no correio (leitura) e na mesa (prévia da carta).

const LetterCatalog = preload("res://scripts/letter_catalog.gd")
const SHEET_SIZE := Vector2(420, 560)
## Tamanho da letra do texto pelo comprimento, para a folha caber sem rolar (como `fitSheetText` no app).
const BODY_FONT_STEPS := [[260, 24], [380, 21], [520, 18], [100000, 16]]

var _paper_style := StyleBoxFlat.new()
var _greeting_label: Label
var _body_label: Label
var _closing_label: Label
var _signature_label: Label


func _init() -> void:
	custom_minimum_size = SHEET_SIZE
	clip_contents = true
	_paper_style.set_corner_radius_all(4)
	_paper_style.set_content_margin_all(28)
	_paper_style.shadow_color = Color(0, 0, 0, 0.25)
	_paper_style.shadow_size = 8
	add_theme_stylebox_override("panel", _paper_style)
	var sheet_column := VBoxContainer.new()
	sheet_column.add_theme_constant_override("separation", 10)
	add_child(sheet_column)
	_greeting_label = add_sheet_label(sheet_column)
	_body_label = add_sheet_label(sheet_column)
	_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_closing_label = add_sheet_label(sheet_column)
	_signature_label = add_sheet_label(sheet_column)
	_signature_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func add_sheet_label(sheet_column: VBoxContainer) -> Label:
	var sheet_label := Label.new()
	sheet_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sheet_label.custom_minimum_size = Vector2(SHEET_SIZE.x - 60, 0)
	sheet_column.add_child(sheet_label)
	return sheet_label


## `writing`: {paper, ink, font, greeting, body, closing, signature} (ids do catálogo e textos prontos).
func show_letter_sheet(writing: Dictionary, state: Dictionary) -> void:
	var paper: String = writing.get("paper", LetterCatalog.DEFAULT_PAPER)
	_paper_style.bg_color = LetterCatalog.paper_color(paper)
	var ink := LetterCatalog.ink_color(writing.get("ink", ""), paper, state)
	var font := LetterCatalog.handwriting_font(writing.get("font", ""), paper, state)
	var body_size := body_font_size(str(writing.get("body", "")).length())
	for pair in [[_greeting_label, "greeting", body_size + 2], [_body_label, "body", body_size], [_closing_label, "closing", body_size], [_signature_label, "signature", body_size + 4]]:
		var sheet_label: Label = pair[0]
		sheet_label.text = writing.get(pair[1], "")
		sheet_label.visible = sheet_label.text != ""
		sheet_label.add_theme_font_override("font", font)
		sheet_label.add_theme_font_size_override("font_size", pair[2])
		sheet_label.add_theme_color_override("font_color", ink)


static func body_font_size(text_length: int) -> int:
	for step in BODY_FONT_STEPS:
		if text_length <= step[0]:
			return step[1]
	return BODY_FONT_STEPS[-1][1]


func letter_body_text() -> String:
	return _body_label.text
