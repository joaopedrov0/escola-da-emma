extends CanvasLayer
## A oficina de montar aberta: o bilhete, a mesa com os blocos (`workshop_table.gd`), os desenhos ao lado
## (`workshop_drawings.gd`) e as teclas embaixo (`workshop_trays.gd`). Setas escolhem o lugar, E põe um
## bloco, Q tira, G gira a mesa, R esvazia (e traz de volta), Espaço confere, 1 a 6 trocam de desenho, T vai
## para o treino (lá, 1 a 5 são os níveis e N troca de desenho) e Esc sai. Com o mouse, o clique põe um bloco e o botão direito tira.

signal workshop_closed

const GameTheme = preload("res://scripts/game_theme.gd")
const KeyHint = preload("res://scripts/key_hint.gd")
const BlockProjection = preload("res://scripts/block_projection.gd")
const WorkshopSession = preload("res://scripts/workshop_session.gd")
const WorkshopPuzzles = preload("res://scripts/workshop_puzzles.gd")
const WorkshopTable = preload("res://scripts/workshop_table.gd")
const WorkshopDrawings = preload("res://scripts/workshop_drawings.gd")
const WorkshopNote = preload("res://scripts/workshop_note.gd")
const WorkshopTrays = preload("res://scripts/workshop_trays.gd")
const WorkshopTraining = preload("res://scripts/workshop_training.gd")
const NumberKeys = preload("res://scripts/workshop_number_keys.gd")
const CARD_SIZE := Vector2(1200, 690)
const MOVES := {"move_left": Vector2i.LEFT, "move_right": Vector2i.RIGHT, "move_up": Vector2i.UP, "move_down": Vector2i.DOWN}
const NO_CELL := Vector2i(-1, -1)

var is_workshop_open := false
var session := WorkshopSession.new()

var _selected_cell := Vector2i(1, 1)
var _root: Control
var _card: Control
var _title_label: Label
var _number_keys: NumberKeys
## Falso até a primeira abertura, e de novo quando os pais recomeçam a escola.
var _has_opened := false
var _note: WorkshopNote
var _table: WorkshopTable
var _drawings: WorkshopDrawings
var _trays: WorkshopTrays


func _ready() -> void:
	layer = 11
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
	_card = Control.new()
	_card.custom_minimum_size = CARD_SIZE
	center_box.add_child(_card)
	build_header()
	build_workshop_parts()
	_root.visible = false


func build_header() -> void:
	var frame := Panel.new()
	var frame_style := GameTheme.flat_box(GameTheme.WOOD, 18, 0, 0)
	frame_style.set_border_width_all(4)
	frame_style.border_color = GameTheme.GOLD_SHADOW
	frame.add_theme_stylebox_override("panel", frame_style)
	frame.size = CARD_SIZE
	_card.add_child(frame)
	_title_label = Label.new()
	_title_label.position = Vector2(24, 8)
	_title_label.add_theme_font_size_override("font_size", 26)
	_title_label.add_theme_color_override("font_color", GameTheme.CREAM)
	_card.add_child(_title_label)
	_number_keys = NumberKeys.new()
	_number_keys.position = Vector2(760, 9)
	_number_keys.number_chosen.connect(choose_number)
	_card.add_child(_number_keys)
	var esc_hint := KeyHint.make(["Esc"], "sair", close_workshop)
	esc_hint.inline = true
	_card.add_child(esc_hint)
	esc_hint.reset_size()
	esc_hint.position = Vector2(CARD_SIZE.x - 24 - esc_hint.size.x, 7)


func build_workshop_parts() -> void:
	_note = WorkshopNote.new()
	_note.position = Vector2(24, 60)
	_card.add_child(_note)
	_table = WorkshopTable.new()
	_table.position = Vector2(24, 170)
	_table.cell_pressed.connect(use_clicked_cell)
	_card.add_child(_table)
	_drawings = WorkshopDrawings.new()
	_drawings.position = Vector2(760, 60)
	_card.add_child(_drawings)
	_trays = WorkshopTrays.new()
	_trays.position = Vector2(24, 559)
	_card.add_child(_trays)
	_trays.put_requested.connect(put_block_here)
	_trays.take_requested.connect(take_block_here)
	_trays.turn_requested.connect(turn_table)
	_trays.empty_requested.connect(empty_table)
	_trays.training_requested.connect(switch_training)
	_trays.new_drawing_requested.connect(draw_other_training)
	_trays.main_requested.connect(press_main_button)


func open_workshop() -> void:
	is_workshop_open = true
	_root.visible = true
	var saved: Dictionary = SchoolCore.school_state.get("workshop", {})
	var was_reset: bool = session.has_saved_progress() and saved.get("completedDrawings", []).is_empty() and saved.get("trainingSolvedByLevel", {}).values().max() == 0
	if was_reset:
		session = WorkshopSession.new()
	session.load_progress(saved, was_reset or not _has_opened)
	_has_opened = true
	show_new_drawing()


## A tecla de um número: o desenho guiado ou, no treino, o nível.
func choose_number(number: int) -> void:
	if not session.is_training:
		session.open_puzzle(number - 1)
	elif number > WorkshopTraining.LEVELS.size() or number == session.training_level:
		return
	else:
		session.choose_training_level(number)
	show_new_drawing()


func switch_training() -> void:
	GameSound.play_sound("book_flip")
	if session.is_training:
		session.open_puzzle(session.puzzle_index)
	else:
		session.open_training()
	show_new_drawing()


func draw_other_training() -> void:
	if session.is_training:
		GameSound.play_sound("book_flip")
		session.draw_new_training()
		session.start_building()
		show_new_drawing()


## Outro desenho na mesa: a mesa volta para a frente e a escolha para o meio.
func show_new_drawing() -> void:
	_table.reset_camera()
	_selected_cell = Vector2i(1, 1)
	refresh_workshop()


## Põe na tela o que a sessão tem agora.
func refresh_workshop() -> void:
	var puzzle := session.puzzle()
	_title_label.text = session.title()
	refresh_number_keys()
	_note.show_note(session.note(), WorkshopPuzzles.host_id(SchoolCore.school_state), session.expression())
	_drawings.show_drawings(session.model(), puzzle["views"], puzzle["colored"], session.seen_views())
	_table.can_edit = true
	_table.art.selected_cell = _selected_cell
	_table.show_build(session.build(), puzzle["colored"])
	_trays.show_stage(session, false)


func refresh_number_keys() -> void:
	if session.is_training:
		var reached := session.training_solved.keys().filter(func(level): return session.training_solved[level] >= WorkshopTraining.LEVEL_GOAL)
		_number_keys.show_numbers(WorkshopTraining.LEVELS.map(func(level): return level["name"]), session.training_level, reached, true)
		return
	var done := range(1, WorkshopPuzzles.PUZZLES.size() + 1).filter(func(number): return WorkshopPuzzles.PUZZLES[number - 1]["id"] in session.done_ids)
	_number_keys.show_numbers(WorkshopPuzzles.PUZZLES.map(func(puzzle): return puzzle["title"]), session.puzzle_index + 1, done, false)


func select_cell(cell: Vector2i) -> void:
	_selected_cell = cell
	_table.select_cell(cell)


func use_clicked_cell(cell: Vector2i, wants_removal: bool) -> void:
	select_cell(cell)
	if wants_removal:
		take_block_here()
	else:
		put_block_here()


func put_block_here() -> void:
	change_blocks(session.put_block, "book_place")


func take_block_here() -> void:
	change_blocks(session.take_block, "paper_rub")


func change_blocks(change: Callable, sound: String) -> void:
	_table.finish_animation()
	if change.call(_selected_cell):
		GameSound.play_sound(sound)
		refresh_workshop()


func move_selection(direction: Vector2i) -> void:
	_table.finish_animation()
	select_cell(BlockProjection.neighbor_cell(_selected_cell, direction, _table.quarter_turns))


func turn_table() -> void:
	GameSound.play_sound("book_slide")
	_table.turn_table()


func empty_table() -> void:
	_table.finish_animation()
	if session.empty_or_restore():
		GameSound.play_sound("paper_rub")
		refresh_workshop()


## O botão dourado: confere ou vai para o próximo desenho. No meio da conferência, pula para o fim.
func press_main_button() -> void:
	if _table.is_animating():
		_table.finish_animation()
	elif session.stage == "right":
		GameSound.play_sound("book_flip")
		session.move_on()
		show_new_drawing()
	else:
		check_build()


## Nos desenhos guiados a mesa vira para mostrar cada lado; no treino, o resultado sai na hora, para ela
## resolver quantos quiser.
func check_build() -> void:
	session.seen_views().clear()
	if session.is_training or session.build().block_count() == 0:
		for view in session.puzzle()["views"]:
			if session.build().block_count() > 0:
				_drawings.show_built_view(view, session.build().view_squares(view))
		finish_check()
		return
	_table.can_edit = false
	_table.select_cell(NO_CELL)
	_table.hover_cell(NO_CELL)
	_trays.show_stage(session, true)
	_drawings.queue_redraw()
	_table.show_views(session.puzzle()["views"], compare_view, finish_check)


func compare_view(view: String) -> void:
	GameSound.play_sound("paper_focus")
	_drawings.show_built_view(view, session.build().view_squares(view))


func finish_check() -> void:
	save_progress(session.judge_build())
	GameSound.play_sound("paper_reveal" if session.stage == "right" else "paper_fold")
	refresh_workshop()


func save_progress(solved: Dictionary) -> void:
	if solved.is_empty():
		return
	var write_error: String
	if solved.has("drawing"):
		write_error = SchoolCore.core.complete_workshop_drawing(solved["drawing"])
	else:
		write_error = SchoolCore.core.count_workshop_training(solved["level"])
	if write_error != "":
		push_warning("oficina não gravada: " + write_error)
	SchoolCore.reload_school_state()


## O que a oficina mostra agora (para o teste da oficina).
func workshop_texts() -> PackedStringArray:
	return PackedStringArray([_title_label.text, _note.note_text(), _trays.main_text(), _trays.count_text(session)])


func close_workshop() -> void:
	_table.stop_animation()
	_root.visible = false
	is_workshop_open = false
	workshop_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not is_workshop_open or not event is InputEventKey or not event.pressed:
		return
	if use_direction_key(event) or (not event.echo and use_workshop_key(event)):
		get_viewport().set_input_as_handled()


func use_direction_key(event: InputEventKey) -> bool:
	for action in MOVES:
		if event.is_action_pressed(action, true):
			move_selection(MOVES[action])
			return true
	return false


func use_workshop_key(event: InputEventKey) -> bool:
	var number := event.physical_keycode - KEY_0
	if number >= 1 and number <= NumberKeys.HIGHEST_NUMBER:
		choose_number(number)
	elif event.is_action_pressed("ui_cancel"):
		close_workshop()
	elif event.is_action_pressed("ui_accept"):
		press_main_button()
	elif event.is_action_pressed("interact"):
		put_block_here()
	else:
		return use_letter_key(event.physical_keycode)
	return true


func use_letter_key(physical_key: int) -> bool:
	match physical_key:
		KEY_Q:
			take_block_here()
		KEY_G:
			turn_table()
		KEY_R:
			empty_table()
		KEY_T:
			switch_training()
		KEY_N:
			draw_other_training()
		_:
			return false
	return true
