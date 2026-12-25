extends RefCounted
## A mesa de provar do capítulo 2: para cada máquina, como a pizza devia ficar (a receita) e como ela
## ficou. O primeiro lugar em que os dois pratos são diferentes é onde está o erro.

const PizzaLine = preload("res://scripts/pizza_line.gd")

## Lugar da máquina → a pizza certa depois dela, da esquerda para a direita.
var recipe := {}


func _init(line: PizzaLine) -> void:
	var recipe_stage: Dictionary = line.stage.duplicate()
	var machines: Dictionary = line.stage.get("recipe", line.stage.get("solution", {}))
	recipe_stage["placed"] = {}
	recipe_stage["hand"] = []
	var recipe_line := PizzaLine.new(recipe_stage)
	for cell in machines:
		recipe_line.cells[cell] = "?"
		recipe_line.placed[cell] = PizzaLine.read_machine(machines[cell])
	recipe_line.run_to_end()
	for step in recipe_line.steps:
		if step["machine"] != "window":
			recipe[step["cell"]] = step["after"]


## O primeiro lugar em que o prato saiu diferente da receita, ou (-1, -1).
func first_difference(line: PizzaLine) -> Vector2i:
	for cell in recipe:
		if line.pizza_after_cell.has(cell) and line.pizza_after_cell[cell] != recipe[cell]:
			return cell
	return Vector2i(-1, -1)


## O que a Emma diz quando ela aponta um prato: "found", "still_right" (até ali estava igual) ou
## "already_wrong" (já vinha errado antes).
func judge_pick(line: PizzaLine, picked: Vector2i) -> String:
	var first := first_difference(line)
	if picked == first:
		return "found"
	return "still_right" if picked.x < first.x else "already_wrong"
