extends Control
## A folha da carta, como no app antigo: saudação pronta, linha do assunto, o texto, a despedida e
## a assinatura, na letra e na tinta escolhidas. O caderno tem pauta e margem vermelha; o papel
## estrelado, estrelinhas. O selo de cera fica no canto de baixo e os adesivos, onde ela colou.
## A mesma folha serve para escrever e para ler: no correio a carta aparece igual a quando foi feita.

signal letter_text_changed

const LetterCatalog = preload("res://scripts/letter_catalog.gd")
const LetterSticker = preload("res://scripts/letter_sticker.gd")
const SHEET_SIZE := Vector2(460, 590)
const MARGIN_LEFT := 74.0
const MARGIN_RIGHT := 34.0
## Onde começa a primeira linha (a saudação): longe da borda de cima, como numa folha de verdade.
const TOP_MARGIN := 54.0
## Espaço embaixo do texto para o selo e a borda.
const BOTTOM_SPACE := 72.0
const MARGIN_LINE_COLOR := Color("e07a7a")
const RULE_COLOR := Color("b9c7e6")
const SEAL_FROM_BOTTOM := Vector2(78, 58)
const SEAL_RADIUS := 30.0
const TEXT_LIMIT := 420
const MAX_STICKERS := 6
## Onde cada adesivo novo cai (em % da folha), antes de ela arrastar: pelos cantos, longe do texto.
const STICKER_SPOTS := [Vector2(84, 9), Vector2(88, 64), Vector2(66, 93), Vector2(10, 40), Vector2(46, 93), Vector2(90, 40)]
const STICKER_TILTS := [-12.0, 9.0, -6.0, 14.0, -16.0, 7.0]

var subject_input: LineEdit
var body_input: TextEdit
var is_read_only := false
var _paper := LetterCatalog.DEFAULT_PAPER
var _paper_color := LetterCatalog.paper_color(LetterCatalog.DEFAULT_PAPER)
var _wax_color := Color("a3262a")
var _greeting_label: Label
var _signature_label: Label
var _column: VBoxContainer
var _sticker_layer: Control


func _init() -> void:
	custom_minimum_size = SHEET_SIZE
	size = SHEET_SIZE
	pivot_offset = Vector2(SHEET_SIZE.x / 2, 0)
	_column = VBoxContainer.new()
	_column.position = Vector2(MARGIN_LEFT, TOP_MARGIN)
	_column.size = Vector2(SHEET_SIZE.x - MARGIN_LEFT - MARGIN_RIGHT, SHEET_SIZE.y - TOP_MARGIN - BOTTOM_SPACE)
	_column.add_theme_constant_override("separation", 0)
	add_child(_column)
	_greeting_label = Label.new()
	_column.add_child(_greeting_label)
	subject_input = build_flat_line_edit()
	_column.add_child(subject_input)
	body_input = build_flat_text_edit()
	_column.add_child(body_input)
	body_input.resized.connect(queue_redraw)
	_signature_label = Label.new()
	_signature_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_column.add_child(_signature_label)
	_sticker_layer = Control.new()
	_sticker_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sticker_layer.size = SHEET_SIZE
	add_child(_sticker_layer)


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


## Aplica papel, tinta, letra, selo e os textos prontos (saudação e a linha da assinatura inteira).
func dress_sheet(writing: Dictionary, state: Dictionary) -> void:
	_paper = writing.get("paper", LetterCatalog.DEFAULT_PAPER)
	_paper_color = LetterCatalog.paper_color(_paper)
	_wax_color = writing.get("wax", _wax_color)
	var ink := LetterCatalog.ink_color(writing.get("ink", ""), _paper, state)
	var font := LetterCatalog.handwriting_font(writing.get("font", ""), _paper, state)
	_greeting_label.text = writing.get("greeting", "")
	_signature_label.text = writing.get("signature", "")
	for pair in [[_greeting_label, 26], [_signature_label, 24]]:
		pair[0].add_theme_font_override("font", font)
		pair[0].add_theme_font_size_override("font_size", pair[1])
		pair[0].add_theme_color_override("font_color", ink)
	for field in [subject_input, body_input]:
		field.add_theme_font_override("font", font)
		field.add_theme_font_size_override("font_size", 22)
		for color_name in ["font_color", "font_uneditable_color", "font_readonly_color", "caret_color"]:
			field.add_theme_color_override(color_name, ink)
		field.add_theme_color_override("font_placeholder_color", Color(ink, 0.45))
	queue_redraw()


## Mostra uma carta já escrita, só para ler: mesma folha, mesmas medidas, sem cursor nem dicas.
## Uma carta mais comprida que a folha faz a folha crescer para baixo, sem barra de rolagem, e um
## assunto comprido quebra a linha em vez de ser cortado.
func show_written_letter(writing: Dictionary, state: Dictionary) -> void:
	is_read_only = true
	dress_sheet(writing, state)
	subject_input.text = writing.get("subject", "")
	body_input.text = writing.get("body", "")
	body_input.placeholder_text = ""
	for field in [subject_input, body_input]:
		field.editable = false
		field.mouse_filter = Control.MOUSE_FILTER_IGNORE
		field.focus_mode = Control.FOCUS_NONE
	subject_input.visible = false
	_column.add_child(build_subject_label(subject_input))
	_column.move_child(_column.get_child(_column.get_child_count() - 1), subject_input.get_index())
	set_stickers(writing.get("stickers", []))
	fit_height_to_text()


## O assunto como texto que quebra a linha, na mesma letra, tamanho e tinta da linha de escrever.
static func build_subject_label(field: LineEdit) -> Label:
	var subject_label := Label.new()
	subject_label.text = field.text
	subject_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subject_label.add_theme_font_override("font", field.get_theme_font("font"))
	subject_label.add_theme_font_size_override("font_size", field.get_theme_font_size("font_size"))
	subject_label.add_theme_color_override("font_color", field.get_theme_color("font_uneditable_color"))
	return subject_label


## Mede o texto já quebrado na largura da folha (só dá depois de entrar na tela) e estica a folha.
func fit_height_to_text() -> void:
	if not is_inside_tree():
		await tree_entered
	for _frame in 2:
		await get_tree().process_frame
	body_input.custom_minimum_size.y = body_input.get_total_visible_line_count() * body_input.get_line_height() + 4
	var needed := _column.position.y + _column.get_combined_minimum_size().y + BOTTOM_SPACE
	var sheet_height := maxf(SHEET_SIZE.y, needed)
	custom_minimum_size = Vector2(SHEET_SIZE.x, sheet_height)
	size = custom_minimum_size
	_column.size.y = sheet_height - TOP_MARGIN - BOTTOM_SPACE
	_sticker_layer.size = size
	for sticker in _sticker_layer.get_children():
		sticker.place_at_percent(sticker.get_meta("percent"), size)
	queue_redraw()


## Os textos da folha, de cima para baixo (para o teste da casa).
func sheet_texts() -> PackedStringArray:
	return PackedStringArray([_greeting_label.text, subject_input.text, body_input.text, _signature_label.text])


## Adesivos no formato do núcleo: `[{id, x, y, rot}]`, posição do centro em % da folha.
func stickers() -> Array:
	var placed := []
	for sticker in _sticker_layer.get_children():
		if sticker.is_queued_for_deletion():
			continue
		var percent: Vector2 = sticker.center_percent(size)
		placed.append({"id": sticker.sticker_id, "x": snappedf(percent.x, 0.1), "y": snappedf(percent.y, 0.1), "rot": sticker.tilt})
	return placed


func set_stickers(list: Array) -> void:
	for old_sticker in _sticker_layer.get_children():
		_sticker_layer.remove_child(old_sticker)
		old_sticker.queue_free()
	for item in list:
		if item is Dictionary and LetterSticker.sticker_texture(str(item.get("id", ""))) != null:
			place_sticker(str(item["id"]), Vector2(float(item.get("x", 50)), float(item.get("y", 50))), float(item.get("rot", 0)))


## Cola um adesivo novo num canto livre. Devolve falso quando já tem o máximo.
func add_sticker(sticker_id: String) -> bool:
	var count := stickers().size()
	if count >= MAX_STICKERS:
		return false
	place_sticker(sticker_id, STICKER_SPOTS[count], STICKER_TILTS[count])
	letter_text_changed.emit()
	return true


func place_sticker(sticker_id: String, percent: Vector2, tilt: float) -> void:
	var sticker := LetterSticker.new()
	sticker.setup(sticker_id, tilt, not is_read_only)
	sticker.set_meta("percent", percent)
	_sticker_layer.add_child(sticker)
	sticker.place_at_percent(percent, size)
	sticker.sticker_moved.connect(func(): letter_text_changed.emit())
	sticker.sticker_removed.connect(func():
		sticker.queue_free()
		letter_text_changed.emit())


func _draw() -> void:
	draw_rect(Rect2(Vector2(6, 8), size), Color(0, 0, 0, 0.28))
	draw_rect(Rect2(Vector2.ZERO, size), _paper_color)
	match _paper:
		"caderno":
			draw_notebook_rules()
		"estrelado":
			draw_star_specks()
		_:
			draw_rect(Rect2(Vector2(14, 14), size - Vector2(28, 28)), _paper_color.darkened(0.12), false, 2.0)
	draw_wax_seal()


## Pauta alinhada às linhas do texto: cada linha escrita fica em cima de uma risca.
func draw_notebook_rules() -> void:
	var line_height := float(body_input.get_line_height())
	var line_y: float = _column.position.y + body_input.position.y + transparent_box().content_margin_top + line_height - 5.0
	while line_y > line_height:
		line_y -= line_height
	while line_y < size.y - 20:
		draw_line(Vector2(0, line_y), Vector2(size.x, line_y), RULE_COLOR, 1.0)
		line_y += line_height
	draw_line(Vector2(MARGIN_LEFT - 14, 0), Vector2(MARGIN_LEFT - 14, size.y), MARGIN_LINE_COLOR, 2.0)
	for hole_y in [size.y * 0.15, size.y * 0.5, size.y * 0.85]:
		draw_circle(Vector2(26, hole_y), 9.0, Color(0, 0, 0, 0.18))


func draw_star_specks() -> void:
	for speck_index in int(46 * size.y / SHEET_SIZE.y):
		var speck := Vector2((speck_index * 97) % int(size.x), (speck_index * 61) % int(size.y))
		draw_circle(speck, 1.0 + speck_index % 3 * 0.6, Color(1, 0.95, 0.75, 0.55))


func draw_wax_seal() -> void:
	var seal_center := Vector2(SEAL_FROM_BOTTOM.x, size.y - SEAL_FROM_BOTTOM.y)
	draw_circle(seal_center + Vector2(3, 4), SEAL_RADIUS, Color(0, 0, 0, 0.25))
	draw_circle(seal_center, SEAL_RADIUS, _wax_color)
	draw_arc(seal_center, SEAL_RADIUS * 0.68, 0, TAU, 32, _wax_color.darkened(0.3), 3.0)
	draw_circle(seal_center + Vector2(-9, -10), 6.0, _wax_color.lightened(0.25))
