extends Control
## A folha da carta, desenhada como no app dos pais (`letter_sheet_art.gd`): papel com textura e bordas
## rasgadas, a data no alto, saudação pronta, linha do assunto, o texto, a despedida e a assinatura, na
## letra e na tinta escolhidas. O caderno tem pauta, margem vermelha e furos; o estrelado, céu de noite;
## o botânico, um raminho. As respostas dos personagens vêm em papel timbrado: brasão, nome e lema no
## alto, moldura dourada e o brasão apagado no meio. O selo de cera tem o emblema, e os adesivos ficam
## onde ela colou. A mesma folha serve para escrever e para ler: no correio a carta aparece igual.

signal letter_text_changed
## O texto chegou ao tamanho máximo e o que passou não entrou (a mesa avisa).
signal text_limit_reached

const LetterCatalog = preload("res://scripts/letter_catalog.gd")
const LetterSticker = preload("res://scripts/letter_sticker.gd")
const LetterSheetArt = preload("res://scripts/letter_sheet_art.gd")
const SHEET_SIZE := Vector2(460, 590)
## Margens do texto em % da largura, como no app: o caderno deixa espaço para os furos e a margem.
const NOTEBOOK_MARGIN_LEFT := 0.17
const PLAIN_MARGIN_LEFT := 0.11
const MARGIN_RIGHT := 0.09
const REPLY_MARGIN := 0.11
## Onde começa a primeira linha (a saudação): longe da borda de cima, como numa folha de verdade.
const TOP_MARGIN := 54.0
## Espaço embaixo do texto para o selo e a borda (quase três linhas, como no app).
const BOTTOM_SPACE := 100.0
const MARGIN_LINE_COLOR := Color(0.8, 0.31, 0.35, 0.65)
const RULE_COLOR := Color(0.29, 0.46, 0.71, 0.45)
const GOLD_LINE := Color(0.63, 0.47, 0.18, 0.7)
const LETTERHEAD_NAME_COLOR := Color("6a2420")
const WATERMARK_COLOR := "#4a2a14"
## Sombra de dentro do papel por papel (cor e alcance em px), como o `box-shadow: inset` do app.
const INNER_SHADE := {"pergaminho": [Color(0.39, 0.24, 0.06, 0.55), 70.0], "estrelado": [Color(0, 0, 0.04, 0.5), 56.0]}
const DEFAULT_INNER_SHADE := [Color(0.47, 0.31, 0.12, 0.26), 52.0]
## Selo: 20% da largura, perto do canto de baixo (à esquerda nas dela, à direita nas respostas).
const SEAL_WIDTH := 0.2
const SEAL_TILT := -8.0
## Ela escreve a carta inteira (saudação, texto, despedida e nome), então cabe um pouco mais.
const TEXT_LIMIT := 520
const MAX_STICKERS := 6
## Onde cada adesivo novo cai (em % da folha), antes de ela arrastar: pelos cantos, longe do texto.
const STICKER_SPOTS := [Vector2(84, 9), Vector2(88, 64), Vector2(66, 93), Vector2(10, 40), Vector2(46, 93), Vector2(90, 40)]
const STICKER_TILTS := [-12.0, 9.0, -6.0, 14.0, -16.0, 7.0]

var subject_input: LineEdit
var body_input: TextEdit
var is_read_only := false
var _paper := LetterCatalog.DEFAULT_PAPER
var _is_reply := false
var _seed := "carta"
var _wax_hex := "#a3262a"
var _seal_emblem := "lupa"
var _crest := {}
var _outline := PackedVector2Array()
## O papel e a sombra são polígonos com textura atrás do texto (o rasgado da borda).
var _paper_shape: Polygon2D
var _shadow_shapes: Array[Polygon2D] = []
var _date_label: Label
var _letterhead: HBoxContainer
var _greeting_label: Label
var _signature_label: Label
var _column: VBoxContainer
var _sticker_layer: Control


func _init() -> void:
	custom_minimum_size = SHEET_SIZE
	size = SHEET_SIZE
	pivot_offset = Vector2(SHEET_SIZE.x / 2, 0)
	add_paper_shapes()
	_column = VBoxContainer.new()
	_column.position = Vector2(SHEET_SIZE.x * NOTEBOOK_MARGIN_LEFT, TOP_MARGIN)
	_column.size = Vector2(SHEET_SIZE.x * (1 - NOTEBOOK_MARGIN_LEFT - MARGIN_RIGHT), SHEET_SIZE.y - TOP_MARGIN - BOTTOM_SPACE)
	_column.add_theme_constant_override("separation", 0)
	add_child(_column)
	_letterhead = build_letterhead()
	_column.add_child(_letterhead)
	var under_letterhead := Control.new()
	under_letterhead.custom_minimum_size.y = 14
	_letterhead.visibility_changed.connect(func(): under_letterhead.visible = _letterhead.visible)
	under_letterhead.visible = false
	_column.add_child(under_letterhead)
	_date_label = Label.new()
	_date_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_column.add_child(_date_label)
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


## O papel (com textura) e duas sombras, desenhados atrás de tudo o que a folha desenha.
func add_paper_shapes() -> void:
	for shadow_alpha in [0.16, 0.2]:
		var shadow := Polygon2D.new()
		shadow.color = Color(0, 0, 0, shadow_alpha)
		shadow.show_behind_parent = true
		add_child(shadow)
		_shadow_shapes.append(shadow)
	_paper_shape = Polygon2D.new()
	_paper_shape.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_paper_shape.show_behind_parent = true
	add_child(_paper_shape)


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
		text_limit_reached.emit()
		return
	letter_text_changed.emit()


## O cabeçalho do papel timbrado: brasão, nome do personagem e o lema (só nas respostas).
func build_letterhead() -> HBoxContainer:
	var letterhead := HBoxContainer.new()
	letterhead.add_theme_constant_override("separation", 14)
	letterhead.visible = false
	var crest := TextureRect.new()
	crest.custom_minimum_size = Vector2(58, 58)
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	letterhead.add_child(crest)
	var names := VBoxContainer.new()
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", -2)
	for font_size in [28, 14]:
		var line := Label.new()
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_theme_font_override("font", load("res://fonts/cinzel-600.woff2"))
		line.add_theme_font_size_override("font_size", font_size)
		line.add_theme_color_override("font_color", LETTERHEAD_NAME_COLOR)
		names.add_child(line)
	letterhead.add_child(names)
	return letterhead


## Aplica papel, tinta, letra, selo e os textos prontos (data, saudação e a assinatura inteira).
## `writing` pode trazer `kind: reply` com `letterhead {name, tagline, crest, color}`, e `seed`
## (o id da carta), que decide o rasgado da borda e a forma da cera.
func dress_sheet(writing: Dictionary, state: Dictionary) -> void:
	_paper = writing.get("paper", LetterCatalog.DEFAULT_PAPER)
	_is_reply = writing.get("kind", "") == "reply"
	_seed = str(writing.get("seed", "carta"))
	_wax_hex = str(writing.get("wax", _wax_hex))
	_seal_emblem = str(writing.get("seal_emblem", "lupa"))
	_crest = writing.get("letterhead", {}) if _is_reply else {}
	var ink := LetterCatalog.ink_color(writing.get("ink", ""), _paper, state)
	var font := LetterCatalog.handwriting_font(writing.get("font", ""), _paper, state)
	apply_margins()
	dress_letterhead()
	_date_label.text = writing.get("date", "")
	_date_label.visible = _date_label.text != ""
	_greeting_label.text = writing.get("greeting", "")
	_signature_label.text = writing.get("signature", "")
	_greeting_label.visible = _greeting_label.text != ""
	_signature_label.visible = _signature_label.text != ""
	if not is_read_only:
		body_input.placeholder_text = writing.get("placeholder", "Escreva aqui...")
	var bold := FontVariation.new()
	bold.base_font = font
	bold.variation_embolden = 0.7
	for pair in [[_greeting_label, 26, bold], [_signature_label, 24, font], [_date_label, 17, font]]:
		pair[0].add_theme_font_override("font", pair[2])
		pair[0].add_theme_font_size_override("font_size", pair[1])
		pair[0].add_theme_color_override("font_color", ink)
	_date_label.add_theme_color_override("font_color", Color(ink, 0.8))
	for field in [subject_input, body_input]:
		field.add_theme_font_override("font", font)
		field.add_theme_font_size_override("font_size", 22)
		for color_name in ["font_color", "font_uneditable_color", "font_readonly_color", "caret_color"]:
			field.add_theme_color_override(color_name, ink)
		field.add_theme_color_override("font_placeholder_color", Color(ink, 0.75))
	subject_input.add_theme_font_override("font", bold)
	subject_input.add_theme_font_size_override("font_size", 20)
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
	var subject_label := build_subject_label(subject_input)
	subject_label.visible = subject_label.text != ""
	_column.add_child(subject_label)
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


## Margens do texto como no app: o caderno tem espaço para os furos; as respostas, margem igual dos dois lados.
func apply_margins() -> void:
	var left := REPLY_MARGIN if _is_reply else (NOTEBOOK_MARGIN_LEFT if _paper == "caderno" else PLAIN_MARGIN_LEFT)
	var right := REPLY_MARGIN if _is_reply else MARGIN_RIGHT
	_column.position.x = size.x * left
	_column.size.x = size.x * (1 - left - right)


func dress_letterhead() -> void:
	_letterhead.visible = not _crest.is_empty()
	if _crest.is_empty():
		return
	_letterhead.get_child(0).texture = LetterSheetArt.crest_texture(_crest.get("crest", "estrela"), _crest.get("color", "#8c1f2a"), 116)
	var names := _letterhead.get_child(1)
	names.get_child(0).text = _crest.get("name", "")
	names.get_child(1).text = str(_crest.get("tagline", "")).to_upper()


func _draw() -> void:
	_outline = paper_outline()
	_paper_shape.texture = LetterSheetArt.paper_texture("timbrado" if _is_reply else _paper)
	_paper_shape.polygon = _outline
	_paper_shape.uv = _outline
	for index in _shadow_shapes.size():
		_shadow_shapes[index].polygon = offset_outline(Vector2(0, 12 - index * 6))
	draw_inner_shade()
	if _is_reply:
		draw_letterhead_paper()
	else:
		match _paper:
			"caderno":
				draw_notebook_rules()
			"botanico":
				var sprig := LetterSheetArt.botanic_texture(int(size.x * 0.44))
				draw_texture(sprig, Vector2(0, size.y - sprig.get_height()), Color(1, 1, 1, 0.9))
	draw_wax_seal()


## Borda rasgada como no app: o caderno só rasga do lado da espiral; os outros, dos quatro lados.
func paper_outline() -> PackedVector2Array:
	if _is_reply:
		return LetterSheetArt.torn_outline(size, "resp-" + _seed, ["left", "right", "top", "bottom"], 0.55)
	if _paper == "caderno":
		return LetterSheetArt.torn_outline(size, _seed, ["left"], 0.45)
	return LetterSheetArt.torn_outline(size, _seed, ["left", "right", "top", "bottom"], 0.7)


func offset_outline(offset: Vector2) -> PackedVector2Array:
	var moved := PackedVector2Array()
	for point in _outline:
		moved.append(point + offset)
	return moved


## A sombra de dentro do papel: um pixel por vez, cada vez mais fraca da borda para o meio.
func draw_inner_shade() -> void:
	var shade: Array = INNER_SHADE.get("timbrado" if _is_reply else _paper, DEFAULT_INNER_SHADE)
	var color: Color = shade[0]
	var reach := int(shade[1])
	for inset in reach:
		var strength := pow(1.0 - float(inset) / reach, 3.0) * color.a * 0.09
		draw_rect(Rect2(Vector2(inset, inset) + Vector2(0.5, 0.5), size - Vector2(inset, inset) * 2 - Vector2.ONE), Color(color, strength), false, 1.0)


## Pauta alinhada às linhas do texto: cada linha escrita fica em cima de uma risca. Margem dupla
## vermelha e três furos, como no caderno do app.
func draw_notebook_rules() -> void:
	var line_height := float(body_input.get_line_height())
	var line_y: float = _column.position.y + body_input.position.y + transparent_box().content_margin_top + line_height - 5.0
	while line_y > line_height:
		line_y -= line_height
	while line_y < size.y - 4:
		draw_line(Vector2(0, line_y), Vector2(size.x, line_y), RULE_COLOR, 1.0)
		line_y += line_height
	var margin_x := size.x * 0.135
	draw_line(Vector2(margin_x, 0), Vector2(margin_x, size.y), MARGIN_LINE_COLOR, 1.5)
	draw_line(Vector2(margin_x + 3, 0), Vector2(margin_x + 3, size.y), Color(MARGIN_LINE_COLOR, 0.28), 1.0)
	for hole_y in [0.16, 0.5, 0.84]:
		var hole := Vector2(size.x * 0.05, SHEET_SIZE.y * hole_y)
		draw_circle(hole, 12.5, Color(1, 1, 1, 0.4))
		draw_circle(hole, 11.0, Color(0.1, 0.09, 0.08, 0.66))


## Papel timbrado: moldura dourada dupla, brasão apagado no meio e a linha debaixo do cabeçalho.
func draw_letterhead_paper() -> void:
	var inset := size.x * 0.032
	draw_rect(Rect2(Vector2(inset, inset), size - Vector2(inset, inset) * 2), GOLD_LINE, false, 1.5)
	draw_rect(Rect2(Vector2(inset + 5, inset + 5), size - Vector2(inset + 5, inset + 5) * 2), Color(GOLD_LINE, 0.4), false, 8.0)
	if _crest.is_empty():
		return
	var watermark := LetterSheetArt.crest_texture(_crest.get("crest", "estrela"), WATERMARK_COLOR, int(size.x * 0.62))
	draw_texture(watermark, (Vector2(size.x, SHEET_SIZE.y) - watermark.get_size()) / 2, Color(1, 1, 1, 0.07))
	var under_y := _column.position.y + _letterhead.position.y + _letterhead.size.y + 6
	draw_line(Vector2(_column.position.x, under_y), Vector2(_column.position.x + _column.size.x, under_y), Color(GOLD_LINE, 0.6), 1.0)


func draw_wax_seal() -> void:
	var seal_size := size.x * SEAL_WIDTH
	var seal := LetterSheetArt.wax_seal_texture(_seal_emblem, _wax_hex, _seed, int(seal_size * 2))
	if seal == null:
		return
	var left := size.x * (1 - 0.07) - seal_size if _is_reply else size.x * 0.08
	var center := Vector2(left + seal_size / 2, size.y * 0.97 - seal_size / 2)
	draw_set_transform(center + Vector2(2, 4), deg_to_rad(SEAL_TILT), Vector2.ONE)
	draw_texture_rect(seal, Rect2(-Vector2.ONE * seal_size / 2, Vector2.ONE * seal_size), false, Color(0, 0, 0, 0.35))
	draw_set_transform(center, deg_to_rad(SEAL_TILT), Vector2.ONE)
	draw_texture_rect(seal, Rect2(-Vector2.ONE * seal_size / 2, Vector2.ONE * seal_size), false)
	draw_set_transform(Vector2.ZERO)
