extends CanvasLayer
## A oficina de montar aberta: o bilhete, a mesa com os blocos (`workshop_table.gd`), os desenhos ao lado
## (`workshop_drawings.gd`) e as teclas embaixo (`workshop_trays.gd`). Setas escolhem o lugar, E põe um
## bloco, Q tira, G gira a mesa, R esvazia (e traz de volta), Espaço tira as fotos, 1 a 6 trocam de
## desenho e Esc sai. Com o mouse, o clique põe um bloco e o botão direito tira.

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
const PuzzleKeys = preload("res://scripts/workshop_puzzle_keys.gd")
const CARD_SIZE := Vector2(1200, 690)
const MOVES := {"move_left": Vector2i.LEFT, "move_right": Vector2i.RIGHT, "move_up": Vector2i.UP, "move_down": Vector2i.DOWN}
const NO_CELL := Vector2i(-1, -1)

var is_workshop_open := false
var session := WorkshopSession.new()

var _selected_cell := Vector2i(1, 1)
var _root: Control
var _card: Control
var _title_label: Label
var _puzzle_keys: PuzzleKeys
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
	_puzzle_keys = PuzzleKeys.new()
	_puzzle_keys.position = Vector2(760, 9)
	_puzzle_keys.puzzle_chosen.connect(open_puzzle)
	_card.add_child(_puzzle_keys)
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
	_trays.skip_requested.connect(skip_real_blocks)
	_trays.main_requested.connect(press_main_button)


func open_workshop() -> void:
	is_workshop_open = true
	_root.visible = true
	open_puzzle(session.puzzle_index)


func open_puzzle(index: int) -> void:
	session.open_puzzle(index)
	_table.reset_camera()
	_selected_cell = Vector2i(1, 1)
	refresh_workshop()


## Põe na tela o que a sessão tem agora.
func refresh_workshop() -> void:
	var puzzle := session.puzzle()
	_title_label.text = "Oficina de montar  ·  %s" % puzzle["title"]
	_puzzle_keys.show_puzzles(session.puzzle_index, session.done_ids)
	_note.show_note(session.note(), WorkshopPuzzles.host_id(SchoolCore.school_state), session.expression())
	_drawings.show_drawings(session.model(), puzzle["views"], puzzle["colored"], session.photos())
	_table.can_edit = session.can_change_blocks()
	_table.art.selected_cell = _selected_cell if _table.can_edit else NO_CELL
	_table.show_build(session.build(), puzzle["colored"])
	_trays.show_stage(session, false)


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
	if not session.can_change_blocks():
		return
	if change.call(_selected_cell):
		GameSound.play_sound(sound)
		refresh_workshop()


func move_selection(direction: Vector2i) -> void:
	_table.finish_animation()
	if session.can_change_blocks():
		select_cell(BlockProjection.neighbor_cell(_selected_cell, direction, _table.quarter_turns))


func turn_table() -> void:
	GameSound.play_sound("book_slide")
	_table.turn_table()


func empty_table() -> void:
	_table.finish_animation()
	if session.empty_or_restore():
		GameSound.play_sound("paper_rub")
		refresh_workshop()


func skip_real_blocks() -> void:
	if session.stage == "home":
		press_main_button()


## O botão dourado: tira as fotos ou segue para o próximo passo. No meio das fotos, pula para o fim.
func press_main_button() -> void:
	if _table.is_animating():
		_table.finish_animation()
	elif session.stage == "finished":
		close_workshop()
	elif session.can_change_blocks() and session.stage != "right":
		take_photos()
	else:
		move_on()


func take_photos() -> void:
	if session.build().block_count() == 0:
		session.judge_photos()
		refresh_workshop()
		return
	session.photos().clear()
	_table.can_edit = false
	_table.select_cell(NO_CELL)
	_table.hover_cell(NO_CELL)
	_trays.show_stage(session, true)
	_drawings.queue_redraw()
	_table.take_photos(session.puzzle()["views"], keep_photo, finish_photos)


func keep_photo(view: String) -> void:
	GameSound.play_sound("paper_focus")
	_drawings.show_photo(view, session.build().view_squares(view))


func finish_photos() -> void:
	session.judge_photos()
	GameSound.play_sound("paper_reveal" if session.stage == "right" else "paper_fold")
	refresh_workshop()


func move_on() -> void:
	var puzzle_before := session.puzzle_index
	session.move_on()
	GameSound.play_sound("book_flip")
	if session.puzzle_index != puzzle_before:
		open_puzzle(session.puzzle_index)
	else:
		refresh_workshop()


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
	var puzzle_number := event.physical_keycode - KEY_1
	if puzzle_number >= 0 and puzzle_number < WorkshopPuzzles.PUZZLES.size():
		open_puzzle(puzzle_number)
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
		KEY_P:
			skip_real_blocks()
		_:
			return false
	return true
