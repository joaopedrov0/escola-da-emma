extends RefCounted
## Os desenhos da oficina de montar e o que a personagem da oficina diz. Cada um traz uma ideia nova:
## olhar de frente, de cima, de lado, girar a mesa, montar sem as cores e gastar menos blocos. Depois deles
## vem o treino (`workshop_training.gd`). Um desenho novo é mais uma entrada em `PUZZLES`: `model` é uma construção que serve (alturas, do fundo para a
## frente) e só as vistas dela aparecem; qualquer construção com as mesmas vistas vale.

## Quem cuida da oficina. Vazio é a mentora da escola (`mentorCharacterId`); para trocar, ponha o id de
## outro personagem.
const HOST_ID := ""

const PUZZLES := [
	{
		"id": "escada", "title": "Uma escada", "views": ["front"], "colored": true,
		"model": [[0, 0, 0], [1, 2, 3], [0, 0, 0]],
		"start": "Este desenho mostra uma escada vista de frente.\nMonte uma escada na mesa que, de frente, fique igual.",
		"right": "Igualzinha! De frente, cada quadrado do desenho é um bloco que dá para ver.",
	},
	{
		"id": "podio", "title": "Um pódio", "views": ["front", "top"], "colored": true,
		"model": [[0, 0, 0], [2, 3, 1], [0, 0, 0]],
		"start": "Agora são dois desenhos do mesmo pódio.\nO de cima mostra em que lugares do chão ele fica.",
		"right": "Isso! De frente você vê a altura. De cima, só vê o lugar.",
	},
	{
		"id": "sofa", "title": "Um sofá", "views": ["front", "side", "top"], "colored": true,
		"model": [[2, 2, 2], [1, 1, 1], [0, 0, 0]],
		"start": "De frente, este sofá parece uma parede!\nO desenho de lado mostra onde fica o encosto.",
		"right": "Um sofá de verdade! Sem o desenho de lado, ninguém saberia do assento.",
	},
	{
		"id": "fabrica", "title": "Uma fábrica", "views": ["front", "side", "top"], "colored": true,
		"model": [[1, 0, 0], [3, 2, 2], [0, 0, 1]],
		"start": "Esta fábrica tem uma parte escondida atrás da chaminé.\nGire a mesa para enxergar o outro lado.",
		"right": "Você achou até a parte escondida! Mudar de lado ajuda a ver tudo.",
	},
	{
		"id": "caracol", "title": "Uma escada em caracol", "views": ["front", "side", "top"], "colored": false,
		"model": [[3, 2, 2], [3, 0, 1], [0, 0, 1]],
		"start": "Agora os blocos são de madeira, todos da mesma cor.\nA faixa azul da mesa mostra onde é a frente.",
		"right": "Você montou sem a ajuda das cores! A faixa azul bastou.",
	},
	{
		"id": "cubo", "title": "O cubo econômico", "views": ["front", "side", "top"], "colored": false, "block_limit": 12,
		"model": [[2, 1, 1], [1, 2, 1], [1, 1, 2]],
		"start": "Os três desenhos parecem um cubo cheio, de 18 blocos.\nDá para montar igual aos desenhos com só 12?",
		"right": "Só 12 blocos, e os desenhos são os mesmos! Eles podem esconder espaços vazios.",
	},
]


static func block_limit(puzzle: Dictionary) -> int:
	return puzzle.get("block_limit", 0)


static func host_id(state: Dictionary) -> String:
	return HOST_ID if HOST_ID != "" else str(state.get("mentorCharacterId", "professora_emma"))
