extends VBoxContainer
## Editor de texto simples do relatório, na página do livro: uma pilha de blocos (título, parágrafo,
## desenho, gravação e "acertei?"). Cada bloco tem um "×" para sair, inclusive as seções sugeridas;
## os novos entram logo depois do bloco em que ela está escrevendo.

signal blocks_changed

const GameTheme = preload("res://scripts/game_theme.gd")
const ReportBlocks = preload("res://scripts/report_blocks.gd")
const PAGE_TEXT_WIDTH := 430.0

var _focused_row: Control = null


static func flat_box() -> StyleBoxEmpty:
	var box := StyleBoxEmpty.new()
	box.content_margin_top = 2
	box.content_margin_bottom = 2
	return box


func _init() -> void:
	add_theme_constant_override("separation", 6)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func set_blocks(blocks: Array) -> void:
	for old_row in get_children():
		remove_child(old_row)
		old_row.queue_free()
	_focused_row = null
	for block in blocks:
		add_block(block)
	_focused_row = null


## Põe um bloco depois daquele em que ela está (ou no fim) e devolve a linha criada.
func add_block(block: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.set_meta("block", block)
	var content := build_block_content(block, row)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(content)
	var remove_button := Button.new()
	remove_button.text = "×"
	remove_button.flat = true
	remove_button.tooltip_text = "Tirar esta parte"
	remove_button.focus_mode = Control.FOCUS_NONE
	remove_button.add_theme_font_size_override("font_size", 22)
	remove_button.add_theme_color_override("font_color", Color(ReportBlocks.HEADING_COLOR, 0.55))
	remove_button.add_theme_color_override("font_hover_color", Color("a12c2c"))
	remove_button.pressed.connect(remove_row.bind(row))
	row.add_child(remove_button)
	add_child(row)
	if _focused_row != null and _focused_row.get_parent() == self:
		move_child(row, _focused_row.get_index() + 1)
	_focused_row = row
	blocks_changed.emit()
	return row


func remove_row(row: Control) -> void:
	if _focused_row == row:
		_focused_row = null
	remove_child(row)
	row.queue_free()
	blocks_changed.emit()


func build_block_content(block: Dictionary, row: Control) -> Control:
	match block.get("type", ""):
		"heading":
			return build_heading_field(block, row)
		"text":
			return build_text_field(block, row)
		"result":
			return build_result_choice(block, row)
		"image":
			var texture := ReportBlocks.block_texture(block)
			return ReportBlocks.picture_frame(texture, PAGE_TEXT_WIDTH) if texture != null else ReportBlocks.styled_label("(desenho não encontrado)", 16, ReportBlocks.HEADING_COLOR, PAGE_TEXT_WIDTH, false)
	return ReportBlocks.voice_button(block)


func track_focus(field: Control, row: Control) -> void:
	field.focus_entered.connect(func(): _focused_row = row)


func build_heading_field(block: Dictionary, row: Control) -> LineEdit:
	var heading := LineEdit.new()
	heading.text = str(block.get("text", ""))
	heading.placeholder_text = "Título"
	heading.max_length = 80
	for style_name in ["normal", "focus", "read_only"]:
		heading.add_theme_stylebox_override(style_name, flat_box())
	heading.add_theme_font_size_override("font_size", ReportBlocks.HEADING_FONT_SIZE)
	heading.add_theme_color_override("font_color", ReportBlocks.HEADING_COLOR)
	track_focus(heading, row)
	return heading


func build_text_field(block: Dictionary, row: Control) -> TextEdit:
	var paragraph := TextEdit.new()
	paragraph.text = str(block.get("text", ""))
	paragraph.placeholder_text = str(block.get("hint", "Escreva aqui..."))
	paragraph.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	paragraph.scroll_fit_content_height = true
	paragraph.custom_minimum_size = Vector2(0, 44)
	for style_name in ["normal", "focus", "read_only"]:
		paragraph.add_theme_stylebox_override(style_name, flat_box())
	paragraph.add_theme_font_override("font", ReportBlocks.HANDWRITING_FONT)
	paragraph.add_theme_font_size_override("font_size", ReportBlocks.TEXT_FONT_SIZE)
	paragraph.add_theme_color_override("font_color", ReportBlocks.NOTEBOOK_INK)
	paragraph.add_theme_color_override("font_placeholder_color", Color(ReportBlocks.NOTEBOOK_INK, 0.4))
	track_focus(paragraph, row)
	return paragraph


## As três respostas lado a lado; a escolhida fica dourada (tocar de novo desmarca).
func build_result_choice(block: Dictionary, row: Control) -> HBoxContainer:
	var choice_row := HBoxContainer.new()
	var group := ButtonGroup.new()
	group.allow_unpress = true
	for value in ReportBlocks.RESULT_LABELS:
		var option := Button.new()
		option.text = ReportBlocks.RESULT_LABELS[value]
		option.toggle_mode = true
		option.button_group = group
		option.button_pressed = block.get("value", "") == value
		option.set_meta("result_value", value)
		option.add_theme_font_size_override("font_size", 16)
		option.add_theme_stylebox_override("pressed", GameTheme.flat_box(GameTheme.GOLD, 10, 12, 6))
		for color_name in ["font_pressed_color", "font_hover_pressed_color"]:
			option.add_theme_color_override(color_name, GameTheme.INK)
		option.focus_entered.connect(func(): _focused_row = row)
		choice_row.add_child(option)
	return choice_row


## Os blocos como o núcleo recebe: textos lidos dos campos, mídias em data URL.
func payload_blocks() -> Array:
	var blocks: Array = []
	for row in get_children():
		if row.is_queued_for_deletion():
			continue
		var block: Dictionary = row.get_meta("block").duplicate()
		var content: Control = row.get_child(0)
		match block.get("type", ""):
			"heading", "text":
				block["text"] = content.text.strip_edges()
				block.erase("hint")
			"result":
				var pressed: Array = content.get_children().filter(func(option): return option.button_pressed)
				block["value"] = pressed[0].get_meta("result_value") if not pressed.is_empty() else ""
		blocks.append(block)
	return blocks


## Se ela já escreveu algum parágrafo (os títulos sugeridos não contam).
func has_written_text() -> bool:
	return payload_blocks().any(func(block): return block.get("type", "") == "text" and str(block.get("text", "")) != "")


## Primeiro parágrafo vazio, para o cursor já começar nele.
func focus_first_paragraph() -> void:
	for row in get_children():
		if row.get_meta("block").get("type", "") == "text":
			row.get_child(0).grab_focus()
			return
