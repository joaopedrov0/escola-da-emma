extends RefCounted
## Os capítulos 4 a 6 da pizzaria, em que a esteira tem mais de um caminho: o portão (condição), a volta
## ao forno (repetir até) e a caixa de receitas (função). O formato está em `pizzeria_levels.gd`.

const MUSHROOM_PIZZA := {"shape": "disc", "sauce": true, "mushroom": 1, "heat": 1}
const HAM_PIZZA := {"shape": "disc", "sauce": true, "ham": 1, "heat": 1}
const CHEESE_MUSHROOM_PIZZA := {"shape": "disc", "sauce": true, "cheese": 1, "mushroom": 1, "heat": 1}
const CHEESE_HAM_PIZZA := {"shape": "disc", "sauce": true, "cheese": 1, "ham": 1, "heat": 1}
const THIN_PIZZA := {"shape": "disc", "sauce": true, "cheese": 1, "heat": 1}
const THICK_PIZZA := {"crust": "thick", "shape": "disc", "sauce": true, "cheese": 1, "heat": 3}
const ASK_HAM := {"picture": "ham", "order_has": "ham", "text": "Tem presunto?"}
const ASK_MUSHROOM := {"picture": "mushroom", "order_has": "mushroom", "text": "Tem cogumelo?"}
const ASK_PALE := {"picture": "pale", "look": ["raw", "pale"], "text": "Está clara?"}
const ASK_GOLDEN := {"picture": "golden", "look": ["golden"], "text": "Está dourada?"}
const RETURN_BELT := ". v < < <? < <? < < . . ."
const RETURN_MISSES := {
	"cold": "A pizza já assada passou de novo nos braços!\nPara onde ela precisa voltar?",
	"burnt": "Queimou! O portão mandou voltar uma pizza que já estava dourada.",
	"pale": "A massa saiu clara: o portão deixou passar cedo demais.\nO que ele precisa perguntar?",
}
const BOX_MISSES := {
	"mushroom_extra": "Caiu cogumelo na pizza de presunto!\nO que está na caixa vai para as duas linhas.",
	"ham_extra": "Caiu presunto na pizza de cogumelo!\nO que está na caixa vai para as duas linhas.",
}

const CHAPTERS := [
	{
		"id": "capitulo_4_portao",
		"title": "Dois tipos de pedido",
		"stages": [
			{
				"kind": "watch",
				"rows": [". . . . > > > mushroom v . . .", "crate > press sauce gate . . . > > oven window", ". . . . > > > ham ^ . . ."],
				"gate": {"yes": "v", "no": "^", "cards": [ASK_HAM], "sign": Vector2(5, 1)},
				"orders": [{"text": "Molho e cogumelo.", "pizza": MUSHROOM_PIZZA}],
				"guess_after": 2,
				"guess": {
					"question": "O portão vai ler o pedido. Que pizza vai sair?",
					"cards": [
						{"pizza": HAM_PIZZA, "text": "com presunto"},
						{"pizza": MUSHROOM_PIZZA, "text": "com cogumelo", "right": true},
						{"pizza": {"shape": "disc", "sauce": true, "heat": 1}, "text": "só com molho"},
					],
				},
				"notes": {
					"start": "O portão lê o pedido e pergunta: tem presunto?\nA resposta escolhe o caminho.",
					"right": "Isso! O pedido não tem presunto,\nentão o portão mandou para cima.",
					"wrong": "O pedido não tem presunto.\nEntão o portão respondeu não e mandou para cima.",
				},
			},
			{
				"kind": "fix",
				"rows": [". . . . > > > ? v . . .", "crate > press sauce gate . . . > > oven window", ". . . . > > > ? ^ . . ."],
				"gate": {"yes": "v", "no": "^", "cards": [ASK_HAM], "sign": Vector2(5, 1)},
				"placed": {Vector2i(7, 0): "ham", Vector2i(7, 2): "mushroom"},
				"solution": {Vector2i(7, 0): "mushroom", Vector2i(7, 2): "ham"},
				"orders": [{"text": "Molho e cogumelo.", "pizza": MUSHROOM_PIZZA}, {"text": "Molho e presunto.", "pizza": HAM_PIZZA}],
				"notes": {
					"start": "Agora são dois pedidos na mesma mesa.\nCada braço está no caminho certo?",
					"right": "Uma mesa só, e os dois pedidos saíram certos!",
				},
				"hint": "Dica: quando o pedido tem presunto, a pizza vai para baixo.\nQue braço precisa estar lá?",
			},
			{
				"kind": "build",
				"rows": [". . . . . > > > ? v . .", "crate > press sauce ? gate . . . ? oven window", ". . . . . > > > ? ^ . ."],
				"gate": {"yes": "v", "no": "^", "cards": [ASK_HAM, ASK_MUSHROOM], "sign": Vector2(6, 1)},
				"hand": ["cheese", "mushroom", "ham"],
				"solution": {Vector2i(4, 1): "cheese", Vector2i(8, 0): "mushroom", Vector2i(8, 2): "ham"},
				"orders": [{"text": "Molho, queijo e cogumelo.", "pizza": CHEESE_MUSHROOM_PIZZA}, {"text": "Molho, queijo e presunto.", "pizza": CHEESE_HAM_PIZZA}],
				"notes": {
					"start": "As duas pizzas levam queijo, e cada uma tem a sua cobertura.\nOnde fica cada braço?",
					"placed": "Siga cada pedido com o dedo. Por onde ele passa?",
					"right": "O que é igual fica no caminho de todos.\nO que muda fica depois do portão!",
				},
				"hint": "Dica: o queijo fica onde as duas pizzas passam.\nO portão separa o cogumelo do presunto.",
			},
			{
				"kind": "explain",
				"question": "Como a mesma mesa faz duas pizzas diferentes?",
				"cards": [
					{"machine": "crate", "text": "O caixote manda massas diferentes", "reply": "A massa é igual nos dois pedidos.\nO que acontece depois do molho?"},
					{"machine": "gate", "picture": "ham", "text": "O portão pergunta e escolhe o caminho", "right": true},
					{"machine": "oven", "text": "O forno troca a cobertura", "reply": "O forno só assa!\nOnde os caminhos se separam?"},
				],
				"right": "Boa! Um portão vale por duas mesas.",
			},
		],
		"talk_before": [
			["host", "curiosa", "Uns clientes querem cogumelo, outros querem presunto. E eu só tenho uma mesa!"],
			["mentor", "investigadora", "Trouxe um portão. Ele lê o pedido, faz uma pergunta e escolhe o caminho da pizza."],
		],
		"talk_after": [
			["mentor", "comemorando", "Se tem presunto, vai por um lado. Se não tem, vai pelo outro. Quem programa chama isso de condição."],
		],
	},
	{
		"id": "capitulo_5_dourar",
		"title": "Até ficar dourada",
		"stages": [
			{
				"kind": "watch",
				"rows": [". v < < < < <? < < . . .", "crate > press sauce > cheese > oven gate > > window", ""],
				"gate": {"yes": "^", "no": ">", "cards": [ASK_PALE], "sign": Vector2(9.8, 2)},
				"placed": {Vector2i(6, 0): "chute"},
				"orders": [{"text": "Massa grossa, molho e queijo.", "pizza": THICK_PIZZA}],
				"guess_after": 4,
				"guess": {
					"question": "Saiu clara do forno! Como ela vai chegar no fim?",
					"cards": [
						{"pizza": {"crust": "thick", "shape": "disc", "sauce": true, "cheese": 1, "heat": 1}, "text": "clara"},
						{"pizza": THICK_PIZZA, "text": "dourada", "right": true},
						{"pizza": {"crust": "thick", "shape": "disc", "sauce": true, "cheese": 1, "heat": 5}, "text": "queimada"},
					],
				},
				"notes": {
					"start": "Este portão olha a pizza e pergunta: está clara?\nSe está, ela volta para o forno.",
					"right": "Isso! Ela voltou ao forno até ficar dourada.\nVocê contou as voltas?",
					"wrong": "O portão mandou voltar enquanto estava clara.\nQuando dourou, deixou passar.",
				},
			},
			{
				"kind": "fix",
				"rows": [RETURN_BELT, "crate > press sauce > cheese > oven gate > > window", ""],
				"gate": {"yes": "^", "no": ">", "cards": [ASK_PALE], "sign": Vector2(9.8, 2)},
				"placed": {Vector2i(4, 0): "chute"},
				"solution": {Vector2i(6, 0): "chute"},
				"orders": [{"text": "Massa grossa, molho e queijo.", "pizza": THICK_PIZZA}, {"text": "Massa fina, molho e queijo.", "pizza": THIN_PIZZA}],
				"misses": RETURN_MISSES,
				"notes": {
					"start": "A descida faz a pizza voltar para a esteira de baixo.\nEla está no lugar certo?",
					"placed": "Puxe a alavanca e veja onde a pizza cai.",
					"right": "A grossa deu mais voltas, e a fina passou direto.\nAs duas saíram douradas!",
				},
				"hint": "Dica: a pizza só precisa voltar para o forno.\nA descida tem de cair logo antes dele.",
			},
			{
				"kind": "build",
				"rows": [RETURN_BELT, "crate > press sauce > ? > oven gate > > window", ""],
				"gate": {"yes": "^", "no": ">", "cards": [ASK_GOLDEN, ASK_PALE], "sign": Vector2(9.8, 2)},
				"hand": ["cheese", "chute"],
				"solution": {Vector2i(5, 1): "cheese", Vector2i(6, 0): "chute"},
				"solution_card": 1,
				"orders": [{"text": "Massa fina, molho e queijo.", "pizza": THIN_PIZZA}, {"text": "Massa grossa, molho e queijo.", "pizza": THICK_PIZZA}],
				"misses": RETURN_MISSES,
				"notes": {
					"start": "Agora é com você: o queijo, a descida e a pergunta do portão.",
					"placed": "Olhe a pergunta do portão. Sim faz a pizza voltar.",
					"right": "A sua mesa serve para qualquer massa!",
				},
				"hint": "Dica: a pizza volta quando a resposta é sim.\nQual pizza precisa voltar, a clara ou a dourada?",
			},
			{
				"kind": "explain",
				"question": "Por que não pusemos um botão com número no forno?",
				"cards": [
					{"machine": "oven", "text": "O forno não aceita botão", "reply": "Até daria para pôr!\nMas que número serve para as duas massas?"},
					{"machine": "chute", "text": "A descida já assa a pizza", "reply": "A descida só leva a pizza de volta.\nQuantas voltas deu cada massa?"},
					{"machine": "gate", "picture": "pale", "text": "Cada massa precisa de um número diferente", "right": true},
				],
				"right": "Boa! É só voltar até ficar dourada.",
			},
		],
		"talk_before": [
			["host", "curiosa", "A massa fina assa depressa, e a grossa demora. Ou uma queima, ou a outra sai clara!"],
			["mentor", "curiosa", "Então a pizza volta ao forno até ficar dourada. O portão olha a cor e decide."],
		],
		"talk_after": [
			["mentor", "comemorando", "Isso também é repetição. Só que quem manda parar é uma pergunta, e não um número."],
		],
	},
	{
		"id": "capitulo_6_caixa",
		"title": "A caixa de receitas",
		"stages": [
			{
				"kind": "watch",
				"rows": ["crate > box > > > > > mushroom oven > window", "", "crate > box > > > > > ham oven > window"],
				"box": {"size": 3},
				"placed": {Vector2i(0, 3): "press", Vector2i(1, 3): "sauce", Vector2i(2, 3): "cheese"},
				"orders": [{"text": "Molho, queijo e cogumelo.", "pizza": CHEESE_MUSHROOM_PIZZA, "lane": 0}],
				"guess_after": 0,
				"guess": {
					"question": "Olhe dentro da caixa. Que pizza sai em cima?",
					"cards": [
						{"pizza": MUSHROOM_PIZZA, "text": "com molho e cogumelo"},
						{"pizza": CHEESE_HAM_PIZZA, "text": "com queijo e presunto"},
						{"pizza": CHEESE_MUSHROOM_PIZZA, "text": "com queijo e cogumelo", "right": true},
					],
				},
				"notes": {
					"start": "Esta caixa guarda três máquinas.\nO que está dentro dela funciona nas duas linhas.",
					"right": "Isso! A caixa fez o disco, o molho e o queijo.\nO braço de fora pôs o cogumelo.",
					"wrong": "Dentro da caixa tem prensa, molho e queijo.\nFora dela, em cima, tem o cogumelo.",
				},
			},
			{
				"kind": "fix",
				"rows": ["crate > box > > > > > mushroom oven > window", "", "crate > box > > > > > ham oven > window"],
				"box": {"size": 3},
				"placed": {Vector2i(0, 3): "sauce", Vector2i(1, 3): "press", Vector2i(2, 3): "cheese"},
				"solution": {Vector2i(0, 3): "press", Vector2i(1, 3): "sauce", Vector2i(2, 3): "cheese"},
				"orders": [{"text": "Molho, queijo e cogumelo.", "pizza": CHEESE_MUSHROOM_PIZZA, "lane": 0}, {"text": "Molho, queijo e presunto.", "pizza": CHEESE_HAM_PIZZA, "lane": 2}],
				"notes": {
					"start": "Tem um erro dentro da caixa.\nPuxe a alavanca para ver, e arrume a ordem.",
					"right": "Você arrumou uma caixa só,\ne as duas linhas ficaram certas!",
				},
				"hint": "Dica: a caixa trabalha da esquerda para a direita.\nQuem amassa a bola vem primeiro.",
			},
			{
				"kind": "build",
				"rows": ["crate > box > > > > > ? oven > window", "", "crate > box > > > > > ? oven > window"],
				"box": {"size": 3},
				"hand": ["ham", "sauce", "press", "mushroom", "cheese"],
				"solution": {Vector2i(0, 3): "press", Vector2i(1, 3): "sauce", Vector2i(2, 3): "cheese", Vector2i(8, 0): "mushroom", Vector2i(8, 2): "ham"},
				"orders": [{"text": "Molho, queijo e cogumelo.", "pizza": CHEESE_MUSHROOM_PIZZA, "lane": 0}, {"text": "Molho, queijo e presunto.", "pizza": CHEESE_HAM_PIZZA, "lane": 2}],
				"misses": BOX_MISSES,
				"notes": {
					"start": "A última mesa é toda sua!\nO que as duas pizzas têm de igual vai na caixa.",
					"placed": "O que é igual fica na caixa. O que muda fica fora dela.",
					"right": "Duas linhas, uma receita. A pizzaria está em dia!",
				},
				"hint": "Dica: na caixa vão a prensa, o molho e o queijo.\nO cogumelo e o presunto ficam cada um na sua linha.",
			},
			{
				"kind": "explain",
				"question": "Você montou a caixa uma vez só.\nPor que as duas linhas deram certo?",
				"cards": [
					{"machine": "box", "text": "As duas linhas usam a mesma caixa", "right": true},
					{"machine": "oven", "text": "O forno consertou a outra linha", "reply": "O forno só assa!\nDe onde vieram o disco, o molho e o queijo?"},
					{"machine": "crate", "text": "Foi sorte", "reply": "Se puxar de novo, sai igual!\nO que as duas linhas têm em comum?"},
				],
				"right": "Boa! Se a receita mudar, eu mudo num lugar só.",
			},
		],
		"talk_before": [
			["host", "curiosa", "Agora tenho duas esteiras! E eu monto as mesmas máquinas duas vezes..."],
			["mentor", "curiosa", "Trouxe uma caixa de receitas. O que você montar dentro dela funciona nas duas linhas."],
		],
		"talk_after": [
			["mentor", "comemorando", "Guardar uma receita num lugar e usar em vários: quem programa chama isso de função."],
			["host", "comemorando", "Você montou a minha pizzaria inteira! Obrigado. A mesa é sua sempre que quiser."],
		],
	},
]
