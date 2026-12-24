extends RefCounted
## As linhas do editor do relatório, uma por bloco. Título e parágrafo são campos sem moldura que
## se comportam como num documento: Enter abre o próximo parágrafo (o texto depois do cursor vai
## junto) e Backspace no começo junta com o parágrafo de cima ou apaga o bloco vazio. Desenho,
## gravação e "acertei?" têm um "×" para sair.

const GameTheme = preload("res://scripts/game_theme.gd")
const ReportBlocks = preload("res://scripts/report_blocks.gd")
const BookSpread = preload("res://scripts/book_spread.gd")
const REMOVE_COLOR := Color("a12c2c")


static func is_text_row(row: Control) -> bool:
	return row.get_meta("block").get("type", "") in ["heading", "text"]


## Linha do bloco; `editor` é o editor do relatório (recebe foco, mudanças e pedidos de blocos).
static func build_row(block: Dictionary, editor) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.x = BookSpread.TEXT_WIDTH
	row.set_meta("block", block)
	var content: Control
	match block.get("type", ""):
		"heading", "text":
			content = build_text_field(block, row, editor)
		"result":
			content = build_result_choice(block, row, editor)
		"image":
			var texture := ReportBlocks.block_texture(block)
			content = ReportBlocks.picture_frame(texture, BookSpread.TEXT_WIDTH - 50) if texture != null else ReportBlocks.styled_label("(desenho não encontrado)", 16, ReportBlocks.HEADING_COLOR, BookSpread.TEXT_WIDTH - 50, false)
		_:
			content = ReportBlocks.voice_button(block)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(content)
	if block.get("type", "") in ["image", "audio"]:
		row.add_child(build_remove_button(row, editor))
	return row


static func build_remove_button(row: Control, editor) -> Button:
	var remove_button := Button.new()
	remove_button.text = "×"
	remove_button.flat = true
	remove_button.tooltip_text = "Tirar do relatório"
	remove_button.focus_mode = Control.FOCUS_NONE
	remove_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	remove_button.add_theme_font_size_override("font_size", 22)
	remove_button.add_theme_color_override("font_color", Color(ReportBlocks.HEADING_COLOR, 0.6))
	remove_button.add_theme_color_override("font_hover_color", REMOVE_COLOR)
	remove_button.pressed.connect(editor.remove_row.bind(row))
	return remove_button


static func plain_box() -> StyleBoxEmpty:
	var box := StyleBoxEmpty.new()
	box.content_margin_top = 2
	box.content_margin_bottom = 2
	return box


## Título ou parágrafo: o mesmo campo de várias linhas, com letra de título ou de caderno.
static func build_text_field(block: Dictionary, row: Control, editor) -> TextEdit:
	var heading: bool = block.get("type", "") == "heading"
	var field := TextEdit.new()
	field.text = str(block.get("text", ""))
	field.placeholder_text = "Título" if heading else str(block.get("hint", "Escreva aqui..."))
	field.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	field.scroll_fit_content_height = true
	field.custom_minimum_size = Vector2(0, 36)
	for style_name in ["normal", "focus", "read_only"]:
		field.add_theme_stylebox_override(style_name, plain_box())
	if not heading:
		field.add_theme_font_override("font", ReportBlocks.HANDWRITING_FONT)
	field.add_theme_font_size_override("font_size", ReportBlocks.HEADING_FONT_SIZE if heading else ReportBlocks.TEXT_FONT_SIZE)
	var ink := ReportBlocks.HEADING_COLOR if heading else ReportBlocks.NOTEBOOK_INK
	field.add_theme_color_override("font_color", ink)
	field.add_theme_color_override("font_placeholder_color", Color(ink, 0.75))
	field.add_theme_color_override("caret_color", ink)
	field.focus_entered.connect(editor.note_focus.bind(row))
	field.text_changed.connect(editor.note_text_changed)
	field.gui_input.connect(on_text_key.bind(field, row, editor))
	return field


static func on_text_key(event: InputEvent, field: TextEdit, row: Control, editor) -> void:
	if not event is InputEventKey or not event.pressed:
		return
	if event.keycode in [KEY_ENTER, KEY_KP_ENTER] and not event.shift_pressed:
		field.accept_event()
		split_at_caret(field, row, editor)
	elif event.keycode == KEY_BACKSPACE and caret_index(field) == 0 and not field.has_selection():
		field.accept_event()
		join_with_previous(field, row, editor)


## Enter: o texto depois do cursor vira um parágrafo novo logo abaixo.
static func split_at_caret(field: TextEdit, row: Control, editor) -> void:
	var index := caret_index(field)
	var after := field.text.substr(index)
	field.text = field.text.substr(0, index)
	editor.note_focus(row)
	var new_row: Control = editor.add_block({"type": "text", "text": after})
	editor.relayout()
	focus_row(new_row, 0)


## Backspace no começo: bloco vazio sai; parágrafo com texto se junta ao título ou parágrafo de cima.
static func join_with_previous(field: TextEdit, row: Control, editor) -> void:
	var previous: Control = editor.row_before(row)
	if field.text == "":
		editor.remove_row(row)
		editor.relayout()
		if previous != null and is_text_row(previous):
			focus_row(previous, -1)
		return
	if previous == null or not is_text_row(previous):
		return
	var previous_field: TextEdit = previous.get_child(0)
	var join_index := previous_field.text.length()
	previous_field.text += field.text
	editor.remove_row(row)
	editor.relayout()
	focus_row(previous, join_index)


## As três respostas lado a lado; a escolhida fica dourada (tocar de novo desmarca).
static func build_result_choice(block: Dictionary, row: Control, editor) -> VBoxContainer:
	var column := VBoxContainer.new()
	var question_line := HBoxContainer.new()
	column.add_child(question_line)
	var question := ReportBlocks.styled_label(ReportBlocks.RESULT_QUESTION, 18, ReportBlocks.HEADING_COLOR, 0, false)
	question.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	question_line.add_child(question)
	question_line.add_child(build_remove_button(row, editor))
	var choice_row := HBoxContainer.new()
	column.add_child(choice_row)
	var group := ButtonGroup.new()
	group.allow_unpress = true
	for value in ReportBlocks.RESULT_LABELS:
		var option := Button.new()
		option.text = ReportBlocks.RESULT_LABELS[value]
		option.toggle_mode = true
		option.button_group = group
		option.button_pressed = block.get("value", "") == value
		option.set_meta("result_value", value)
		option.add_theme_font_size_override("font_size", 18)
		option.add_theme_stylebox_override("pressed", GameTheme.flat_box(GameTheme.GOLD, 10, 12, 6))
		for color_name in ["font_pressed_color", "font_hover_pressed_color"]:
			option.add_theme_color_override(color_name, GameTheme.INK)
		option.focus_entered.connect(editor.note_focus.bind(row))
		choice_row.add_child(option)
	return column


## O bloco da linha com o que está escrito ou marcado agora.
static func read_block(row: Control) -> Dictionary:
	var block: Dictionary = row.get_meta("block").duplicate()
	var content: Control = row.get_child(0)
	match block.get("type", ""):
		"heading", "text":
			block["text"] = content.text
		"result":
			var options: Array = content.get_child(1).get_children()
			var pressed: Array = options.filter(func(option): return option.button_pressed)
			block["value"] = pressed[0].get_meta("result_value") if not pressed.is_empty() else ""
	return block


static func caret_index(field: TextEdit) -> int:
	var index := 0
	for line in field.get_caret_line():
		index += field.get_line(line).length() + 1
	return index + field.get_caret_column()


## Põe o cursor no bloco, na posição `index` do texto (-1 é o fim).
static func focus_row(row: Control, index: int) -> void:
	var content: Control = row.get_child(0)
	if not content.is_inside_tree():
		return
	content.grab_focus()
	if content is TextEdit:
		var full_text: String = content.text
		var target := full_text.length() if index < 0 else mini(index, full_text.length())
		var before := full_text.substr(0, target)
		content.set_caret_line(before.count("\n"))
		content.set_caret_column(before.length() - (before.rfind("\n") + 1))


## Onde está o cursor se ela está escrevendo nesta linha; -1 se não está.
static func focused_caret(row: Control) -> int:
	if row.get_child_count() == 0:
		return -1
	var content: Control = row.get_child(0)
	return caret_index(content) if content is TextEdit and content.has_focus() else -1
