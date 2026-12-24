extends RefCounted
## As fases da mesa de máquinas e as conversas com o Diego. Uma fase nova é mais uma entrada em
## `LEVELS`: a esteira da esquerda para a direita (`cells`), as máquinas na mão dela (`hand`), o pedido
## e o que a Emma diz em cada momento. O `id` é o que fica guardado quando ela termina (núcleo,
## `pizzeria.rs`): não mude o de uma fase que já saiu.

const LEVELS := [
	{
		"id": "capitulo_1_prensa",
		"title": "Capítulo 1 · A primeira pizza",
		## `belt` é esteira, `slot` um lugar vazio; o resto são máquinas de `PizzaLine.MACHINE_NAMES`.
		"cells": ["crate", "belt", "slot", "belt", "sauce", "belt", "slot", "belt", "oven", "belt", "belt", "window"],
		"hand": ["press"],
		"order": {"number": "PEDIDO Nº 1", "text": "Uma pizza de tomate, bem redonda!", "pizza": {"shape": "disc", "sauce": "clean", "baked": true}},
		"notes": {
			"start": "Esta é a prensa: ela amassa a bola de massa e faz um disco.\nOnde ela entra: antes ou depois do molho?",
			"placed": "Agora puxe a alavanca e veja o que acontece.\nDá para mudar de ideia e tentar quantas vezes quiser.",
			"right": "É a pizza do pedido! Primeiro o disco, depois o molho.\nA ordem das máquinas faz diferença.",
			"ball": "Assou uma bolinha! Faltou virar disco.\nQual máquina faz isso?",
			"splashed": "O molho espirrou para todo lado!\nE se a prensa trabalhar antes do molho?",
		},
	},
]

## Conversas no balcão: quem fala (`host` é o Diego, `mentor` a Professora Emma), a expressão dela e o texto.
const TALK_BEFORE_ORDER := [
	["host", "curiosa", "Que bom que você veio! Os pedidos não param de chegar, e eu faço uma pizza de cada vez."],
	["mentor", "curiosa", "Trouxe as peças de uma máquina de pizza. Cada máquina faz uma coisa só, e a ordem delas importa."],
	["host", "neutra", "O primeiro pedido é uma pizza de tomate. Você monta a linha na mesa para mim?"],
]
const TALK_AFTER_ORDER := [
	["host", "comemorando", "Olha só, uma pizza redondinha, com o molho no lugar!"],
	["mentor", "comemorando", "A máquina segue os passos na ordem em que você montou. Uma lista de passos em ordem se chama algoritmo."],
	["host", "comemorando", "Obrigado pela ajuda! Quando chegar um pedido mais difícil, eu chamo você."],
]
const TALK_ALL_DONE := [
	["host", "neutra", "A sua máquina está trabalhando muito bem! Quer montar de novo?"],
]


## A fase de agora: a primeira que ela ainda não fez ou, com todas feitas, a última.
static func current_level(completed_levels: Array) -> Dictionary:
	for level in LEVELS:
		if not level["id"] in completed_levels:
			return level
	return LEVELS[-1]


static func are_all_levels_done(completed_levels: Array) -> bool:
	return LEVELS.all(func(level): return level["id"] in completed_levels)


## A conversa no formato do roteiro das missões (contrato 3.1), para a mesma cena com os retratos.
static func build_talk_script(lines: Array, host_id: String, mentor_id: String) -> Dictionary:
	var nodes: Array = []
	for line_index in lines.size():
		var line: Array = lines[line_index]
		var is_last: bool = line_index == lines.size() - 1
		nodes.append({"id": line_index + 1, "speaker": host_id if line[0] == "host" else mentor_id, "expressao_esquerda": line[1],
			"expressao_direita": "", "text": line[2], "proximo": null if is_last else line_index + 2, "isFinal": is_last})
	return {"titulo": "O balcão da pizzaria", "personagens": {"esquerda": mentor_id, "direita": host_id}, "roteiro": nodes}
