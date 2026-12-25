extends RefCounted
## O que a Emma escreve no bilhete da mesa de máquinas, com a expressão dela: `[texto, expressão]`.
## Os textos de cada etapa ficam em `notes`, nos capítulos; os de um erro vêm de `pizza_explainer.gd`.

const PizzaLine = preload("res://scripts/pizza_line.gd")
const PizzaExplainer = preload("res://scripts/pizza_explainer.gd")
const NOTE_NEXT_ORDER := ["Agora o segundo pedido, sem mudar nada na mesa.\nVai sair certo também?", "curiosa"]
const MISS_FACES := {"splashed": "surpresa", "burnt": "surpresa", "ball": "investigadora"}


## Antes de puxar a alavanca. Do segundo erro em diante, a dica da etapa.
static func note_to_edit(stage: Dictionary, has_placed: bool, miss_count: int) -> Array:
	if miss_count > 1 and stage.has("hint"):
		return [stage["hint"], "curiosa"]
	var notes: Dictionary = stage["notes"]
	var first_choice := "placed" if has_placed or not notes.has("start") else "start"
	return [notes.get(first_choice, notes.get("start", "")), "curiosa"]


static func note_to_find(stage: Dictionary) -> Array:
	return [stage["notes"].get("find", "Olhe os pratos embaixo das máquinas.\nQual é o primeiro que ficou diferente da receita?"), "investigadora"]


## A pizza saiu: se o palpite acertou, o que deu errado, ou o parabéns.
static func note_of_result(line: PizzaLine, guessed_card: int) -> Array:
	var notes: Dictionary = line.stage["notes"]
	if line.stage["kind"] == "watch":
		var guessed_right: bool = line.stage["guess"]["cards"][guessed_card].get("right", false)
		return [notes["right"], "comemorando"] if guessed_right else [notes["wrong"], "surpresa"]
	if not line.is_order_right():
		var miss := PizzaExplainer.explain_miss(line)
		return [miss["text"], MISS_FACES.get(miss["key"], "curiosa")]
	if line.has_more_orders():
		return ["O primeiro pedido saiu certo!\nAgora o próximo, na mesma mesa.", "comemorando"]
	return [notes["right"], "comemorando"]


## O texto do botão dourado, pelo que a mesa espera dela agora.
static func button_text(mode: String, line: PizzaLine, is_last_stage: bool) -> String:
	match mode:
		"find":
			return "É este prato!"
		"explain":
			return "Falar com o Diego"
		"result":
			if line.stage["kind"] == "watch":
				return "Continuar"
			if not line.is_order_right():
				return "Tentar de novo"
			if line.has_more_orders():
				return "Próximo pedido"
			return "Levar para o Diego" if is_last_stage else "Continuar"
	return "Puxar a alavanca"
