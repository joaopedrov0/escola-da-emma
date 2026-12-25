extends RefCounted
## Os capítulos da mesa de máquinas, quando cada um abre e as conversas com o Diego.
##
## Um capítulo é `{id, title, stages, talk_before, talk_after}`. O `id` é o que fica guardado quando ela
## termina (núcleo, `pizzeria.rs`): não mude o de um capítulo que já saiu. As etapas (`stages`) seguem o
## mesmo caminho: assistir e adivinhar (`watch`), consertar (`fix`), montar (`build`) e explicar (`explain`).
## Uma etapa de mesa tem `rows` (o formato está em `pizza_line.gd`), `orders`, as máquinas já postas
## (`placed`) e na mão (`hand`), uma `solution` (conferida no teste da casa), os bilhetes da Emma
## (`notes`), os textos próprios de um erro (`misses`, chaves de `pizza_explainer.gd`) e a dica do
## segundo erro em diante (`hint`). Com portão, `gate` diz para onde vai cada resposta (`yes`, `no`), as
## perguntas que ela pode escolher (`cards`) e onde fica a placa (`sign`); com caixa de receitas, `box`
## diz quantos lugares ela tem. Um pedido na esteira de baixo tem `lane` 2.

const Basics = preload("res://scripts/pizzeria_chapters_basics.gd")
const Paths = preload("res://scripts/pizzeria_chapters_paths.gd")
const LEVELS := Basics.CHAPTERS + Paths.CHAPTERS
## Quantos relatórios novos abrem cada capítulo depois do primeiro. Com 0, terminar um já abre o seguinte.
const REPORTS_PER_CHAPTER := 1
const TALK_ALL_DONE := [
	["host", "neutra", "A sua máquina está trabalhando muito bem! Quer montar de novo?"],
]
const TALK_WAITING := [
	["host", "neutra", "Por enquanto os pedidos estão em dia, graças a você!"],
	["host", "neutra", "Um pedido novo chega depois do seu próximo relatório. Enquanto isso, a mesa é sua."],
]


static func level_index(level_id: String) -> int:
	return LEVELS.find_custom(func(level): return level["id"] == level_id)


## O nome do rascunho que guarda em que etapa do capítulo ela parou.
static func draft_key(level_id: String) -> String:
	return "pizzaria-" + level_id


static func level_title(level: Dictionary) -> String:
	return "Capítulo %d · %s" % [level_index(level["id"]) + 1, level["title"]]


## O número do primeiro pedido de uma etapa, contado desde o capítulo 1 sem repetir o pedido que continua.
static func first_order_number(stage: Dictionary) -> int:
	var number := 0
	var last_orders: Array = []
	for level in LEVELS:
		for each_stage in level["stages"]:
			if each_stage["kind"] != "explain" and each_stage["orders"] != last_orders:
				number += last_orders.size()
				last_orders = each_stage["orders"]
			if each_stage == stage:
				return number + 1
	return 1


## Por que um capítulo ainda está fechado: "" (aberto), "previous" (falta o anterior) ou "report".
static func lock_reason(index: int, pizzeria: Dictionary) -> String:
	var completed: Array = pizzeria.get("completedLevels", [])
	if SchoolCore.is_pizzeria_trial or LEVELS[index]["id"] in completed or index == 0:
		return ""
	if not LEVELS[index - 1]["id"] in completed:
		return "previous"
	var reports_needed: int = int(pizzeria.get("reportsForInvitation", 0)) + index * REPORTS_PER_CHAPTER
	return "" if int(pizzeria.get("ownReports", 0)) >= reports_needed else "report"


## O capítulo de agora: o primeiro que ela ainda não fez, se já abriu; senão, o último que fez.
static func current_level(pizzeria: Dictionary) -> Dictionary:
	var next_index := next_level_index(pizzeria)
	if next_index < 0:
		return LEVELS[-1]
	return LEVELS[next_index if lock_reason(next_index, pizzeria) == "" else next_index - 1]


## O primeiro capítulo que ela ainda não fez, ou -1.
static func next_level_index(pizzeria: Dictionary) -> int:
	var completed: Array = pizzeria.get("completedLevels", [])
	return LEVELS.find_custom(func(level): return not level["id"] in completed)


static func has_new_chapter(pizzeria: Dictionary) -> bool:
	var next_index := next_level_index(pizzeria)
	return next_index >= 0 and lock_reason(next_index, pizzeria) == ""


## O que o Diego diz quando ela toca a campainha.
static func talk_at_counter(pizzeria: Dictionary) -> Array:
	if has_new_chapter(pizzeria):
		return current_level(pizzeria)["talk_before"]
	return TALK_ALL_DONE if next_level_index(pizzeria) < 0 else TALK_WAITING


## A conversa no formato do roteiro das missões (contrato 3.1), para a mesma cena com os retratos.
static func build_talk_script(lines: Array, host_id: String, mentor_id: String) -> Dictionary:
	var nodes: Array = []
	for line_index in lines.size():
		var line: Array = lines[line_index]
		var is_last: bool = line_index == lines.size() - 1
		nodes.append({"id": line_index + 1, "speaker": host_id if line[0] == "host" else mentor_id, "expressao_esquerda": line[1],
			"expressao_direita": "", "text": line[2], "proximo": null if is_last else line_index + 2, "isFinal": is_last})
	return {"titulo": "O balcão da pizzaria", "personagens": {"esquerda": mentor_id, "direita": host_id}, "roteiro": nodes}
