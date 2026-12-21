extends Control
## Folha em que a aluna escreve a carta direto no papel, como no app antigo: saudação pronta, linha do
## assunto, o texto, "Com carinho" e a assinatura, na letra e na tinta escolhidas. O caderno tem
## pauta e margem vermelha; o papel estrelado, estrelinhas. O selo de cera fica no canto de baixo.

signal letter_text_changed

const LetterCatalog = preload("res://scripts/letter_catalog.gd")
const SHEET_SIZE := Vector2(460, 590)
const MARGIN_LEFT := 74.0
const MARGIN_RIGHT := 34.0
const FIRST_LINE_Y := 58.0
const MARGIN_LINE_COLOR := Color("e07a7a")
const RULE_COLOR := Color("b9c7e6")
const SEAL_CENTER := Vector2(78, 532)
const SEAL_RADIUS := 30.0
const TEXT_LIMIT := 420

var subject_input: LineEdit
var body_input: TextEdit
var _paper := LetterCatalog.DEFAULT_PAPER
var _paper_color := LetterCatalog.paper_color(LetterCatalog.DEFAULT_PAPER)
var _wax_color := Color("a3262a")
var _greeting_label: Label
var _signature_label: Label


func _init() -> void:
	custom_minimum_size = SHEET_SIZE
	size = SHEET_SIZE
	pivot_offset = Vector2(SHEET_SIZE.x / 2, 0)
	var column := VBoxContainer.new()
	column.position = Vector2(MARGIN_LEFT, FIRST_LINE_Y - 40)
	column.size = Vector2(SHEET_SIZE.x - MARGIN_LEFT - MARGIN_RIGHT, SHEET_SIZE.y - 130)
	column.add_theme_constant_override("separation", 0)
	add_child(column)
	_greeting_label = Label.new()
	column.add_child(_greeting_label)
	subject_input = build_flat_line_edit()
	column.add_child(subject_input)
	body_input = build_flat_text_edit()
	column.add_child(body_input)
	body_input.resized.connect(queue_redraw)
	_signature_label = Label.new()
	_signature_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(_signature_label)


static func transparent_box() -> StyleBoxEmpty:
	var box := StyleBoxEmpty.new()
	box.content_margin_top = 2
	box.content_margin_bottom = 2
	return box


func build_flat_line_edit() -> LineEdit:
	var line_edit := LineEdit.new()
	line_edit.placeholder_text = "Assunto da carta"
	line_edit.max_length = 80
	for style_name in ["normal", "focus", "read_only"]:
		line_edit.add_theme_stylebox_override(style_name, transparent_box())
	line_edit.text_changed.connect(func(_text): letter_text_changed.emit())
	return line_edit


func build_flat_text_edit() -> TextEdit:
	var text_edit := TextEdit.new()
	text_edit.placeholder_text = "Escreva aqui..."
	text_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	text_edit.scroll_fit_content_height = false
	text_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for style_name in ["normal", "focus", "read_only"]:
		text_edit.add_theme_stylebox_override(style_name, transparent_box())
	text_edit.add_theme_constant_override("line_spacing", 8)
	text_edit.text_changed.connect(_on_body_changed)
	return text_edit


func _on_body_changed() -> void:
	if body_input.text.length() > TEXT_LIMIT:
		body_input.text = body_input.text.substr(0, TEXT_LIMIT)
		body_input.set_caret_line(body_input.get_line_count() - 1)
		body_input.set_caret_column(body_input.get_line(body_input.get_line_count() - 1).length())
	letter_text_changed.emit()


## Aplica papel, tinta, letra, selo e os textos prontos (saudação e assinatura).
func dress_sheet(writing: Dictionary, state: Dictionary) -> void:
	_paper = writing.get("paper", LetterCatalog.DEFAULT_PAPER)
	_paper_color = LetterCatalog.paper_color(_paper)
	_wax_color = writing.get("wax", _wax_color)
	var ink := LetterCatalog.ink_color(writing.get("ink", ""), _paper, state)
	var font := LetterCatalog.handwriting_font(writing.get("font", ""), _paper, state)
	_greeting_label.text = writing.get("greeting", "")
	_signature_label.text = "Com carinho, %s" % writing.get("signature", "")
	for pair in [[_greeting_label, 26], [_signature_label, 24]]:
		pair[0].add_theme_font_override("font", font)
		pair[0].add_theme_font_size_override("font_size", pair[1])
		pair[0].add_theme_color_override("font_color", ink)
	for field in [subject_input, body_input]:
		field.add_theme_font_override("font", font)
		field.add_theme_font_size_override("font_size", 22)
		field.add_theme_color_override("font_color", ink)
		field.add_theme_color_override("font_placeholder_color", Color(ink, 0.45))
		field.add_theme_color_override("caret_color", ink)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2(6, 8), SHEET_SIZE), Color(0, 0, 0, 0.28))
	draw_rect(Rect2(Vector2.ZERO, SHEET_SIZE), _paper_color)
	match _paper:
		"caderno":
			draw_notebook_rules()
		"estrelado":
			draw_star_specks()
		_:
			draw_rect(Rect2(Vector2(14, 14), SHEET_SIZE - Vector2(28, 28)), _paper_color.darkened(0.12), false, 2.0)
	draw_wax_seal()


## Pauta alinhada às linhas do texto: cada linha escrita fica em cima de uma risca.
func draw_notebook_rules() -> void:
	var line_height := float(body_input.get_line_height())
	var line_y: float = body_input.get_parent().position.y + body_input.position.y + transparent_box().content_margin_top + line_height - 5.0
	while line_y > line_height:
		line_y -= line_height
	while line_y < SHEET_SIZE.y - 20:
		draw_line(Vector2(0, line_y), Vector2(SHEET_SIZE.x, line_y), RULE_COLOR, 1.0)
		line_y += line_height
	draw_line(Vector2(MARGIN_LEFT - 14, 0), Vector2(MARGIN_LEFT - 14, SHEET_SIZE.y), MARGIN_LINE_COLOR, 2.0)
	for hole_y in [SHEET_SIZE.y * 0.15, SHEET_SIZE.y * 0.5, SHEET_SIZE.y * 0.85]:
		draw_circle(Vector2(26, hole_y), 9.0, Color(0, 0, 0, 0.18))


func draw_star_specks() -> void:
	for speck_index in 46:
		var speck := Vector2((speck_index * 97) % int(SHEET_SIZE.x), (speck_index * 61) % int(SHEET_SIZE.y))
		draw_circle(speck, 1.0 + speck_index % 3 * 0.6, Color(1, 0.95, 0.75, 0.55))


func draw_wax_seal() -> void:
	draw_circle(SEAL_CENTER + Vector2(3, 4), SEAL_RADIUS, Color(0, 0, 0, 0.25))
	draw_circle(SEAL_CENTER, SEAL_RADIUS, _wax_color)
	draw_arc(SEAL_CENTER, SEAL_RADIUS * 0.68, 0, TAU, 32, _wax_color.darkened(0.3), 3.0)
	draw_circle(SEAL_CENTER + Vector2(-9, -10), 6.0, _wax_color.lightened(0.25))
