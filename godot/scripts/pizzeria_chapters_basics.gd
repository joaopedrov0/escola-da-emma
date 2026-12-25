extends RefCounted
## Capítulos 1 a 3 da pizzaria: a ordem das máquinas, achar o erro e repetir um passo.
## O formato está em `pizzeria_levels.gd`.

const CHAPTERS := [
	{
		"id": "capitulo_1_prensa",
		"title": "A primeira pizza",
		"stages": [{
			"kind": "build",
			"rows": ["", "crate > ? > sauce > ? > oven > > window", ""],
			"hand": ["press"],
			"solution": {Vector2i(2, 1): "press"},
			"orders": [{"text": "Uma pizza de tomate, bem redonda!", "pizza": {"shape": "disc", "sauce": true, "heat": 1}}],
			"notes": {
				"start": "Esta é a prensa: ela amassa a bola de massa e faz um disco.\nOnde ela entra: antes ou depois do molho?",
				"placed": "Agora puxe a alavanca e veja o que acontece.\nDá para mudar de ideia e tentar quantas vezes quiser.",
				"right": "É a pizza do pedido! Primeiro o disco, depois o molho.\nA ordem das máquinas faz diferença.",
			},
			"misses": {
				"ball": "Assou uma bolinha! Faltou virar disco.\nQual máquina faz isso?",
				"splashed": "O molho espirrou para todo lado!\nE se a prensa trabalhar antes do molho?",
			},
			"hint": "Dica: o molho só fica no lugar em cima de um disco.\nPonha a prensa antes dele.",
		}],
		"talk_before": [
			["host", "curiosa", "Que bom que você veio! Os pedidos não param de chegar, e eu faço uma pizza de cada vez."],
			["mentor", "curiosa", "Trouxe as peças de uma máquina de pizza. Cada máquina faz uma coisa só, e a ordem delas importa."],
			["host", "neutra", "O primeiro pedido é uma pizza de tomate. Você monta a linha na mesa para mim?"],
		],
		"talk_after": [
			["host", "comemorando", "Olha só, uma pizza redondinha, com o molho no lugar!"],
			["mentor", "comemorando", "A máquina segue os passos na ordem em que você montou. Uma lista de passos em ordem se chama algoritmo."],
		],
	},
	{
		"id": "capitulo_2_provar",
		"title": "O que deu errado?",
		"stages": [
			{
				"kind": "watch",
				"tasting": true,
				"rows": ["", "crate > press > sauce > mushroom > oven > > window", ""],
				"recipe": {Vector2i(6, 1): "cheese"},
				"orders": [{"text": "Molho e queijo.", "pizza": {"shape": "disc", "sauce": true, "cheese": 1, "heat": 1}}],
				"guess_after": 2,
				"guess": {
					"question": "Olhe o cartão do próximo braço. Que pizza vai sair?",
					"cards": [
						{"pizza": {"shape": "disc", "sauce": true, "cheese": 1, "heat": 1}, "text": "com queijo"},
						{"pizza": {"shape": "disc", "sauce": true, "mushroom": 1, "heat": 1}, "text": "com cogumelo", "right": true},
						{"pizza": {"shape": "disc", "sauce": true, "heat": 1}, "text": "só molho"},
					],
				},
				"notes": {
					"start": "Embaixo de cada máquina tem dois pratos: a receita e o que saiu.\nPuxe a alavanca e compare.",
					"right": "Você leu a linha direitinho: saiu com cogumelo.\nMas o Diego pediu queijo!",
					"wrong": "Saiu com cogumelo! A máquina obedece ao cartão dela.\nMas o Diego pediu queijo!",
				},
			},
			{
				"kind": "fix",
				"tasting": true,
				"already_run": true,
				"rows": ["", "crate > press > sauce > ? > oven > > window", ""],
				"placed": {Vector2i(6, 1): "mushroom"},
				"hand": ["cheese"],
				"solution": {Vector2i(6, 1): "cheese"},
				"orders": [{"text": "Molho e queijo.", "pizza": {"shape": "disc", "sauce": true, "cheese": 1, "heat": 1}}],
				"notes": {
					"found": "Isso! Até ali os dois pratos eram iguais.\nTroque a máquina deste lugar.",
					"placed": "Puxe a alavanca e prove de novo.",
					"right": "Agora todos os pratos são iguais.\nVocê arrumou só o que estava errado!",
				},
				"hint": "Dica: o cartão do braço mostra o que ele põe.\nO pedido quer queijo.",
			},
			{
				"kind": "build",
				"tasting": true,
				"already_run": true,
				"rows": ["", "crate ? > ? > ? > ? > oven > window", ""],
				"placed": {Vector2i(1, 1): "sauce", Vector2i(3, 1): "press", Vector2i(5, 1): "cheese", Vector2i(7, 1): "mushroom"},
				"solution": {Vector2i(1, 1): "press", Vector2i(3, 1): "sauce", Vector2i(5, 1): "cheese", Vector2i(7, 1): "mushroom"},
				"orders": [{"text": "Molho, queijo e cogumelo.", "pizza": {"shape": "disc", "sauce": true, "cheese": 1, "mushroom": 1, "heat": 1}}],
				"notes": {
					"find": "O Diego montou esta sozinho. Quase todos os pratos estão diferentes!\nQual é o primeiro?",
					"found": "Isso! Dali em diante, tudo já vinha errado.\nArrume a partir deste lugar.",
					"placed": "Puxe a alavanca e prove de novo.",
					"right": "Um erro só, lá no começo, estragava a pizza inteira.\nE você achou!",
				},
				"hint": "Dica: a massa precisa virar disco antes de tudo.\nTroque a prensa e o molho de lugar.",
			},
			{
				"kind": "explain",
				"question": "Por que a gente procura o primeiro prato diferente?",
				"cards": [
					{"machine": "oven", "text": "O erro é sempre do forno", "reply": "Desta vez o forno trabalhou direito.\nOlhe onde os pratos ficaram diferentes."},
					{"pizza": {"shape": "disc", "messy": true, "sauce": true}, "text": "Dali em diante, tudo já vem errado", "right": true},
					{"machine": "window", "text": "O último prato conta tudo", "reply": "O último prato diz que deu errado,\nmas não diz onde."},
				],
				"right": "Boa! Agora eu sei onde procurar.",
			},
		],
		"talk_before": [
			["host", "curiosa", "Uma pizza saiu errada, e eu não descobri por quê!"],
			["mentor", "investigadora", "Trouxe a mesa de provar. Ela mostra como a pizza devia ficar depois de cada máquina."],
		],
		"talk_after": [
			["mentor", "comemorando", "Você achou o primeiro lugar errado e arrumou só ele. Quem programa chama isso de depurar."],
		],
	},
	{
		"id": "capitulo_3_repetir",
		"title": "Queijo extra",
		"stages": [
			{
				"kind": "watch",
				"rows": ["", "crate > press > sauce > cheese*2 > oven > > window", ""],
				"orders": [{"text": "Molho e queijo 3 vezes.", "pizza": {"shape": "disc", "sauce": true, "cheese": 3, "heat": 1}}],
				"guess_after": 2,
				"guess": {
					"question": "O botão de repetir está no 2. Que pizza vai sair?",
					"cards": [
						{"pizza": {"shape": "disc", "sauce": true, "cheese": 1, "heat": 1}, "text": "com queijo 1 vez"},
						{"pizza": {"shape": "disc", "sauce": true, "cheese": 2, "heat": 1}, "text": "com queijo 2 vezes", "right": true},
						{"pizza": {"shape": "disc", "sauce": true, "cheese": 3, "heat": 1}, "text": "com queijo 3 vezes"},
					],
				},
				"notes": {
					"start": "Este braço tem um botão de repetir.\nPuxe a alavanca e conte as luzes.",
					"right": "Isso! O braço fez o mesmo passo 2 vezes.\nMas o pedido quer 3.",
					"wrong": "Conte as luzes: o braço repetiu 2 vezes, o número do botão.\nE o pedido quer 3.",
				},
			},
			{
				"kind": "fix",
				"rows": ["", "crate > press > sauce > cheese*2 > oven > > window", ""],
				"solution_times": {Vector2i(6, 1): 3},
				"orders": [{"text": "Molho e queijo 3 vezes.", "pizza": {"shape": "disc", "sauce": true, "cheese": 3, "heat": 1}}],
				"notes": {
					"start": "Mude o número do botão de repetir para a pizza sair como o pedido.",
					"right": "Três vezes, com um braço só!",
				},
				"hint": "Dica: conte os queijos na figura do pedido.\nO botão precisa do mesmo número.",
			},
			{
				"kind": "build",
				"rows": ["", "crate > press > ? > ? > ? > oven window", ""],
				"hand": ["cheese*1", "mushroom*1", "sauce"],
				"solution": {Vector2i(4, 1): "sauce", Vector2i(6, 1): "cheese*2", Vector2i(8, 1): "mushroom*4"},
				"orders": [{"text": "Molho, queijo 2 vezes e cogumelo 4 vezes.", "pizza": {"shape": "disc", "sauce": true, "cheese": 2, "mushroom": 4, "heat": 1}}],
				"notes": {
					"start": "Agora a linha é sua! Ponha as três máquinas\ne escolha o número de cada botão.",
					"placed": "Falta pouco. Os números dos botões combinam com o pedido?",
					"right": "Cada botão com o seu número. Perfeita!",
				},
				"hint": "Dica: primeiro o molho. Depois, o queijo com o botão no 2\ne o cogumelo com o botão no 4.",
			},
			{
				"kind": "explain",
				"question": "Por que um braço só bastou para pôr cogumelo 4 vezes?",
				"cards": [
					{"machine": "sauce", "text": "O molho trouxe mais cogumelo", "reply": "O molho só põe molho!\nOlhe o que o botão faz com o braço."},
					{"machine": "crate", "text": "A pizza deu 4 voltas na mesa", "reply": "A pizza passou uma vez só.\nQuem trabalhou 4 vezes?"},
					{"machine": "mushroom", "times": 4, "text": "O botão repete o mesmo passo", "right": true},
				],
				"right": "Boa! Assim sobra espaço na mesa.",
			},
		],
		"talk_before": [
			["host", "curiosa", "Este cliente adora queijo. Quer queijo três vezes!"],
			["mentor", "curiosa", "Três braços iguais encheriam a mesa. Trouxe um botão de repetir, que se encaixa no braço."],
		],
		"talk_after": [
			["mentor", "comemorando", "Fazer o mesmo passo um certo número de vezes se chama repetição."],
		],
	},
]
