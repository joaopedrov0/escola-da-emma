extends CanvasLayer
## Painel "de perto" de um objeto da casa. Mostra uma lista (setas para escolher) e o texto do item
## escolhido, ou só um texto quando o objeto tem uma entrada. PgUp/PgDn rolam o texto; Esc (ou E) fecha.
## Numa missão do mural, Enter (ou o botão) abre a cena dela. Entradas no formato de `house_closeup_entries.gd`.

signal closeup_closed
## A aluna escreveu uma pergunta no campo do mural e apertou Enter ou "Pregar no mural".
signal question_pinned(question_text: String)
## A aluna quer ver a cena da missão escolhida no mural.
signal mission_scene_requested(mission_id: String)

const PANEL_BACKGROUND_COLOR := Color("fdf6e3")
const PANEL_BORDER_COLOR := Color("8b5a2b")
const TITLE_COLOR := Color("5b3a1e")
const BODY_COLOR := Color("3b2a1d")
const HEADING_COLOR := Color("8b5a2b")
const HINT_COLOR := Color("8a7560")
const SELECTED_ENTRY_COLOR := Color("8b5a2b")
const HEADING_BACKGROUND_COLOR := Color("e9dcc0")
const CORK_COLOR := Color("c8955b")
const CARD_SIZE := Vector2(1080, 600)
const ENTRY_LIST_WIDTH := 360.0

var is_closeup_open := false

var _closeup_root: Control
var _title_label: Label
var _entry_list: ItemList
var _detail_scroll: ScrollContainer
var _detail_label: Label
var _close_hint: Label
var _entries: Array = []
var _question_row: HBoxContainer
var _question_input: LineEdit
var _scene_button: Button


func _ready() -> void:
	layer = 10
	_closeup_root = Control.new()
	_closeup_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_closeup_root)
	_closeup_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim_backdrop := ColorRect.new()
	dim_backdrop.color = Color(0, 0, 0, 0.45)
	_closeup_root.add_child(dim_backdrop)
	dim_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center_box := CenterContainer.new()
	_closeup_root.add_child(center_box)
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_box.add_child(build_closeup_card())
	_closeup_root.visible = false


func build_closeup_card() -> PanelContainer:
	var closeup_card := PanelContainer.new()
	closeup_card.custom_minimum_size = CARD_SIZE
	# O mural é um quadro de cortiça com moldura de madeira; lista e texto ficam em folhas presas nele.
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = CORK_COLOR
	card_style.set_corner_radius_all(14)
	card_style.set_border_width_all(12)
	card_style.border_color = PANEL_BORDER_COLOR.darkened(0.25)
	card_style.set_content_margin_all(30)
	closeup_card.add_theme_stylebox_override("panel", card_style)
	var card_column := VBoxContainer.new()
	card_column.add_theme_constant_override("separation", 16)
	closeup_card.add_child(card_column)
	_title_label = build_closeup_label(34, TITLE_COLOR)
	card_column.add_child(_title_label)
	card_column.add_child(build_closeup_body())
	_scene_button = Button.new()
	_scene_button.text = "Ver a cena da missão"
	_scene_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_scene_button.add_theme_font_size_override("font_size", 20)
	_scene_button.pressed.connect(request_selected_mission_scene)
	card_column.add_child(_scene_button)
	_question_row = build_question_row()
	card_column.add_child(_question_row)
	_close_hint = build_closeup_label(18, TITLE_COLOR)
	_close_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	card_column.add_child(_close_hint)
	return closeup_card


func build_closeup_body() -> HBoxContainer:
	var body_row := HBoxContainer.new()
	body_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_row.add_theme_constant_override("separation", 24)
	_entry_list = build_entry_list()
	body_row.add_child(_entry_list)
	var detail_note := PanelContainer.new()
	detail_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var note_style := StyleBoxFlat.new()
	note_style.bg_color = PANEL_BACKGROUND_COLOR
	note_style.set_content_margin_all(20)
	note_style.shadow_color = Color(0, 0, 0, 0.3)
	note_style.shadow_size = 6
	note_style.shadow_offset = Vector2(3, 4)
	detail_note.add_theme_stylebox_override("panel", note_style)
	body_row.add_child(detail_note)
	_detail_scroll = ScrollContainer.new()
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_note.add_child(_detail_scroll)
	_detail_label = build_closeup_label(22, BODY_COLOR)
	_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_scroll.add_child(_detail_label)
	return body_row


func build_question_row() -> HBoxContainer:
	var question_row := HBoxContainer.new()
	question_row.add_theme_constant_override("separation", 12)
	_question_input = LineEdit.new()
	_question_input.placeholder_text = "Escreva uma pergunta nova para o quadro"
	_question_input.max_length = 240
	_question_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_question_input.add_theme_font_size_override("font_size", 20)
	_question_input.text_submitted.connect(func(_text): pin_question_from_input())
	question_row.add_child(_question_input)
	var pin_button := Button.new()
	pin_button.text = "Pregar no mural"
	pin_button.add_theme_font_size_override("font_size", 20)
	pin_button.pressed.connect(pin_question_from_input)
	question_row.add_child(pin_button)
	return question_row


func pin_question_from_input() -> void:
	var question_text := _question_input.text.strip_edges()
	if question_text == "":
		return
	_question_input.text = ""
	_question_input.release_focus()
	question_pinned.emit(question_text)


func build_entry_list() -> ItemList:
	var entry_list := ItemList.new()
	entry_list.custom_minimum_size = Vector2(ENTRY_LIST_WIDTH, 0)
	entry_list.allow_search = false
	# As setas são tratadas pelo painel, para pular os títulos de seção.
	entry_list.focus_mode = Control.FOCUS_NONE
	entry_list.add_theme_font_size_override("font_size", 20)
	entry_list.add_theme_color_override("font_color", BODY_COLOR)
	entry_list.add_theme_color_override("font_selected_color", Color.WHITE)
	entry_list.add_theme_color_override("font_disabled_color", HEADING_COLOR)
	var list_style := StyleBoxFlat.new()
	list_style.bg_color = PANEL_BACKGROUND_COLOR
	list_style.set_corner_radius_all(10)
	list_style.set_content_margin_all(8)
	entry_list.add_theme_stylebox_override("panel", list_style)
	var selected_style := StyleBoxFlat.new()
	selected_style.bg_color = SELECTED_ENTRY_COLOR
	selected_style.set_corner_radius_all(6)
	entry_list.add_theme_stylebox_override("selected", selected_style)
	entry_list.add_theme_stylebox_override("selected_focus", selected_style)
	entry_list.item_selected.connect(show_closeup_entry)
	return entry_list


func build_closeup_label(font_size: int, font_color: Color) -> Label:
	var closeup_label := Label.new()
	closeup_label.add_theme_font_size_override("font_size", font_size)
	closeup_label.add_theme_color_override("font_color", font_color)
	return closeup_label


func open_object_closeup(title_text: String, entries: Array, accepts_questions := false) -> void:
	_title_label.text = title_text
	_question_row.visible = accepts_questions
	_question_input.text = ""
	fill_closeup_entries(entries, 0)
	_closeup_root.visible = true
	is_closeup_open = true


## Troca as entradas com o painel aberto (a sincronização trouxe dados novos), mantendo o item escolhido.
func refresh_object_closeup(entries: Array) -> void:
	var selected := _entry_list.get_selected_items()
	fill_closeup_entries(entries, selected[0] if selected.size() > 0 else 0)


func fill_closeup_entries(entries: Array, preferred_index: int) -> void:
	_entries = entries
	_entry_list.clear()
	var single_text: bool = entries.size() == 1 and not entries[0].get("heading", false)
	_entry_list.visible = not single_text
	if single_text:
		_detail_label.text = entries[0].get("text", "")
		update_closeup_hint()
		return
	for entry in entries:
		var item_index := _entry_list.add_item(("— %s —" if entry.get("heading", false) else "%s") % entry.get("label", ""))
		_entry_list.set_item_disabled(item_index, entry.get("heading", false))
		if entry.get("heading", false):
			_entry_list.set_item_custom_bg_color(item_index, HEADING_BACKGROUND_COLOR)
		_entry_list.set_item_selectable(item_index, not entry.get("heading", false))
	select_closeup_entry(find_selectable_entry(preferred_index))


func find_selectable_entry(preferred_index: int) -> int:
	for index in range(clampi(preferred_index, 0, _entries.size()), _entries.size()):
		if not _entries[index].get("heading", false):
			return index
	for index in range(_entries.size()):
		if not _entries[index].get("heading", false):
			return index
	return -1


func select_closeup_entry(entry_index: int) -> void:
	if entry_index < 0:
		_detail_label.text = ""
		update_closeup_hint()
		return
	_entry_list.select(entry_index)
	_entry_list.ensure_current_is_visible()
	show_closeup_entry(entry_index)


func move_closeup_selection(step: int) -> void:
	var selected := _entry_list.get_selected_items()
	var index: int = selected[0] if selected.size() > 0 else -1
	index += step
	while index >= 0 and index < _entries.size():
		if not _entries[index].get("heading", false):
			select_closeup_entry(index)
			return
		index += step


func show_closeup_entry(entry_index: int) -> void:
	if is_closeup_open and _entries[entry_index].get("text", "") != _detail_label.text:
		GameSound.play_sound("paper_focus")
	_detail_label.text = _entries[entry_index].get("text", "")
	_detail_scroll.scroll_vertical = 0
	update_closeup_hint()


func selected_mission_id() -> String:
	var selected := _entry_list.get_selected_items()
	if not _entry_list.visible or selected.is_empty():
		return ""
	return str(_entries[selected[0]].get("missionId", ""))


func update_closeup_hint() -> void:
	var has_mission := selected_mission_id() != ""
	_scene_button.visible = has_mission
	_close_hint.text = "Esc para fechar" if not _entry_list.visible else "Setas para escolher  ·  PgUp/PgDn para ler  ·  Esc para fechar"
	if has_mission:
		_close_hint.text = "Enter para ver a cena  ·  " + _close_hint.text
	elif _question_row.visible:
		_close_hint.text = "Enter para escrever uma pergunta  ·  " + _close_hint.text


func request_selected_mission_scene() -> void:
	var mission_id := selected_mission_id()
	if mission_id != "":
		mission_scene_requested.emit(mission_id)


## Rótulos da lista na ordem, para o teste automático da casa conferir o que está na tela.
func list_visible_entry_labels() -> PackedStringArray:
	var labels := PackedStringArray()
	if not _entry_list.visible:
		labels.append(_detail_label.text)
		return labels
	for item_index in _entry_list.item_count:
		labels.append(_entry_list.get_item_text(item_index))
	return labels


func close_object_closeup() -> void:
	_question_input.release_focus()
	_closeup_root.visible = false
	is_closeup_open = false
	closeup_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not is_closeup_open:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact"):
		close_object_closeup()
	elif event.is_action_pressed("ui_accept") and selected_mission_id() != "":
		request_selected_mission_scene()
	elif _question_row.visible and event.is_action_pressed("ui_accept"):
		_question_input.grab_focus()
	elif event.is_action_pressed("ui_down") or event.is_action_pressed("move_down"):
		move_closeup_selection(1)
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("move_up"):
		move_closeup_selection(-1)
	elif event.is_action_pressed("ui_page_down"):
		_detail_scroll.scroll_vertical += int(_detail_scroll.size.y * 0.8)
	elif event.is_action_pressed("ui_page_up"):
		_detail_scroll.scroll_vertical -= int(_detail_scroll.size.y * 0.8)
	else:
		return
	get_viewport().set_input_as_handled()
