extends CanvasLayer
## Mural de missões: quadro de cortiça com a lista das missões ainda sem relatório à esquerda (título
## e assunto; a missão sai do mural quando ela entrega o relatório, que fica na estante) e o cartaz da missão escolhida à direita, grande: título, texto e dica numa rolagem só
## (PgDn e PgUp rolam, e a dica "ler mais embaixo" aparece quando há mais texto), e os botões. Embaixo ficam as perguntas pregadas, como post-its, e o campo para pregar mais uma.
## As setas escolhem, E (ou Enter) abre a cena da missão e Esc fecha; as dicas de tecla em cima fazem
## o mesmo com o mouse.

signal board_closed
## A aluna escreveu uma pergunta e apertou Enter ou "Pregar".
signal question_pinned(question_text: String)
## A aluna quer ver a cena da missão escolhida.
signal mission_scene_requested(mission_id: String)
## A aluna quer escrever o relatório da missão escolhida.
signal report_requested(mission_id: String)

const GameTheme = preload("res://scripts/game_theme.gd")
const KeyHint = preload("res://scripts/key_hint.gd")
## Quanto o PgDn e o PgUp rolam o cartaz.
const SCROLL_STEP := 120

const HouseNews = preload("res://scripts/house_news.gd")
const CARD_SIZE := Vector2(1200, 690)
const CORK_COLOR := Color("c8955b")
const FLYER_COLOR := Color("fdf6e3")
const FLYER_SELECTED_COLOR := Color("fff4cf")
const NEW_COLOR := Color("a3262a")
const POSTIT_COLORS := [Color("ffe066"), Color("ffadad"), Color("b9fbc0"), Color("a0c4ff")]
const CONVERTED_QUESTION_STATUS := "transformada_em_missao"
const TIP_COLOR := Color("f7e3a8")
const LIST_WIDTH := 390.0

var is_board_open := false

var _root: Control
var _mission_list: VBoxContainer
var _detail_category: Label
var _detail_title: Label
var _detail_body: Label
var _detail_tip: Label
var _tip_box: PanelContainer
var _detail_scroll: ScrollContainer
var _more_hint: Button
var _detail_status: Label
var _scene_button: Button
var _report_button: Button
var _postit_row: HBoxContainer
var _question_input: LineEdit
var _missions: Array = []
var _questions: Array = []
var _selected := 0
## Missões que ela ainda não tinha visto quando abriu o mural (com a etiqueta NOVA).
var _new_ids: Array = []


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim_backdrop := ColorRect.new()
	dim_backdrop.color = Color(0, 0, 0, 0.55)
	_root.add_child(dim_backdrop)
	dim_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center_box := CenterContainer.new()
	_root.add_child(center_box)
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_box.add_child(build_board())
	_root.visible = false


func build_board() -> PanelContainer:
	var board := PanelContainer.new()
	board.custom_minimum_size = CARD_SIZE
	var board_style := GameTheme.flat_box(CORK_COLOR, 14, 22, 18)
	board_style.set_border_width_all(12)
	board_style.border_color = GameTheme.WOOD
	board.add_theme_stylebox_override("panel", board_style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	board.add_child(column)
	var header := HBoxContainer.new()
	var title := board_label("Mural de Missões", 30, GameTheme.WOOD_DARK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var hints := KeyHint.make_row([KeyHint.make(["↑", "↓"], "escolher"),
		KeyHint.make(["E"], "ver a cena", request_selected_mission_scene), KeyHint.make(["Esc"], "fechar", close_mission_board)])
	for hint in hints.get_children():
		hint.inline = true
	hints.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hints.alignment = FlowContainer.ALIGNMENT_END
	header.add_child(hints)
	column.add_child(header)
	var middle := HBoxContainer.new()
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 16)
	column.add_child(middle)
	middle.add_child(build_flyer_area())
	middle.add_child(build_detail_flyer())
	column.add_child(build_question_strip())
	return board


static func board_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func build_flyer_area() -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.x = LIST_WIDTH
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_mission_list = VBoxContainer.new()
	_mission_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mission_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_mission_list)
	return scroll


static func wrapped_label(text: String, font_size: int, color: Color, width: float) -> Label:
	var label := board_label(text, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(width, 0)
	return label


## O cartaz da missão escolhida: assunto, título, o texto inteiro, a dica num destaque e os dois
## caminhos (cena ou relatório) embaixo.
func build_detail_flyer() -> PanelContainer:
	var detail := PanelContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var detail_style := GameTheme.flat_box(FLYER_COLOR, 4, 30, 24)
	detail_style.shadow_color = Color(0, 0, 0, 0.3)
	detail_style.shadow_size = 6
	detail_style.shadow_offset = Vector2(3, 4)
	detail.add_theme_stylebox_override("panel", detail_style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	detail.add_child(column)
	var text_scroll := ScrollContainer.new()
	text_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(text_scroll)
	_detail_scroll = text_scroll
	var text_column := VBoxContainer.new()
	text_column.add_theme_constant_override("separation", 12)
	text_scroll.add_child(text_column)
	_detail_category = board_label("", 18, GameTheme.FOCUS_BROWN)
	_detail_title = wrapped_label("", 30, GameTheme.WOOD, 640)
	_detail_body = wrapped_label("", 19, GameTheme.INK, 640)
	for label in [_detail_category, _detail_title, _detail_body]:
		text_column.add_child(label)
	## Título, história e dica rolam juntos, numa rolagem só, para a história ter a altura toda do cartaz.
	text_column.add_child(build_tip_box())
	column.add_child(build_more_hint())
	_detail_status = board_label("", 18, GameTheme.FOCUS_BROWN)
	column.add_child(_detail_status)
	column.add_child(build_detail_buttons())
	return detail


## "PgDn ler mais": aparece quando o cartaz tem mais texto embaixo, e clicar nela também rola.
func build_more_hint() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	_more_hint = KeyHint.make(["PgDn"], "ler mais embaixo", scroll_detail.bind(1))
	_more_hint.inline = true
	row.add_child(_more_hint)
	var bar := _detail_scroll.get_v_scroll_bar()
	bar.changed.connect(refresh_more_hint)
	bar.value_changed.connect(func(_value): refresh_more_hint())
	return row


## Rola o cartaz um pedaço para baixo (1) ou para cima (-1).
func scroll_detail(direction: int) -> void:
	_detail_scroll.scroll_vertical += direction * SCROLL_STEP


func refresh_more_hint() -> void:
	var bar := _detail_scroll.get_v_scroll_bar()
	_more_hint.modulate.a = 1.0 if bar.value + bar.page < bar.max_value - 2.0 else 0.0
	_more_hint.mouse_filter = Control.MOUSE_FILTER_STOP if _more_hint.modulate.a > 0.0 else Control.MOUSE_FILTER_IGNORE


func build_tip_box() -> PanelContainer:
	var tip_box := PanelContainer.new()
	tip_box.add_theme_stylebox_override("panel", GameTheme.flat_box(TIP_COLOR, 6, 16, 12))
	var tip_column := VBoxContainer.new()
	tip_box.add_child(tip_column)
	tip_column.add_child(board_label("DICA DE INVESTIGAÇÃO", 18, GameTheme.FOCUS_BROWN))
	_detail_tip = wrapped_label("", 18, GameTheme.INK, 600)
	tip_column.add_child(_detail_tip)
	_tip_box = tip_box
	return tip_box


func build_detail_buttons() -> HBoxContainer:
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	_scene_button = Button.new()
	_scene_button.text = "Ver a cena da missão"
	_scene_button.theme_type_variation = "PrimaryButton"
	_scene_button.pressed.connect(request_selected_mission_scene)
	buttons.add_child(_scene_button)
	_report_button = Button.new()
	_report_button.text = "Escrever o relatório"
	_report_button.pressed.connect(func(): if not _missions.is_empty(): report_requested.emit(_missions[_selected].get("id", "")))
	buttons.add_child(_report_button)
	return buttons


func build_question_strip() -> HBoxContainer:
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 10)
	var postit_scroll := ScrollContainer.new()
	postit_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	postit_scroll.custom_minimum_size = Vector2(0, 88)
	postit_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	strip.add_child(postit_scroll)
	_postit_row = HBoxContainer.new()
	_postit_row.add_theme_constant_override("separation", 10)
	postit_scroll.add_child(_postit_row)
	var new_question := VBoxContainer.new()
	new_question.custom_minimum_size = Vector2(360, 0)
	_question_input = LineEdit.new()
	_question_input.placeholder_text = "Uma pergunta nova para o quadro"
	_question_input.max_length = 240
	_question_input.text_submitted.connect(func(_text): pin_question_from_input())
	new_question.add_child(_question_input)
	var pin_button := Button.new()
	pin_button.text = "Pregar no mural"
	pin_button.pressed.connect(pin_question_from_input)
	new_question.add_child(pin_button)
	strip.add_child(new_question)
	return strip


func open_mission_board(state: Dictionary) -> void:
	_new_ids = HouseNews.unseen_mission_ids(open_missions(state))
	refresh_mission_board(state)
	HouseNews.mark_missions_seen(_missions)
	_root.visible = true
	is_board_open = true


func refresh_mission_board(state: Dictionary) -> void:
	_missions = open_missions(state)
	_questions = state.get("questions", []).filter(func(question): return question.get("status", "") != CONVERTED_QUESTION_STATUS)
	for old_row in _mission_list.get_children():
		_mission_list.remove_child(old_row)
		old_row.queue_free()
	for index in _missions.size():
		_mission_list.add_child(build_flyer(index))
	if _missions.is_empty():
		var all_done: bool = not state.get("missions", []).is_empty()
		var empty_text := "Você concluiu todas as missões! Os relatórios estão na estante, e os pais criam novas missões no app deles." if all_done \
			else "Nenhuma missão ainda. Os pais criam missões no app deles."
		_mission_list.add_child(wrapped_label(empty_text, 18, GameTheme.WOOD_DARK, LIST_WIDTH - 20))
	rebuild_postits()
	select_mission(clampi(_selected, 0, maxi(0, _missions.size() - 1)))


## Missões que ainda não têm relatório dela: as concluídas saem do mural.
static func open_missions(state: Dictionary) -> Array:
	var done_ids := {}
	for report in state.get("reports", []):
		done_ids[report.get("missionId", "")] = true
	return state.get("missions", []).filter(func(mission): return not done_ids.has(mission.get("id", "")))


## Linha da missão na lista: título inteiro e, embaixo, o assunto e a marca de nova. Clicar
## escolhe; a escolhida ganha a faixa dourada. A cor da letra não muda ao passar o mouse.
func build_flyer(index: int) -> PanelContainer:
	var mission: Dictionary = _missions[index]
	var row := PanelContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_theme_stylebox_override("panel", flyer_box(false, false))
	row.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			select_mission(index))
	row.mouse_entered.connect(func(): row.add_theme_stylebox_override("panel", flyer_box(index == _selected, true)))
	row.mouse_exited.connect(func(): row.add_theme_stylebox_override("panel", flyer_box(index == _selected, false)))
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(column)
	var title := wrapped_label(mission.get("titulo", "Missão"), 19, GameTheme.WOOD, LIST_WIDTH - 50)
	var status_line := HBoxContainer.new()
	var category := board_label(str(mission.get("categoriaNome", "")).to_upper(), 18, GameTheme.FOCUS_BROWN)
	category.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_line.add_child(category)
	if str(mission.get("id", "")) in _new_ids:
		status_line.add_child(board_label("NOVA", 18, NEW_COLOR))
	for part in [title, status_line, category]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(title)
	column.add_child(status_line)
	return row


static func flyer_box(selected: bool, hovered: bool) -> StyleBoxFlat:
	var box := GameTheme.flat_box(FLYER_SELECTED_COLOR if selected else Color(FLYER_COLOR, 0.92), 4, 14, 10)
	if selected:
		box.border_width_left = 8
	elif hovered:
		box.set_border_width_all(2)
	box.border_color = GameTheme.GOLD
	box.shadow_color = Color(0, 0, 0, 0.25)
	box.shadow_size = 3
	box.shadow_offset = Vector2(1, 2)
	return box


func rebuild_postits() -> void:
	for old_postit in _postit_row.get_children():
		_postit_row.remove_child(old_postit)
		old_postit.queue_free()
	if _questions.is_empty():
		_postit_row.add_child(board_label("Nenhuma pergunta no quadro. Escreva uma aqui do lado!", 18, GameTheme.WOOD_DARK))
	for question_index in _questions.size():
		var postit := PanelContainer.new()
		postit.custom_minimum_size = Vector2(210, 80)
		postit.add_theme_stylebox_override("panel", GameTheme.flat_box(POSTIT_COLORS[question_index % POSTIT_COLORS.size()], 2, 10, 8))
		var text := board_label(str(_questions[question_index].get("questionText", "")), 18, GameTheme.INK)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size = Vector2(180, 0)
		text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		text.max_lines_visible = 3
		postit.add_child(text)
		_postit_row.add_child(postit)


func select_mission(index: int) -> void:
	if _missions.is_empty():
		_detail_category.text = ""
		_detail_title.text = "Sem missões"
		_detail_body.text = "Quando os pais criarem missões no app deles, elas aparecem aqui depois da sincronização."
		_detail_tip.text = ""
		_tip_box.visible = false
		_detail_status.text = ""
		_scene_button.disabled = true
		_report_button.disabled = true
		return
	_selected = wrapi(index, 0, _missions.size())
	for row_index in _mission_list.get_child_count():
		_mission_list.get_child(row_index).add_theme_stylebox_override("panel", flyer_box(row_index == _selected, false))
	var mission: Dictionary = _missions[_selected]
	_detail_category.text = str(mission.get("categoriaNome", "")).to_upper()
	_detail_title.text = mission.get("titulo", "Missão")
	_detail_status.text = "Ainda sem relatório."
	_detail_body.text = str(mission.get("resumo", ""))
	_detail_tip.text = str(mission.get("dicaInvestigacao", ""))
	_tip_box.visible = true
	_detail_scroll.scroll_vertical = 0
	_scene_button.disabled = false
	_report_button.disabled = false
	GameSound.play_sound("paper_focus")


func request_selected_mission_scene() -> void:
	if not _missions.is_empty():
		mission_scene_requested.emit(_missions[_selected].get("id", ""))


func pin_question_from_input() -> void:
	var question_text := _question_input.text.strip_edges()
	if question_text == "":
		return
	_question_input.text = ""
	_question_input.release_focus()
	question_pinned.emit(question_text)


## Títulos das missões no mural e as perguntas no quadro; usado pelo teste da casa.
func list_visible_labels() -> PackedStringArray:
	var labels := PackedStringArray()
	for mission in _missions:
		labels.append(mission.get("titulo", ""))
	for question in _questions:
		labels.append(str(question.get("questionText", "")))
	return labels


func close_mission_board() -> void:
	_root.visible = false
	is_board_open = false
	board_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not is_board_open or not event is InputEventKey or not event.pressed:
		return
	if _question_input.has_focus() and not event.is_action_pressed("ui_cancel"):
		return
	var steps := {"move_up": -1, "move_down": 1}
	if event.is_action_pressed("ui_cancel"):
		close_mission_board()
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		request_selected_mission_scene()
	elif event.keycode in [KEY_PAGEDOWN, KEY_PAGEUP]:
		scroll_detail(1 if event.keycode == KEY_PAGEDOWN else -1)
	else:
		var moved := false
		for action in steps:
			if event.is_action_pressed(action) and not _missions.is_empty():
				select_mission(clampi(_selected + steps[action], 0, _missions.size() - 1))
				moved = true
		if not moved:
			return
	get_viewport().set_input_as_handled()
