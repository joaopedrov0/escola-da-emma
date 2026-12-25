extends RefCounted
## A mesa de máquinas de uma etapa, sem desenho: o caminho da esteira, onde está cada máquina, como
## está a pizza e o que cada puxão da alavanca faz. Cada máquina faz sempre a mesma coisa com o que
## chega nela, certo ou errado; assim ela vê por que a ordem importa.
##
## A etapa (`pizzeria_levels.gd`) descreve a mesa em três linhas de texto (`rows`), um quadrado por
## palavra: `.` vazio, `>` `<` `^` `v` esteira, `?` lugar vazio, `<?` lugar vazio numa esteira que volta,
## o nome de uma máquina (`queijo` é "cheese") e `gate`, o portão. Uma máquina com `*2` tem o botão de
## repetir no 2. Os lugares de dentro da caixa de receitas ficam na linha `BOX_ROW`.

const PizzaState = preload("res://scripts/pizza_state.gd")
const MACHINE_NAMES := {
	"crate": "Caixote", "press": "Prensa", "sauce": "Molho", "cheese": "Queijo", "mushroom": "Cogumelo", "ham": "Presunto",
	"oven": "Forno", "window": "Entrega", "gate": "Portão", "chute": "Descida", "box": "Caixa",
}
const BELT_TURNS := {">": Vector2i.RIGHT, "<": Vector2i.LEFT, "^": Vector2i.UP, "v": Vector2i.DOWN}
const BOX_ROW := 3
## Onde a pizza para: entregue, caída fora da esteira (uma descida sem nada embaixo) ou perdida.
const LINE_ENDS := ["window", "fallen", "lost"]
const MAX_TIMES := 5
## Uma pizza nunca dá mais voltas que isto: o forno sempre acaba com a volta antes.
const MAX_STEPS := 40

var stage := {}
## Lugar (coluna, linha) → a palavra da etapa ali.
var cells := {}
## Lugar vazio → máquina que está nele agora: `{name, times, dial}`.
var placed := {}
## Máquinas na mão dela e qual está escolhida.
var hand: Array = []
var held := 0
## Portão → qual das perguntas da etapa está no cartão.
var gate_card := 0
## Botões de repetir das máquinas que já vêm na mesa.
var fixed_times := {}
var order_index := 0
var pizza := {}
var pizza_cell := Vector2i.ZERO
## Um passo por máquina: `{machine, cell, path, before, after, exit, times, inner, answer}`.
var steps: Array = []
## Lugar por onde a pizza passou → como ela saiu dali.
var pizza_after_cell := {}


func _init(new_stage: Dictionary) -> void:
	stage = new_stage
	for row in stage["rows"].size():
		var words: PackedStringArray = stage["rows"][row].split(" ", false)
		for column in words.size():
			if words[column] != ".":
				add_cell(Vector2i(column, row), words[column])
	for box_slot in stage.get("box", {}).get("size", 0):
		cells[Vector2i(box_slot, BOX_ROW)] = "?"
	for place in stage.get("placed", {}):
		placed[place] = read_machine(stage["placed"][place])
	hand = stage.get("hand", []).map(read_machine)
	gate_card = stage.get("gate", {}).get("card", 0)
	put_fresh_dough()


func add_cell(cell: Vector2i, word: String) -> void:
	cells[cell] = word
	if word.contains("*"):
		cells[cell] = word.get_slice("*", 0)
		fixed_times[cell] = int(word.get_slice("*", 1))


## "cheese*2" → `{name: cheese, times: 2, dial: true}`.
static func read_machine(word: String) -> Dictionary:
	return {"name": word.get_slice("*", 0), "times": maxi(1, int(word.get_slice("*", 1))), "dial": word.contains("*")}


func order() -> Dictionary:
	return stage["orders"][order_index]


func ordered_pizza() -> Dictionary:
	return PizzaState.make_pizza(order()["pizza"])


## Massa nova na esteira do pedido de agora, com as máquinas onde ela deixou.
func put_fresh_dough() -> void:
	pizza = PizzaState.make_pizza({"crust": ordered_pizza()["crust"]})
	pizza_cell = Vector2i(1, order().get("lane", 1))
	steps = []
	pizza_after_cell = {}


func restart_line() -> void:
	order_index = 0
	put_fresh_dough()


func start_next_order() -> void:
	order_index += 1
	put_fresh_dough()


func is_slot(cell: Vector2i) -> bool:
	return cells.get(cell, "") in ["?", "<?"]


## Os lugares que as setas percorrem: os vazios, os botões de repetir e o portão com mais de uma
## pergunta. Da esquerda para a direita; os de dentro da caixa vêm no fim. Na etapa de assistir, nenhum.
func focus_cells() -> Array:
	if stage["kind"] == "watch":
		return []
	var places := cells.keys().filter(func(cell): return is_slot(cell) or fixed_times.has(cell) or is_gate_with_choice(cell))
	places.sort_custom(func(a, b): return [a.y == BOX_ROW, a.x, a.y] < [b.y == BOX_ROW, b.x, b.y])
	return places


func is_gate_with_choice(cell: Vector2i) -> bool:
	return cells.get(cell, "") == "gate" and stage["gate"]["cards"].size() > 1


## A máquina daquele lugar, da etapa ou posta por ela; vazio quando é só esteira.
func machine_at(cell: Vector2i) -> Dictionary:
	if placed.has(cell):
		return placed[cell]
	var word: String = cells.get(cell, "")
	if not MACHINE_NAMES.has(word):
		return {}
	return {"name": word, "times": fixed_times.get(cell, 1), "dial": fixed_times.has(cell)}


func has_started() -> bool:
	return not steps.is_empty()


func is_finished() -> bool:
	return has_started() and steps[-1]["machine"] in LINE_ENDS


func is_order_right() -> bool:
	return is_finished() and pizza == ordered_pizza()


func has_more_orders() -> bool:
	return order_index < stage["orders"].size() - 1


## Todos os pedidos da etapa saíram certos com a mesma mesa.
func is_stage_right() -> bool:
	return is_order_right() and not has_more_orders()


## E (ou clique) num lugar vazio: põe a máquina escolhida ou, sem nada na mão, traz a única que está em
## outro lugar. Num lugar ocupado, troca pela da mão ou tira. Com a esteira andando nada muda.
func toggle_slot(cell: Vector2i) -> bool:
	if has_started() or not is_slot(cell) or slot_action(cell) == "":
		return false
	var taken: Dictionary = placed.get(cell, {})
	if not hand.is_empty():
		placed[cell] = hand.pop_at(held)
	elif taken.is_empty():
		var other_cell: Vector2i = placed.keys()[-1]
		placed[cell] = placed[other_cell]
		placed.erase(other_cell)
	else:
		placed.erase(cell)
	if not taken.is_empty():
		hand.append(taken)
	held = clampi(held, 0, maxi(0, hand.size() - 1))
	return true


## O que E faz naquele lugar, para a dica: "" quando nada.
func slot_action(cell: Vector2i) -> String:
	if not is_slot(cell):
		return ""
	if placed.has(cell):
		return "Tirar" if hand.is_empty() else "Trocar"
	if not hand.is_empty():
		return "Colocar aqui"
	return "Trazer para cá" if placed.size() == 1 else ""


func hold_machine(hand_index: int) -> bool:
	if hand.size() < 2 or has_started() or hand_index >= hand.size():
		return false
	held = hand_index
	return true


## Muda o número do botão de repetir daquele lugar.
func change_times(cell: Vector2i, change: int) -> bool:
	var machine := machine_at(cell)
	if has_started() or not machine.get("dial", false):
		return false
	var times := clampi(machine["times"] + change, 1, MAX_TIMES)
	if placed.has(cell):
		placed[cell]["times"] = times
	else:
		fixed_times[cell] = times
	return times != machine["times"]


func change_gate_card(direction: int) -> bool:
	if has_started():
		return false
	gate_card = wrapi(gate_card + direction, 0, stage["gate"]["cards"].size())
	return true


func gate_question() -> Dictionary:
	return stage["gate"]["cards"][gate_card]


## O portão olha o pedido ("tem presunto?") ou a cor da massa ("está clara?").
func gate_answer() -> bool:
	var question: Dictionary = gate_question()
	if question.has("order_has"):
		return ordered_pizza()[question["order_has"]] > 0
	return PizzaState.dough_look(pizza) in question["look"]


## Para que lado a pizza sai daquele lugar.
func exit_of(cell: Vector2i) -> Vector2i:
	var word: String = cells.get(cell, "")
	if machine_at(cell).get("name", "") == "chute":
		return cell + Vector2i.DOWN
	if word == "gate":
		return cell + BELT_TURNS[stage["gate"]["yes" if gate_answer() else "no"]]
	return cell + BELT_TURNS.get(word.left(1), Vector2i.RIGHT)


## Um puxão da alavanca: a pizza vai até a próxima máquina, que faz o trabalho dela, e sai para o
## quadrado seguinte. Devolve o passo, ou {} se a pizza já foi entregue.
func pull_lever() -> Dictionary:
	if is_finished():
		return {}
	var path := [pizza_cell]
	var cell := pizza_cell
	while machine_at(cell).get("name", "chute") == "chute" and cells.has(cell):
		pizza_after_cell[cell] = pizza
		cell = exit_of(cell)
		path.append(cell)
	var machine := machine_at(cell)
	var step := {"machine": machine.get("name", "lost" if cells.has(cell) else "fallen"), "cell": cell, "path": path, "before": pizza, "times": machine.get("times", 1), "inner": []}
	if steps.size() >= MAX_STEPS:
		step["machine"] = "lost"
	run_machine(step)
	pizza = step["after"]
	pizza_after_cell[cell] = pizza
	step["exit"] = cell if step["machine"] in LINE_ENDS else exit_of(cell)
	pizza_cell = step["exit"]
	steps.append(step)
	return step


func run_machine(step: Dictionary) -> void:
	var after: Dictionary = step["before"]
	if step["machine"] == "gate":
		step["answer"] = gate_answer()
	elif step["machine"] == "box":
		for machine in box_machines():
			for _time in machine["times"]:
				after = PizzaState.pizza_after_machine(machine["name"], after)
			step["inner"].append({"machine": machine["name"], "after": after})
	else:
		for _time in step["times"]:
			after = PizzaState.pizza_after_machine(step["machine"], after)
			step["inner"].append({"machine": step["machine"], "after": after})
	step["after"] = after


## As máquinas de dentro da caixa de receitas, na ordem.
func box_machines() -> Array:
	return range(stage.get("box", {}).get("size", 0)).map(func(column): return machine_at(Vector2i(column, BOX_ROW))).filter(func(machine): return not machine.is_empty())


## Puxa a alavanca até a entrega. Devolve a pizza que saiu.
func run_to_end() -> Dictionary:
	while not is_finished():
		pull_lever()
	return pizza


## O que aconteceu num passo: o nome curto (embaixo da figura) e a frase.
static func describe_step(step: Dictionary) -> Dictionary:
	var times: int = step["times"]
	match step["machine"]:
		"press":
			if step["after"]["messy"]:
				return {"label": "splash!", "sentence": "a prensa desceu no molho" if step["before"]["sauce"] else "a prensa amassou tudo"}
			return {"label": "disco", "sentence": "a prensa fez um disco"}
		"sauce":
			if step["after"]["shape"] == "ball":
				return {"label": "molho", "sentence": "o molho escorreu da bola"}
			return {"label": "molho", "sentence": "o molho cobriu o disco"}
		"cheese", "mushroom", "ham":
			var topping: String = MACHINE_NAMES[step["machine"]].to_lower()
			return {"label": topping if times == 1 else "%s %dx" % [topping, times], "sentence": "caiu %s" % topping if times == 1 else "caiu %s %d vezes" % [topping, times]}
		"oven":
			return {"label": "forno", "sentence": "o forno assou"} if times == 1 else {"label": "forno %dx" % times, "sentence": "o forno assou %d vezes" % times}
		"gate":
			return {"label": "sim" if step["answer"] else "não", "sentence": "o portão respondeu %s" % ("sim" if step["answer"] else "não")}
		"box":
			return {"label": "caixa", "sentence": "a caixa fez a receita dela" if not step["inner"].is_empty() else "a caixa está vazia"}
		"fallen", "lost":
			return {"label": "caiu", "sentence": "a pizza caiu da esteira"}
	return {"label": "pronta", "sentence": "a pizza foi entregue"}
