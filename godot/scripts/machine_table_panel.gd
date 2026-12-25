extends CanvasLayer
## A mesa de máquinas aberta. Um capítulo (`pizzeria_levels.gd`) passa por etapas, e a mesa mostra a de
## agora: o bilhete e os pedidos em cima (`machine_table_papers.gd`), o tampo no meio
## (`machine_table_surface.gd`) e, embaixo, as bandejas ou os cartões de uma pergunta.
##
## Setas para os lados escolhem o lugar, E põe ou tira a máquina, setas para cima e para baixo trocam a
## máquina da mão ou o número do botão de repetir, Espaço faz um passo, Enter liga a linha toda, R
## recomeça, 1 a 6 abrem um capítulo e Esc sai; tudo também é clicável. Errar não custa nada.

signal table_closed
## Ela terminou um capítulo e leva a pizza para o Diego.
signal chapter_finished(level: Dictionary)

const GameTheme = preload("res://scripts/game_theme.gd")
const KeyHint = preload("res://scripts/key_hint.gd")
const DeskDrafts = preload("res://scripts/desk_drafts.gd")
const PizzaLine = preload("res://scripts/pizza_line.gd")
const PizzaTasting = preload("res://scripts/pizza_tasting.gd")
const PizzeriaLevels = preload("res://scripts/pizzeria_levels.gd")
const TableSurface = preload("res://scripts/machine_table_surface.gd")
const TablePapers = preload("res://scripts/machine_table_papers.gd")
const TableHeader = preload("res://scripts/machine_table_header.gd")
const TableTrays = preload("res://scripts/machine_table_trays.gd")
const TableNotes = preload("res://scripts/machine_table_notes.gd")
const TableKeys = preload("res://scripts/machine_table_keys.gd")
const QuestionCards = preload("res://scripts/machine_table_cards.gd")
const CARD_SIZE := Vector2(1200, 690)
const BOTTOM_RECT := Rect2(18, 555, 1164, 118)
## A linha toda (Enter) anda mais depressa que um passo só.
const RUN_ALL_SPEED := 1.7
const STAGE_STEPS := {"watch": 0, "fix": 2, "build": 3, "explain": 4}
const NO_CELL := Vector2i(-1, -1)

var is_table_open := false
var level := {}
var stage_index := 0
var line: PizzaLine
var table_keys: TableKeys

var _root: Control
var _card: Control
var _header: TableHeader
var _papers: TablePapers
var _surface: TableSurface
var _trays: TableTrays
var _cards: QuestionCards
var _guessed_card := -1
## Ela já mexeu nesta mesa; muda o bilhete.
var _touched := false
var _miss_count := 0
var _is_picking_plate := false
var _is_explained := false
var _is_running_all := false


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
	center_box.add_child(build_table_card())
	_root.visible = false
	table_keys = TableKeys.new(self)
	add_child(table_keys)


func build_table_card() -> Control:
	_card = Control.new()
	_card.custom_minimum_size = CARD_SIZE
	var frame := Panel.new()
	var frame_style := GameTheme.flat_box(GameTheme.WOOD, 18, 0, 0)
	frame_style.set_border_width_all(4)
	frame_style.border_color = GameTheme.GOLD_SHADOW
	frame.add_theme_stylebox_override("panel", frame_style)
	place_on_card(frame, Rect2(Vector2.ZERO, CARD_SIZE))
	_header = TableHeader.new()
	place_on_card(_header, Rect2(0, 0, 1000, 56))
	_header.chapter_clicked.connect(open_chapter)
	var esc_hint := KeyHint.make(["Esc"], "sair da mesa", close_machine_table)
	esc_hint.inline = true
	_card.add_child(esc_hint)
	esc_hint.position = Vector2(CARD_SIZE.x - 18 - esc_hint.hint_size().x, 8)
	_papers = TablePapers.new()
	place_on_card(_papers, Rect2(24, 60, 1160, 136))
	add_table_surface()
	_trays = TableTrays.new()
	place_on_card(_trays, BOTTOM_RECT)
	_trays.main_pressed.connect(press_main_button)
	_trays.run_all_pressed.connect(run_all)
	_trays.restart_pressed.connect(restart_line)
	_trays.machine_clicked.connect(hold_machine)
	_cards = QuestionCards.new()
	place_on_card(_cards, BOTTOM_RECT)
	_cards.card_picked.connect(pick_card)
	return _card


func add_table_surface() -> void:
	_surface = TableSurface.new()
	place_on_card(_surface, Rect2(Vector2(18, 203), TableSurface.SURFACE_SIZE))
	_surface.place_clicked.connect(use_place)
	_surface.place_hovered.connect(select_place)
	_surface.number_clicked.connect(change_number)
	_surface.plate_clicked.connect(pick_plate)


func place_on_card(part: Control, place: Rect2) -> void:
	part.position = place.position
	part.size = place.size
	_card.add_child(part)


## O estado da pizzaria guardado no núcleo.
static func pizzeria_state() -> Dictionary:
	return SchoolCore.school_state.get("pizzeria", {})


func open_machine_table() -> void:
	is_table_open = true
	_root.visible = true
	open_level(PizzeriaLevels.current_level(pizzeria_state()))


## A tecla ou o clique num capítulo: abre, ou o bilhete diz o que falta.
func open_chapter(level_index: int) -> void:
	if level_index >= PizzeriaLevels.LEVELS.size():
		return
	match PizzeriaLevels.lock_reason(level_index, pizzeria_state()):
		"previous":
			show_mentor_note("O capítulo %d ainda está fechado.\nPrimeiro, termine o capítulo antes dele." % (level_index + 1), "curiosa")
		"report":
			show_mentor_note("O capítulo %d abre depois do seu próximo relatório.\nVamos investigar mais uma pergunta?" % (level_index + 1), "curiosa")
		_:
			open_level(PizzeriaLevels.LEVELS[level_index])


## Abre um capítulo na etapa em que ela parou.
func open_level(new_level: Dictionary) -> void:
	level = new_level
	open_stage(clampi(int(DeskDrafts.load_draft(stage_draft_key()).get("stage", 0)), 0, level["stages"].size() - 1))


func stage_draft_key() -> String:
	return PizzeriaLevels.draft_key(level["id"])


func current_stage() -> Dictionary:
	return level["stages"][stage_index]


func open_stage(new_index: int) -> void:
	stage_index = new_index
	if new_index > 0:
		DeskDrafts.save_draft(stage_draft_key(), {"stage": new_index})
	stop_running()
	_guessed_card = -1
	_touched = false
	_miss_count = 0
	_is_explained = false
	_is_picking_plate = false
	if current_stage()["kind"] != "explain":
		lay_out_stage()
	refresh_table()


## Põe na mesa a linha da etapa. Na de explicar, fica a mesa da etapa anterior.
func lay_out_stage() -> void:
	var stage := current_stage()
	line = PizzaLine.new(stage)
	_surface.tasting = PizzaTasting.new(line) if stage.get("tasting", false) else null
	_papers.show_orders(stage["orders"], PizzeriaLevels.first_order_number(current_stage()), host_id())
	select_first_place()
	if stage.get("already_run", false):
		line.run_to_end()
		start_picking_plate()


func select_first_place() -> void:
	var places := line.focus_cells()
	_surface.selected_cell = places[0] if not places.is_empty() else NO_CELL


static func host_id() -> String:
	return str(pizzeria_state().get("hostId", "diego"))


## O que a mesa espera dela agora: "edit" (montar), "run" (puxar), "guess", "find" (apontar o prato
## errado), "result" (a pizza saiu) ou "explain".
func table_mode() -> String:
	if current_stage()["kind"] == "explain":
		return "explain"
	if line.is_finished():
		return "find" if _is_picking_plate else "result"
	if _guessed_card < 0 and line.steps.size() >= current_stage().get("guess_after", 99):
		return "guess"
	return "run" if line.has_started() else "edit"


## Põe na tela o que a mesa tem agora (sem animação).
func refresh_table() -> void:
	var mode := table_mode()
	var step: int = STAGE_STEPS[current_stage()["kind"]]
	_header.show_chapter(level, 1 if step == 0 and (mode == "guess" or _guessed_card >= 0) else step, pizzeria_state())
	_surface.picking_plate = mode == "find"
	_surface.show_line(line)
	_papers.mark_current_order(line.order_index, line.order_index + (1 if line.is_order_right() else 0))
	_cards.visible = mode == "guess" or (mode == "explain" and not _is_explained)
	_trays.visible = not _cards.visible
	if _cards.visible:
		var question: Dictionary = current_stage()["guess"] if mode == "guess" else current_stage()
		_cards.show_cards(question["question"] if mode == "guess" else "O que você responde para o Diego?", question["cards"])
	_trays.show_trays(line, current_stage()["kind"], mode, main_button_text())
	refresh_note()


func main_button_text() -> String:
	return TableNotes.button_text(table_mode(), line, stage_index == level["stages"].size() - 1)


func refresh_note() -> void:
	var stage := current_stage()
	if stage["kind"] == "explain":
		_papers.show_note(stage["right"] if _is_explained else stage["question"], "", host_id())
		return
	var mode := table_mode()
	var note: Array
	if mode == "find":
		note = TableNotes.note_to_find(stage)
	elif mode == "result":
		note = TableNotes.note_of_result(line, _guessed_card)
	else:
		var has_placed: bool = _touched and line.hand.size() < maxi(1, stage.get("hand", []).size())
		note = TableNotes.note_to_edit(stage, has_placed, _miss_count) if line.order_index == 0 else TableNotes.NOTE_NEXT_ORDER
	show_mentor_note(note[0], note[1])


func show_mentor_note(note: String, expression: String) -> void:
	_papers.show_note(note, expression, str(SchoolCore.school_state.get("mentorCharacterId", "professora_emma")))


func select_place(cell: Vector2i) -> void:
	if table_mode() != "edit" or _surface.selected_cell == cell:
		return
	_surface.selected_cell = cell
	_surface.queue_redraw()


func select_next_place(direction: int) -> void:
	var places := line.focus_cells()
	if not places.is_empty():
		select_place(places[wrapi(places.find(_surface.selected_cell) + direction, 0, places.size())])


## E ou clique num lugar: põe, troca ou tira a máquina; no portão, muda a pergunta.
func use_place(cell: Vector2i) -> void:
	if table_mode() != "edit":
		return
	select_place(cell)
	if line.is_gate_with_choice(cell):
		change_number(1)
	elif line.toggle_slot(cell):
		GameSound.play_sound("book_place" if line.placed.has(cell) else "paper_rub")
		touch_table()


## Setas para cima e para baixo: o número do botão, a pergunta do portão ou a máquina da mão.
func change_number(change: int) -> void:
	if table_mode() != "edit":
		return
	var cell := _surface.selected_cell
	var has_changed := false
	if line.is_gate_with_choice(cell):
		has_changed = line.change_gate_card(change)
	elif line.machine_at(cell).get("dial", false):
		has_changed = line.change_times(cell, change)
	else:
		hold_machine(wrapi(line.held - change, 0, maxi(1, line.hand.size())))
		return
	if has_changed:
		GameSound.play_sound("paper_fold")
		touch_table()


func hold_machine(hand_index: int) -> void:
	if table_mode() == "edit" and line.hold_machine(hand_index):
		GameSound.play_sound("paper_rub")
		refresh_table()


## Ela mudou a mesa. No segundo pedido, a conta volta ao primeiro: os dois saem da mesma mesa.
func touch_table() -> void:
	_touched = true
	if line.order_index > 0:
		line.restart_line()
	refresh_table()


## O botão dourado: puxa a alavanca ou, com a pizza entregue, segue em frente ou tenta de novo.
func press_main_button() -> void:
	if _surface.is_animating():
		return
	match table_mode():
		"edit", "run":
			pull_lever()
		"guess":
			_cards.pick_selected_card()
		"find":
			pick_plate(_surface.picked_plate)
		"explain":
			if _is_explained:
				finish_chapter()
			else:
				_cards.pick_selected_card()
		"result":
			leave_result()


func leave_result() -> void:
	if current_stage()["kind"] == "watch" or line.is_stage_right():
		if stage_index < level["stages"].size() - 1:
			open_stage(stage_index + 1)
		else:
			finish_chapter()
	elif line.is_order_right():
		line.start_next_order()
		refresh_table()
	else:
		restart_line()


## Enter: puxa a alavanca até a próxima parada.
func run_all() -> void:
	if table_mode() in ["edit", "run"] and not _surface.is_animating():
		_is_running_all = true
		pull_lever()
	else:
		press_main_button()


func pull_lever() -> void:
	var step := line.pull_lever()
	if line.is_stage_right() and level["stages"].size() == 1:
		save_completed_level()
	GameSound.play_sound("book_slide")
	_trays.show_trays(line, current_stage()["kind"], "run", "Puxar a alavanca")
	_trays.show_pulled()
	_surface.animate_step(step, finish_lever_pull, RUN_ALL_SPEED if _is_running_all else 1.0)


## A pizza parou. No fim da esteira, a Emma comenta ou, com a mesa de provar, pergunta onde foi.
func finish_lever_pull() -> void:
	GameSound.play_sound("paper_fold")
	if _is_running_all and table_mode() == "run":
		pull_lever()
		return
	_is_running_all = false
	if line.is_finished() and not line.is_order_right() and current_stage()["kind"] != "watch":
		_miss_count += 1
		if _surface.tasting != null:
			start_picking_plate()
	refresh_table()


func start_picking_plate() -> void:
	_is_picking_plate = true
	_surface.picked_plate = _surface.tasting.recipe.keys()[-1]


## Ela aponta o primeiro prato diferente. Certo: a mesa volta com aquele lugar escolhido.
func pick_plate(cell: Vector2i) -> void:
	_surface.picked_plate = cell
	match _surface.tasting.judge_pick(line, cell):
		"found":
			_is_picking_plate = false
			GameSound.play_sound("book_place")
			line.restart_line()
			_surface.selected_cell = cell if cell in line.focus_cells() else line.focus_cells()[0]
			refresh_table()
			show_mentor_note(current_stage()["notes"].get("found", "Isso! Foi aqui que mudou.\nArrume este lugar."), "comemorando")
		"still_right":
			_surface.queue_redraw()
			show_mentor_note("Até aqui os dois pratos são iguais.\nOlhe mais para a frente.", "curiosa")
		"already_wrong":
			_surface.queue_redraw()
			show_mentor_note("Este já chegou errado da máquina de antes.\nOlhe mais para trás.", "curiosa")


func select_next_plate(direction: int) -> void:
	var plates: Array = _surface.tasting.recipe.keys()
	_surface.picked_plate = plates[wrapi(plates.find(_surface.picked_plate) + direction, 0, plates.size())]
	_surface.queue_redraw()


func press_use_key() -> void:
	if table_mode() == "edit":
		use_place(_surface.selected_cell)
	elif table_mode() != "run":
		press_main_button()


func press_side_key(direction: int) -> void:
	match table_mode():
		"edit":
			select_next_place(direction)
		"guess", "explain":
			_cards.select_next_card(direction)
		"find":
			select_next_plate(direction)


func pick_card(card_index: int) -> void:
	if table_mode() == "guess":
		_guessed_card = card_index
		GameSound.play_sound("paper_focus")
		refresh_table()
		show_mentor_note("Você acha que sai a pizza %s.\nPuxe a alavanca para descobrir!" % current_stage()["guess"]["cards"][card_index]["text"], "curiosa")
		return
	var card: Dictionary = current_stage()["cards"][card_index]
	if card.get("right", false):
		_is_explained = true
		save_completed_level()
		GameSound.play_sound("book_place")
		refresh_table()
	else:
		GameSound.play_sound("paper_rub")
		show_mentor_note(card["reply"], "curiosa")


## A fase fica guardada já aqui, mesmo que ela saia com Esc sem falar com o Diego.
func save_completed_level() -> void:
	DeskDrafts.delete_draft(stage_draft_key())
	var write_error: String = SchoolCore.core.complete_pizzeria_level(level["id"])
	if write_error != "":
		push_warning("fase da pizzaria não gravada: " + write_error)
	SchoolCore.reload_school_state()


func restart_line() -> void:
	if not line.has_started() or not table_mode() in ["run", "result"]:
		return
	stop_running()
	line.restart_line()
	GameSound.play_sound("paper_rub")
	refresh_table()


func stop_running() -> void:
	_is_running_all = false
	_surface.stop_animation()


func finish_chapter() -> void:
	close_machine_table()
	chapter_finished.emit(level)


## Termina a animação do passo na hora (teste automático).
func finish_step_animation() -> void:
	_surface.finish_animation()


## O que a mesa mostra agora (para o teste da casa).
func table_texts() -> PackedStringArray:
	return PackedStringArray([_header.header_text(), _papers.note_text(), main_button_text()]) + (_cards.card_texts() if _cards.visible else _trays.tray_texts())


func close_machine_table() -> void:
	stop_running()
	_root.visible = false
	is_table_open = false
	table_closed.emit()
