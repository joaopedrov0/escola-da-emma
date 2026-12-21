extends CanvasLayer
## Mural de missões: quadro de cortiça com três cartazes de missão lado a lado, da altura do quadro,
## cada um com o texto inteiro, a dica e os dois botões (cena e relatório). Com mais missões, as
## setas viram para os próximos três. As perguntas ficam numa coluna de post-its à direita, com o
## campo para pregar mais uma. Enter abre a cena da missão escolhida e Esc fecha.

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
const FLYERS_PER_PAGE := 3
const FLYER_TEXT_WIDTH := 250.0
const QUESTION_COLUMN_WIDTH := 250.0

var is_board_open := false

var _root: Control
var _flyer_grid: GridContainer
var _page_label: Label
var _postit_column: VBoxContainer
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
	header.add_child(board_label("Setas escolhem  ·  Enter abre a cena  ·  Esc fecha", 16, GameTheme.WOOD_DARK))
	column.add_child(header)
	var middle := HBoxContainer.new()
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 20)
	column.add_child(middle)
	var flyer_column := VBoxContainer.new()
	flyer_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_child(flyer_column)
	_flyer_grid = GridContainer.new()
	_flyer_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_flyer_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_flyer_grid.add_theme_constant_override("h_separation", 18)
	_flyer_grid.add_theme_constant_override("v_separation", 18)
	flyer_column.add_child(_flyer_grid)
	_page_label = board_label("", 15, GameTheme.WOOD_DARK)
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	flyer_column.add_child(_page_label)
	middle.add_child(build_question_strip())
	return board


static func board_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


static func wrapped_label(text: String, font_size: int, color: Color, width: float) -> Label:
	var label := board_label(text, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(width, 0)
	return label


## Coluna das perguntas: os post-its empilhados e, embaixo, o campo para pregar mais uma.
func build_question_strip() -> VBoxContainer:
	var strip := VBoxContainer.new()
	strip.custom_minimum_size.x = QUESTION_COLUMN_WIDTH
	strip.add_theme_constant_override("separation", 8)
	strip.add_child(board_label("Perguntas no quadro", 18, GameTheme.WOOD_DARK))
	var postit_scroll := ScrollContainer.new()
	postit_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	postit_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	strip.add_child(postit_scroll)
	_postit_column = VBoxContainer.new()
	_postit_column.add_theme_constant_override("separation", 10)
	postit_scroll.add_child(_postit_column)
	_question_input = LineEdit.new()
	_question_input.placeholder_text = "Uma pergunta nova"
	_question_input.max_length = 240
	_question_input.text_submitted.connect(func(_text): pin_question_from_input())
	strip.add_child(_question_input)
	var pin_button := Button.new()
	pin_button.text = "Pregar no mural"
	pin_button.pressed.connect(pin_question_from_input)
	strip.add_child(pin_button)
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
	rebuild_postits()
	_selected = clampi(_selected, 0, maxi(0, _missions.size() - 1))
	show_flyer_page()


## Prega os cartazes da página da missão escolhida (até três, lado a lado).
func show_flyer_page() -> void:
	for old_flyer in _flyer_grid.get_children():
		_flyer_grid.remove_child(old_flyer)
		old_flyer.queue_free()
	if _missions.is_empty():
		_flyer_grid.add_child(wrapped_label("Nenhuma missão ainda. Os pais criam missões no app deles.", 18, GameTheme.WOOD_DARK, 500))
		_page_label.text = ""
		return
	var page := _selected / FLYERS_PER_PAGE
	var first := page * FLYERS_PER_PAGE
	var count := mini(FLYERS_PER_PAGE, _missions.size() - first)
	_flyer_grid.columns = FLYERS_PER_PAGE
	for index in range(first, first + count):
		_flyer_grid.add_child(build_flyer(index))
	var page_count := ceili(_missions.size() / float(FLYERS_PER_PAGE))
	_page_label.text = "" if page_count == 1 else "página %d de %d  ·  setas para ver as outras missões" % [page + 1, page_count]


## Cartaz da missão: assunto, título, o texto inteiro, a dica e os botões. Clicar
## escolhe; o escolhido ganha a borda dourada. A cor da letra não muda ao passar o mouse.
func build_flyer(index: int) -> PanelContainer:
	var mission: Dictionary = _missions[index]
	var flyer := PanelContainer.new()
	flyer.custom_minimum_size.x = FLYER_TEXT_WIDTH + 36
	flyer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flyer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	flyer.add_theme_stylebox_override("panel", flyer_box(index == _selected, false))
	flyer.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			select_mission(index))
	flyer.mouse_entered.connect(func(): flyer.add_theme_stylebox_override("panel", flyer_box(index == _selected, true)))
	flyer.mouse_exited.connect(func(): flyer.add_theme_stylebox_override("panel", flyer_box(index == _selected, false)))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	flyer.add_child(column)
	var width := FLYER_TEXT_WIDTH
	var done: bool = _done_mission_ids.has(mission.get("id", ""))
	var top_line := HBoxContainer.new()
	var category := board_label(str(mission.get("categoriaNome", "")).to_upper(), 13, GameTheme.FOCUS_BROWN)
	category.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_line.add_child(category)
	top_line.add_child(board_label("CONCLUÍDA" if done else "NOVA", 13, DONE_COLOR if done else NEW_COLOR))
	column.add_child(top_line)
	column.add_child(wrapped_label(mission.get("titulo", "Missão"), 20, GameTheme.WOOD, width))
	column.add_child(wrapped_label(str(mission.get("resumo", "")), 15, GameTheme.INK, width))
	column.add_child(wrapped_label("DICA", 13, GameTheme.FOCUS_BROWN, width))
	column.add_child(wrapped_label(str(mission.get("dicaInvestigacao", "")), 14, GameTheme.FOCUS_BROWN, width))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)
	column.add_child(build_flyer_buttons(mission.get("id", "")))
	for label in column.find_children("*", "Label", true, false):
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return flyer


func build_flyer_buttons(mission_id: String) -> HBoxContainer:
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	var scene_button := Button.new()
	scene_button.text = "Ver a cena"
	scene_button.theme_type_variation = "PrimaryButton"
	scene_button.pressed.connect(func(): mission_scene_requested.emit(mission_id))
	buttons.add_child(scene_button)
	var report_button := Button.new()
	report_button.text = "Relatório"
	report_button.pressed.connect(func(): report_requested.emit(mission_id))
	buttons.add_child(report_button)
	return buttons


static func flyer_box(selected: bool, hovered: bool) -> StyleBoxFlat:
	var box := GameTheme.flat_box(FLYER_SELECTED_COLOR if selected else FLYER_COLOR, 3, 18, 14)
	if selected:
		box.set_border_width_all(4)
	elif hovered:
		box.set_border_width_all(2)
	box.border_color = GameTheme.GOLD
	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_size = 6
	box.shadow_offset = Vector2(3, 5)
	return box


func rebuild_postits() -> void:
	for old_postit in _postit_column.get_children():
		_postit_column.remove_child(old_postit)
		old_postit.queue_free()
	if _questions.is_empty():
		_postit_column.add_child(wrapped_label("Nenhuma pergunta ainda. Escreva uma aqui embaixo!", 16, GameTheme.WOOD_DARK, QUESTION_COLUMN_WIDTH - 10))
	for question_index in _questions.size():
		var postit := PanelContainer.new()
		postit.custom_minimum_size = Vector2(QUESTION_COLUMN_WIDTH - 14, 0)
		postit.add_theme_stylebox_override("panel", GameTheme.flat_box(POSTIT_COLORS[question_index % POSTIT_COLORS.size()], 2, 10, 8))
		var text := board_label(str(_questions[question_index].get("questionText", "")), 15, GameTheme.INK)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size = Vector2(QUESTION_COLUMN_WIDTH - 40, 0)
		postit.add_child(text)
		_postit_column.add_child(postit)


func select_mission(index: int) -> void:
	if _missions.is_empty():
		return
	var old_page := _selected / FLYERS_PER_PAGE
	_selected = wrapi(index, 0, _missions.size())
	if _selected / FLYERS_PER_PAGE != old_page or _flyer_grid.get_child_count() == 0:
		show_flyer_page()
	var first := (_selected / FLYERS_PER_PAGE) * FLYERS_PER_PAGE
	for flyer_index in _flyer_grid.get_child_count():
		_flyer_grid.get_child(flyer_index).add_theme_stylebox_override("panel", flyer_box(first + flyer_index == _selected, false))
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
	var steps := {"move_left": -1, "move_right": 1}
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
