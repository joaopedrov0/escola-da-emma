extends RefCounted
## O bilhete da Emma quando a pizza não sai como o pedido: o que aconteceu e uma pergunta que ajuda.
## Procura a primeira causa que explica as outras (a bolinha antes do queijo que falta). A etapa pode
## trocar o texto de uma causa em `misses`, com a mesma chave.

const PizzaState = preload("res://scripts/pizza_state.gd")
const PizzaLine = preload("res://scripts/pizza_line.gd")
const TOPPING_NAMES := {"cheese": "queijo", "mushroom": "cogumelo", "ham": "presunto"}


## `{"key": causa, "text": bilhete}` da pizza que acabou de sair errada.
static func explain_miss(line: PizzaLine) -> Dictionary:
	var miss := find_miss(line.pizza, line.ordered_pizza())
	if line.steps[-1]["machine"] == "fallen":
		miss = {"key": "fallen", "text": "A descida deixou a pizza cair da mesa!\nEla serve na esteira de cima, que faz a volta."}
	var misses: Dictionary = line.stage.get("misses", {})
	if misses.has(miss["key"]):
		miss["text"] = misses[miss["key"]]
	return miss


static func find_miss(pizza: Dictionary, wanted: Dictionary) -> Dictionary:
	if pizza["messy"]:
		return {"key": "splashed", "text": "A prensa desceu em cima de tudo e espirrou!\nE se ela trabalhar primeiro?"}
	if pizza["shape"] == "ball":
		return {"key": "ball", "text": "Saiu uma bolinha! Faltou virar disco.\nQual máquina faz isso?"}
	if pizza["cold"]:
		return {"key": "cold", "text": "Uma máquina trabalhou depois do forno, e a pizza ficou fria em cima.\nO que vem antes de assar?"}
	var portion_miss := find_portion_miss(pizza, wanted)
	if not portion_miss.is_empty():
		return portion_miss
	if pizza["sauce"] != wanted["sauce"]:
		return {"key": "sauce", "text": "Faltou o molho de tomate!" if wanted["sauce"] else "Este pedido não leva molho."}
	if pizza["buried"]:
		return {"key": "buried", "text": "O molho caiu por cima e escondeu tudo!\nQuem vem primeiro, o molho ou a cobertura?"}
	return find_oven_miss(pizza)


static func find_portion_miss(pizza: Dictionary, wanted: Dictionary) -> Dictionary:
	for topping in PizzaState.TOPPINGS:
		var got: int = pizza[topping]
		var asked: int = wanted[topping]
		var topping_name: String = TOPPING_NAMES[topping]
		if got == asked:
			continue
		if asked == 0:
			return {"key": topping + "_extra", "text": "Caiu %s, e este pedido não leva %s.\nPor onde a pizza passou?" % [topping_name, topping_name]}
		if got == 0:
			return {"key": topping + "_missing", "text": "Faltou o %s!\nPor onde a pizza passou?" % topping_name}
		var more_or_less := "a mais" if got > asked else "a menos"
		return {"key": "%s_%s" % [topping, "many" if got > asked else "few"],
			"text": "Caiu %s %s, e o pedido quer %s.\nTem %s %s." % [topping_name, count_times(got), count_times(asked), topping_name, more_or_less]}
	return {}


static func find_oven_miss(pizza: Dictionary) -> Dictionary:
	match PizzaState.dough_look(pizza):
		"raw":
			return {"key": "raw", "text": "A pizza saiu crua. Faltou o forno!"}
		"pale":
			return {"key": "pale", "text": "A massa saiu clara.\nEla precisava de mais forno."}
	return {"key": "burnt", "text": "Queimou! A pizza passou vezes demais no forno."}


static func count_times(times: int) -> String:
	return "1 vez" if times == 1 else "%d vezes" % times
