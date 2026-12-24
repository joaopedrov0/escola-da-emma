extends RefCounted
## A esteira da mesa de máquinas, sem desenho: onde cada máquina está, como está a pizza e o que cada
## puxão da alavanca faz. A pizza anda da esquerda para a direita e cada máquina faz sempre a mesma
## coisa com o que chega nela, certo ou errado; assim ela vê por que a ordem importa.
## A pizza é `{shape: ball | disc, sauce: none | clean | splashed, baked: bool}`.

const BELT := "belt"
const SLOT := "slot"
const MACHINE_NAMES := {"crate": "Caixote", "press": "Prensa", "sauce": "Molho", "oven": "Forno", "window": "Entrega"}
const FRESH_DOUGH := {"shape": "ball", "sauce": "none", "baked": false}
## A massa espera na esteira, logo depois do caixote.
const START_COLUMN := 1

var level := {}
## Coluna do lugar vazio → máquina que ela pôs ali.
var placed := {}
## Máquinas que ainda estão na mão dela.
var hand: Array = []
var pizza := FRESH_DOUGH
var pizza_column := START_COLUMN
## Um passo por máquina: `{machine, column, before, after}`.
var steps: Array = []


func _init(new_level: Dictionary) -> void:
	level = new_level
	hand = level["hand"].duplicate()


func slot_columns() -> Array:
	return range(level["cells"].size()).filter(func(column): return level["cells"][column] == SLOT)


## A máquina daquela coluna, da fase ou posta por ela; "" quando é só esteira.
func machine_at(column: int) -> String:
	var cell: String = level["cells"][column]
	if cell == SLOT:
		return placed.get(column, "")
	return "" if cell == BELT else cell


func has_started() -> bool:
	return not steps.is_empty()


func is_finished() -> bool:
	return has_started() and steps[-1]["machine"] == "window"


## E (ou clique) num lugar vazio: põe a máquina da mão ou, sem nada na mão, traz a que está em outro
## lugar; num lugar ocupado, tira a máquina. Com a esteira andando nada muda. Devolve se mudou.
func toggle_slot(column: int) -> bool:
	if has_started() or not column in slot_columns():
		return false
	if placed.has(column):
		hand.append(placed[column])
		placed.erase(column)
	elif not hand.is_empty():
		placed[column] = hand.pop_front()
	elif not placed.is_empty():
		var other_column: int = placed.keys()[-1]
		placed[column] = placed[other_column]
		placed.erase(other_column)
	return true


## Um puxão da alavanca: a pizza vai até a próxima máquina, que faz o trabalho dela, e para na
## esteira logo depois. Devolve o passo, ou {} se a pizza já foi entregue.
func pull_lever() -> Dictionary:
	if is_finished():
		return {}
	var column := pizza_column
	while machine_at(column) == "":
		column += 1
	var machine := machine_at(column)
	var step := {"machine": machine, "column": column, "before": pizza, "after": pizza_after_machine(machine, pizza)}
	steps.append(step)
	pizza = step["after"]
	pizza_column = column if machine == "window" else column + 1
	return step


static func pizza_after_machine(machine: String, before: Dictionary) -> Dictionary:
	var after := before.duplicate()
	match machine:
		"press":
			after["shape"] = "disc"
			if before["sauce"] == "clean":
				after["sauce"] = "splashed"
		"sauce":
			after["sauce"] = "clean"
		"oven":
			after["baked"] = true
	return after


## Massa nova na esteira, com as máquinas onde ela deixou.
func restart_line() -> void:
	pizza = FRESH_DOUGH
	pizza_column = START_COLUMN
	steps.clear()


func is_order_right() -> bool:
	return is_finished() and pizza == level["order"]["pizza"]


## Qual bilhete da Emma (`level.notes`) vale agora.
func note_key() -> String:
	if not is_finished():
		return "start" if placed.is_empty() else "placed"
	if is_order_right():
		return "right"
	return "ball" if pizza["shape"] == "ball" else "splashed"


## O que aconteceu num passo: o nome curto (embaixo da figura) e a frase.
static func describe_step(step: Dictionary) -> Dictionary:
	match step["machine"]:
		"press":
			if step["after"]["sauce"] == "splashed":
				return {"label": "splash!", "sentence": "a prensa desceu no molho"}
			return {"label": "disco", "sentence": "a prensa fez um disco"}
		"sauce":
			if step["after"]["shape"] == "ball":
				return {"label": "molho", "sentence": "o molho escorreu da bola"}
			return {"label": "molho", "sentence": "o molho cobriu o disco"}
		"oven":
			return {"label": "assada", "sentence": "o forno assou"}
	return {"label": "pronta", "sentence": "a pizza foi entregue"}


## Nome do desenho (`art/pizzaria/`) para o estado da pizza.
static func pizza_picture_name(state: Dictionary) -> String:
	var picture := "massa-bola" if state["shape"] == "ball" else "massa-disco"
	picture += {"none": "", "clean": "-molho", "splashed": "-respingo"}[state["sauce"]]
	return picture + ("-assada" if state["baked"] else "")
