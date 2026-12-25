extends RefCounted
## A parte da pizzaria no teste da casa (`-- --house-check`): a porta da frente fechada, à espera da
## carta e aberta; todos os quebra-cabeças conferidos (`pizzeria_puzzle_check.gd`); cada capítulo jogado
## do começo ao fim com as teclas da mesa, com erros no caminho; a fase guardada, o próximo capítulo à
## espera de um relatório e as conversas no balcão. Devolve as etapas para `house_check_runner.gd`.

const PizzeriaLevels = preload("res://scripts/pizzeria_levels.gd")
const PizzeriaPuzzleCheck = preload("res://scripts/pizzeria_puzzle_check.gd")
const REPORTS_FOR_INVITATION := 3

var _steps: Array = []


## Cada etapa é `[passou, nome, detalhe]`.
func run_pizzeria_check(house: Node) -> Array:
	var visit = house.pizzeria_visit()
	_check_front_door(house, visit)
	house._emma.position = visit.ARRIVAL_TILE * visit.TILE
	_check_puzzles()
	_check_wrong_lines(house, visit)
	for level_index in PizzeriaLevels.LEVELS.size():
		_check_chapter(house, visit, level_index)
	_check_second_order(visit)
	_check_all_done(house, visit)
	_check_school_reset(visit)
	return _steps


func _write_report() -> void:
	SchoolCore.core.create_report(JSON.stringify({"discoveryText": "Descoberta para o Diego", "missionTitle": "Pizzaria"}))
	SchoolCore.reload_school_state()


func _check_front_door(house: Node, visit) -> void:
	visit.refresh_pizzeria_signs()
	var closed: bool = visit.front_door().thought_text == visit.THOUGHT_NOT_INVITED and not visit.front_door().is_usable()
	for _report in REPORTS_FOR_INVITATION:
		if not visit.pizzeria_state().get("invited", false):
			_write_report()
	var waiting: bool = visit.front_door().thought_text == visit.THOUGHT_LETTER_WAITING
	house.mailbox_panel().mark_letter_read(visit.pizzeria_state().get("invitationLetterId", ""))
	visit.refresh_pizzeria_signs()
	var opened: bool = visit.front_door().is_usable() and visit.front_door().has_news
	house.open_house_object_closeup(visit.front_door())
	_steps.append([closed and waiting and opened and visit.is_visiting, "porta da frente e convite do Diego",
		"fechada %s, carta à espera %s, aberta %s, na pizzaria %s" % [closed, waiting, opened, visit.is_visiting]])


func _check_puzzles() -> void:
	var puzzles := PizzeriaPuzzleCheck.new()
	puzzles.check_all_puzzles()
	_steps.append([puzzles.problems.is_empty(), "todo quebra-cabeça tem solução e todo erro tem explicação",
		"%d montagens, %d certas, causas %s %s" % [puzzles.layouts_tried, puzzles.solutions_found, str(puzzles.miss_keys), " / ".join(PackedStringArray(puzzles.problems.slice(0, 5)))]])


func _check_wrong_lines(house: Node, visit) -> void:
	visit.open_machine_table()
	var table = visit.machine_table()
	_play_line(table)
	var forgotten: String = table.table_texts()[1]
	_press_key(table, KEY_R)
	_press_key(table, KEY_RIGHT)
	_press_key(table, KEY_E)
	_play_line(table)
	var splashed: String = table.table_texts()[1]
	_press_key(table, KEY_SPACE)
	var hinted: bool = table.table_texts()[1].begins_with("Dica")
	var still_open: bool = visit.completed_levels().is_empty()
	_steps.append([forgotten.contains("bolinha") and splashed.contains("espirrou") and hinted and still_open, "pizza errada mostra o que aconteceu, e a dica vem depois",
		"%s | %s | dica %s, fase aberta %s" % [forgotten.get_slice("\n", 0), splashed.get_slice("\n", 0), hinted, still_open]])
	_press_key(table, KEY_ESCAPE)
	_steps.append([not visit.is_table_open() and house._emma.can_walk, "Esc sai da mesa de máquinas", "ela volta a andar"])


## O capítulo inteiro, e antes dele a tranca: sem o relatório novo, a tecla dele não abre.
func _check_chapter(house: Node, visit, level_index: int) -> void:
	var level: Dictionary = PizzeriaLevels.LEVELS[level_index]
	var table = visit.machine_table()
	var was_locked := true
	if level_index > 0:
		visit.open_machine_table()
		_press_key(table, KEY_1 + level_index)
		was_locked = table.level["id"] != level["id"] and table.table_texts()[1].contains("relatório")
		_press_key(table, KEY_ESCAPE)
		_write_report()
	visit.open_machine_table()
	var opened: bool = table.level["id"] == level["id"]
	var log_line: Array = []
	for stage_index in level["stages"].size():
		if table.stage_index == stage_index:
			log_line.append(_play_stage(table))
	var saved: bool = level["id"] in visit.completed_levels()
	var talking: bool = house.mission_scene_panel().is_scene_open and not visit.is_table_open()
	house.mission_scene_panel().close_mission_scene()
	_steps.append([was_locked and opened and saved and talking and house._emma.can_walk, "capítulo %d do começo ao fim" % (level_index + 1),
		"fechado antes %s, aberto %s, guardado %s, conversa %s | %s" % [was_locked, opened, saved, talking, " > ".join(PackedStringArray(log_line))]])


## Mexer na mesa no segundo pedido volta ao primeiro: os dois têm de sair da mesma montagem.
func _check_second_order(visit) -> void:
	visit.open_machine_table()
	var table = visit.machine_table()
	table.open_level(PizzeriaLevels.LEVELS[PizzeriaLevels.level_index("capitulo_4_portao")])
	table.open_stage(1)
	_lay_solution(table)
	_play_line(table)
	_press_key(table, KEY_SPACE)
	var second_order: int = table.line.order_index
	_press_key(table, KEY_E)
	_steps.append([second_order == 1 and table.line.order_index == 0, "mudar a mesa no segundo pedido recomeça do primeiro", "pedido %d, depois %d" % [second_order + 1, table.line.order_index + 1]])
	_press_key(table, KEY_ESCAPE)


func _check_all_done(house: Node, visit) -> void:
	visit.talk_at_counter()
	var line: String = house.mission_scene_panel()._current_node["text"]
	house.mission_scene_panel().close_mission_scene()
	visit.open_machine_table()
	var reopened: String = visit.machine_table().level["id"]
	_press_key(visit.machine_table(), KEY_ESCAPE)
	visit.leave_pizzeria()
	_steps.append([line == PizzeriaLevels.TALK_ALL_DONE[0][2] and reopened == PizzeriaLevels.LEVELS[-1]["id"] and not visit.is_visiting and not visit.front_door().has_news,
		"pizzaria inteira feita", line])


## Depois de um recomeço feito pelos pais, a porta fecha até o convite chegar e ser lido outra vez.
func _check_school_reset(visit) -> void:
	var kept_state: Dictionary = SchoolCore.school_state["pizzeria"]
	SchoolCore.school_state["pizzeria"] = kept_state.merged({"invited": false, "completedLevels": [], "ownReports": 0}, true)
	visit.refresh_pizzeria_signs()
	var closed: bool = visit.front_door().thought_text == visit.THOUGHT_NOT_INVITED
	SchoolCore.school_state["pizzeria"] = kept_state.merged({"completedLevels": []}, true)
	visit.refresh_pizzeria_signs()
	var waiting: bool = visit.front_door().thought_text == visit.THOUGHT_LETTER_WAITING
	SchoolCore.reload_school_state()
	_steps.append([closed and waiting, "porta da pizzaria fecha depois de um recomeço", "fechada %s, convite novo à espera %s" % [closed, waiting]])


## Joga uma etapa com as teclas, errando antes quando dá, e segue para a próxima.
func _play_stage(table) -> String:
	var stage: Dictionary = table.current_stage()
	match stage["kind"]:
		"watch":
			_play_line(table)
		"explain":
			_pick_card(table, stage["cards"].find_custom(func(card): return not card.get("right", false)))
			var was_refused: bool = table.table_mode() == "explain" and not table._is_explained
			_pick_card(table, stage["cards"].find_custom(func(card): return card.get("right", false)))
			if not was_refused:
				return "explain: aceitou o cartão errado"
		_:
			if table.table_mode() == "find":
				table.pick_plate(table._surface.tasting.first_difference(table.line))
			else:
				_play_line(table)
				if table.table_mode() == "find":
					table.pick_plate(table._surface.tasting.first_difference(table.line))
				else:
					_press_key(table, KEY_R)
			_lay_solution(table)
			_play_line(table)
			while table.line.is_order_right() and table.line.has_more_orders():
				_press_key(table, KEY_SPACE)
				_play_line(table)
	var note: String = table.table_texts()[1].get_slice("\n", 0)
	_press_key(table, KEY_SPACE)
	return "%s: %s" % [stage["kind"], note]


func _lay_solution(table) -> void:
	var solved = PizzeriaPuzzleCheck.build_solved_line(table.current_stage())
	table.line.placed = solved.placed
	table.line.fixed_times = solved.fixed_times
	table.line.gate_card = solved.gate_card
	table.line.hand = []
	table.touch_table()


func _pick_card(table, card_index: int) -> void:
	while table._cards.selected_card != card_index:
		_press_key(table, KEY_RIGHT)
	_press_key(table, KEY_E)


## Puxa a alavanca até a entrega, respondendo ao palpite no caminho.
func _play_line(table) -> void:
	for _pull in table.PizzaLine.MAX_STEPS:
		if table.table_mode() == "guess":
			_press_key(table, KEY_E)
		if table.line.is_finished():
			return
		_press_key(table, KEY_SPACE)
		table.finish_step_animation()


func _press_key(table, key: Key) -> void:
	var key_event := InputEventKey.new()
	key_event.keycode = key
	key_event.physical_keycode = key
	key_event.pressed = true
	table.table_keys.press_table_key(key_event)
