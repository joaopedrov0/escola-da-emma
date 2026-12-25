extends RefCounted
## Uma pizza na mesa de máquinas e o que cada máquina faz com ela, certo ou errado. Sem desenho
## (`pizza_picture.gd`) e sem esteira (`pizza_line.gd`). Formato: `{crust: thin | thick, shape: ball |
## disc, sauce: bool, cheese, mushroom, ham: porções, buried, messy, cold: bool, heat: passadas no forno}`.

const FRESH_DOUGH := {
	"crust": "thin", "shape": "ball", "sauce": false, "cheese": 0, "mushroom": 0, "ham": 0,
	## O molho caiu por cima das coberturas; a prensa espirrou tudo; algo entrou depois do forno.
	"buried": false, "messy": false, "cold": false, "heat": 0,
}
const TOPPINGS := ["cheese", "mushroom", "ham"]
## Quantas passadas no forno deixam cada massa dourada.
const GOLDEN_HEAT := {"thin": 1, "thick": 3}


## Uma pizza a partir da massa crua, só com o que muda (`{"shape": "disc", "sauce": true}`).
static func make_pizza(changes: Dictionary) -> Dictionary:
	return FRESH_DOUGH.merged(changes, true)


## raw (crua), pale (clara), golden (dourada) ou burnt (queimada).
static func dough_look(pizza: Dictionary) -> String:
	if pizza["heat"] == 0:
		return "raw"
	var golden: int = GOLDEN_HEAT[pizza["crust"]]
	if pizza["heat"] == golden:
		return "golden"
	return "pale" if pizza["heat"] < golden else "burnt"


static func has_toppings(pizza: Dictionary) -> bool:
	return TOPPINGS.any(func(topping): return pizza[topping] > 0)


## A pizza depois de uma máquina trabalhar uma vez. A de antes não muda.
static func pizza_after_machine(machine_name: String, before: Dictionary) -> Dictionary:
	var after := before.duplicate()
	match machine_name:
		"press":
			if before["shape"] == "ball" and (before["sauce"] or has_toppings(before) or before["heat"] > 0):
				after["messy"] = true
			after["shape"] = "disc"
		"sauce":
			after["buried"] = before["buried"] or has_toppings(before)
			after["cold"] = before["cold"] or before["heat"] > 0
			after["sauce"] = true
		"cheese", "mushroom", "ham":
			after["cold"] = before["cold"] or before["heat"] > 0
			after[machine_name] = before[machine_name] + 1
		"oven":
			after["heat"] = before["heat"] + 1
	return after
