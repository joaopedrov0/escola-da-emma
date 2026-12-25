extends RefCounted
## Confere todos os quebra-cabeças da pizzaria sem abrir a mesa: a solução de cada etapa serve, a mesa
## que ela recebe ainda não está resolvida, e toda montagem errada tem um bilhete que explica o que
## aconteceu. Tenta todas as montagens: máquinas em cada lugar, números dos botões e perguntas do portão.

const PizzaLine = preload("res://scripts/pizza_line.gd")
const PizzaExplainer = preload("res://scripts/pizza_explainer.gd")
const PizzeriaLevels = preload("res://scripts/pizzeria_levels.gd")

var layouts_tried := 0
var solutions_found := 0
var problems: Array = []
## Causa → quantas montagens erradas ela explica, para ver se os bilhetes variam.
var miss_keys := {}


func check_all_puzzles() -> void:
	for level in PizzeriaLevels.LEVELS:
		for stage_index in level["stages"].size():
			var stage: Dictionary = level["stages"][stage_index]
			if stage["kind"] in ["fix", "build"]:
				check_stage(stage, "%s etapa %d" % [level["id"], stage_index + 1])
			elif stage["kind"] == "watch":
				check_watch_stage(stage, level["id"])


## A pizza que sai é a do cartão certo, e só dele.
func check_watch_stage(stage: Dictionary, level_id: String) -> void:
	var pizza := PizzaLine.new(stage).run_to_end()
	var cards: Array = stage["guess"]["cards"]
	var matching := cards.filter(func(card): return PizzaLine.PizzaState.make_pizza(card["pizza"]) == pizza)
	if matching.size() != 1 or not matching[0].get("right", false):
		problems.append("%s: a pizza que sai não é a do cartão certo" % level_id)


func check_stage(stage: Dictionary, stage_name: String) -> void:
	if not is_layout_right(build_solved_line(stage)):
		problems.append("%s: a solução não serve" % stage_name)
	if is_layout_right(PizzaLine.new(stage)):
		problems.append("%s: já vem resolvida" % stage_name)
	var found_before := solutions_found
	var line := PizzaLine.new(stage)
	var machines: Array = line.hand + line.placed.values()
	line.hand = []
	line.placed = {}
	try_machine_places(line, machines, stage_name)
	if solutions_found == found_before:
		problems.append("%s: nenhuma montagem resolve" % stage_name)


static func build_solved_line(stage: Dictionary) -> PizzaLine:
	var line := PizzaLine.new(stage)
	line.placed = {}
	for cell in stage.get("solution", {}):
		line.placed[cell] = PizzaLine.read_machine(stage["solution"][cell])
	for cell in stage.get("solution_times", {}):
		line.fixed_times[cell] = stage["solution_times"][cell]
	line.gate_card = stage.get("solution_card", line.gate_card)
	return line


## Os pedidos da etapa, um depois do outro, com a mesma mesa. Para no primeiro errado.
static func is_layout_right(line: PizzaLine) -> bool:
	line.restart_line()
	while true:
		line.run_to_end()
		if not line.is_order_right():
			return false
		if not line.has_more_orders():
			return true
		line.start_next_order()
	return false


## Cada máquina em cada lugar vazio, ou fora da mesa.
func try_machine_places(line: PizzaLine, machines: Array, stage_name: String) -> void:
	if machines.is_empty():
		try_dial_numbers(line, line.focus_cells().filter(func(cell): return line.machine_at(cell).get("dial", false)), stage_name)
		return
	for cell in line.focus_cells():
		if line.is_slot(cell) and not line.placed.has(cell):
			line.placed[cell] = machines[0].duplicate()
			try_machine_places(line, machines.slice(1), stage_name)
			line.placed.erase(cell)
	try_machine_places(line, machines.slice(1), stage_name)


func try_dial_numbers(line: PizzaLine, dials: Array, stage_name: String) -> void:
	if dials.is_empty():
		for card in line.stage.get("gate", {}).get("cards", [{}]).size():
			line.gate_card = card
			judge_layout(line, stage_name)
		return
	for times in range(1, PizzaLine.MAX_TIMES + 1):
		if line.placed.has(dials[0]):
			line.placed[dials[0]]["times"] = times
		else:
			line.fixed_times[dials[0]] = times
		try_dial_numbers(line, dials.slice(1), stage_name)


func judge_layout(line: PizzaLine, stage_name: String) -> void:
	layouts_tried += 1
	if is_layout_right(line):
		solutions_found += 1
		return
	var miss := PizzaExplainer.explain_miss(line)
	miss_keys[miss["key"]] = miss_keys.get(miss["key"], 0) + 1
	if miss["text"] == "" or line.steps[-1]["machine"] == "lost":
		problems.append("%s: montagem sem explicação: %s" % [stage_name, str(line.placed)])
