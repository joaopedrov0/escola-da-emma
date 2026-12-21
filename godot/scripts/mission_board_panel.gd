extends CanvasLayer
## Mural de missões: quadro de cortiça com um panfleto por missão (assunto, título, resumo e o
## carimbo de nova ou concluída), o panfleto escolhido aberto ao lado com a dica e os botões, e as
## perguntas pregadas embaixo, como post-its, com o campo para pregar mais uma. As setas escolhem,
## Enter abre a cena da missão e Esc fecha.

signal board_closed
## A aluna escreveu uma pergunta e apertou Enter ou "Pregar".
signal question_pinned(question_text: String)
## A aluna quer ver a cena da missão escolhida.
signal mission_scene_requested(mission_id: String)
## A aluna quer escrever o relatório da missão escolhida.
signal report_requested(mission_id: String)

const GameTheme = preload("res://scripts/game_theme.gd")
const CARD_SIZE := Vector2(1200, 690)
const CORK_COLOR := Color("c8955b")
const FLYER_COLOR := Color("fdf6e3")
const FLYER_SELECTED_COLOR := Color("fff4cf")
const DONE_COLOR := Color("2f6b2a")
const NEW_COLOR := Color("a3262a")
const POSTIT_COLORS := [Color("ffe066"), Color("ffadad"), Color("b9fbc0"), Color("a0c4ff")]
const CONVERTED_QUESTION_STATUS := "transformada_em_missao"
const FLYER_COLUMNS := 4
const SUMMARY_CHARS := 70

var is_board_open := false

var _root: Control
var _flyer_grid: GridContainer
var _detail_category: Label
var _detail_title: Label
var _detail_body: Label
var _scene_button: Button
var _report_button: Button
var _postit_row: HBoxContainer
var _question_input: LineEdit
var _missions: Array = []
var _done_mission_ids := {}
var _questions: Array = []
var _selected := 0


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
	header.add_child(board_label("Setas para escolher  ·  Enter abre a cena  ·  Esc fecha", 16, GameTheme.WOOD_DARK))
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
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_flyer_grid = GridContainer.new()
	_flyer_grid.columns = FLYER_COLUMNS
	_flyer_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_flyer_grid.add_theme_constant_override("h_separation", 14)
	_flyer_grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(_flyer_grid)
	return scroll


## O panfleto aberto: título, assunto, resumo, dica e os dois caminhos (cena ou relatório).
func build_detail_flyer() -> PanelContainer:
	var detail := PanelContainer.new()
	detail.custom_minimum_size = Vector2(360, 0)
	var detail_style := GameTheme.flat_box(FLYER_COLOR, 4, 20, 18)
	detail_style.shadow_color = Color(0, 0, 0, 0.3)
	detail_style.shadow_size = 6
	detail_style.shadow_offset = Vector2(3, 4)
	detail.add_theme_stylebox_override("panel", detail_style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	detail.add_child(column)
	_detail_category = board_label("", 13, GameTheme.FOCUS_BROWN)
	column.add_child(_detail_category)
	_detail_title = board_label("", 24, GameTheme.WOOD)
	_detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_title.custom_minimum_size = Vector2(320, 0)
	column.add_child(_detail_title)
	var body_scroll := ScrollContainer.new()
	body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(body_scroll)
	_detail_body = board_label("", 17, GameTheme.INK)
	_detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_body.custom_minimum_size = Vector2(310, 0)
	body_scroll.add_child(_detail_body)
	_scene_button = Button.new()
	_scene_button.text = "Ver a cena da missão"
	_scene_button.theme_type_variation = "PrimaryButton"
	_scene_button.pressed.connect(request_selected_mission_scene)
	column.add_child(_scene_button)
	_report_button = Button.new()
	_report_button.text = "Escrever o relatório"
	_report_button.pressed.connect(func(): if not _missions.is_empty(): report_requested.emit(_missions[_selected].get("id", "")))
	column.add_child(_report_button)
	return detail


func build_question_strip() -> HBoxContainer:
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 10)
	var postit_scroll := ScrollContainer.new()
	postit_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	postit_scroll.custom_minimum_size = Vector2(0, 104)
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
	refresh_mission_board(state)
	_root.visible = true
	is_board_open = true


func refresh_mission_board(state: Dictionary) -> void:
	_missions = state.get("missions", [])
	_done_mission_ids = {}
	for report in state.get("reports", []):
		_done_mission_ids[report.get("missionId", "")] = true
	_questions = state.get("questions", []).filter(func(question): return question.get("status", "") != CONVERTED_QUESTION_STATUS)
	for old_flyer in _flyer_grid.get_children():
		_flyer_grid.remove_child(old_flyer)
		old_flyer.queue_free()
	for index in _missions.size():
		_flyer_grid.add_child(build_flyer(index))
	if _missions.is_empty():
		_flyer_grid.add_child(board_label("Nenhuma missão ainda. Os pais criam missões no app deles.", 18, GameTheme.WOOD_DARK))
	rebuild_postits()
	select_mission(clampi(_selected, 0, maxi(0, _missions.size() - 1)))


## Panfleto da missão: um papel que cresce com o texto. Clicar escolhe; o escolhido ganha a borda
## dourada. As cores da letra não mudam ao passar o mouse, então o texto nunca some.
func build_flyer(index: int) -> PanelContainer:
	var mission: Dictionary = _missions[index]
	var flyer := PanelContainer.new()
	flyer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flyer.mouse_filter = Control.MOUSE_FILTER_STOP
	flyer.add_theme_stylebox_override("panel", flyer_box(false, false))
	flyer.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			select_mission(index))
	flyer.mouse_entered.connect(func(): flyer.add_theme_stylebox_override("panel", flyer_box(index == _selected, true)))
	flyer.mouse_exited.connect(func(): flyer.add_theme_stylebox_override("panel", flyer_box(index == _selected, false)))
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flyer.add_child(column)
	var done: bool = _done_mission_ids.has(mission.get("id", ""))
	for part in [[str(mission.get("categoriaNome", "")).to_upper(), 13, GameTheme.FOCUS_BROWN], [mission.get("titulo", "Missão"), 19, GameTheme.WOOD],
			[shorten(str(mission.get("resumo", ""))), 15, GameTheme.INK], ["CONCLUÍDA" if done else "NOVA", 14, DONE_COLOR if done else NEW_COLOR]]:
		var label := board_label(part[0], part[1], part[2])
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(150, 0)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(label)
	return flyer


static func flyer_box(selected: bool, hovered: bool) -> StyleBoxFlat:
	var box := GameTheme.flat_box(FLYER_SELECTED_COLOR if selected else FLYER_COLOR, 4, 14, 12)
	box.set_border_width_all(4 if selected else (2 if hovered else 0))
	box.border_color = GameTheme.GOLD if selected else Color(GameTheme.GOLD, 0.7)
	box.shadow_color = Color(0, 0, 0, 0.3)
	box.shadow_size = 4
	box.shadow_offset = Vector2(2, 3)
	return box


static func shorten(text: String) -> String:
	return text if text.length() <= SUMMARY_CHARS else text.substr(0, SUMMARY_CHARS - 3).strip_edges() + "…"


func rebuild_postits() -> void:
	for old_postit in _postit_row.get_children():
		_postit_row.remove_child(old_postit)
		old_postit.queue_free()
	if _questions.is_empty():
		_postit_row.add_child(board_label("Nenhuma pergunta no quadro. Escreva uma aqui do lado!", 17, GameTheme.WOOD_DARK))
	for question_index in _questions.size():
		var postit := PanelContainer.new()
		postit.custom_minimum_size = Vector2(200, 96)
		postit.add_theme_stylebox_override("panel", GameTheme.flat_box(POSTIT_COLORS[question_index % POSTIT_COLORS.size()], 2, 10, 8))
		var text := board_label(str(_questions[question_index].get("questionText", "")), 15, GameTheme.INK)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size = Vector2(180, 0)
		text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		text.max_lines_visible = 4
		postit.add_child(text)
		_postit_row.add_child(postit)


func select_mission(index: int) -> void:
	if _missions.is_empty():
		_detail_category.text = ""
		_detail_title.text = "Sem missões"
		_detail_body.text = "Quando os pais criarem missões no app deles, elas aparecem aqui depois da sincronização."
		_scene_button.disabled = true
		_report_button.disabled = true
		return
	_selected = wrapi(index, 0, _missions.size())
	for flyer_index in _flyer_grid.get_child_count():
		_flyer_grid.get_child(flyer_index).add_theme_stylebox_override("panel", flyer_box(flyer_index == _selected, false))
	var mission: Dictionary = _missions[_selected]
	_detail_category.text = str(mission.get("categoriaNome", "")).to_upper()
	_detail_title.text = mission.get("titulo", "Missão")
	var status := "Você já entregou um relatório desta missão." if _done_mission_ids.has(mission.get("id", "")) else "Ainda sem relatório."
	_detail_body.text = "%s\n\nDica de investigação: %s\n\n%s" % [mission.get("resumo", ""), mission.get("dicaInvestigacao", ""), status]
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


## Títulos das missões (com "(concluída)") e as perguntas no quadro; usado pelo teste da casa.
func list_visible_labels() -> PackedStringArray:
	var labels := PackedStringArray()
	for mission in _missions:
		labels.append(mission.get("titulo", "") + ("  (concluída)" if _done_mission_ids.has(mission.get("id", "")) else ""))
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
	var steps := {"move_left": -1, "move_right": 1, "move_up": -FLYER_COLUMNS, "move_down": FLYER_COLUMNS}
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact"):
		close_mission_board()
	elif event.is_action_pressed("ui_accept"):
		request_selected_mission_scene()
	else:
		var moved := false
		for action in steps:
			if event.is_action_pressed(action) and not _missions.is_empty():
				select_mission(clampi(_selected + steps[action], 0, _missions.size() - 1))
				moved = true
		if not moved:
			return
	get_viewport().set_input_as_handled()
