extends RefCounted
## O treino da oficina: desenhos novos sorteados, quantos ela quiser. Cada um nasce de uma construção de
## verdade (`model`), então sempre tem solução, e não repete as vistas dos últimos. Sai no mesmo formato
## dos desenhos guiados (`workshop_puzzles.gd`). Os níveis crescem devagar: duas vistas, três vistas,
## objetos maiores, blocos sem cor e, no último, o menor número de blocos.

const BlockBuild = preload("res://scripts/block_build.gd")
## Quantos treinos certos num nível levam ao próximo; ela também escolhe o nível quando quiser.
const LEVEL_GOAL := 5
## Quantos desenhos seguidos não se repetem.
const RECENT_LIMIT := 30
const PUZZLE_ID := "treino"
## `places`: quantos lugares do chão ficam ocupados; `blocks`: quantos blocos a solução tem; `spare`: quantos blocos sobram, no mínimo, para quem
## enche tudo (só no nível dos poucos blocos).
const LEVELS := [
	{"name": "dois desenhos", "views": ["front", "top"], "colored": true, "places": [3, 4], "tallest": 3, "blocks": [4, 8]},
	{"name": "três desenhos", "views": ["front", "side", "top"], "colored": true, "places": [4, 5], "tallest": 3, "blocks": [7, 10]},
	{"name": "objetos maiores", "views": ["front", "side", "top"], "colored": true, "places": [5, 7], "tallest": 3, "blocks": [9, 14]},
	{"name": "sem cores", "views": ["front", "side", "top"], "colored": false, "places": [5, 8], "tallest": 3, "blocks": [10, 16]},
	{"name": "poucos blocos", "views": ["front", "side", "top"], "colored": false, "places": [5, 9], "tallest": 3, "blocks": [8, 15], "spare": 3},
]
const START_NOTES := [
	"Monte o que os dois desenhos mostram.\nComece pelo de cima: ele diz onde os blocos ficam.",
	"Agora são três desenhos.\nO de lado mostra o que fica na frente e o que fica no fundo.",
	"Este é maior e pode ter partes escondidas.\nGire a mesa se precisar.",
	"Sem as cores, use a faixa azul:\nela fica na frente da mesa e nos desenhos.",
	"Monte igual aos desenhos com até %d blocos.\nNem toda pilha precisa ser alta.",
]
const RIGHT_NOTES := ["Isso mesmo! Os desenhos bateram.", "Certinho! Você juntou os desenhos num objeto só.", "Igual! Quer mais um?", "Muito bem! Está tudo no lugar."]

var _random := RandomNumberGenerator.new()
## As vistas dos últimos desenhos.
var _recent: Array = []


func _init(random_seed := 0) -> void:
	if random_seed == 0:
		_random.randomize()
	else:
		_random.seed = random_seed


func new_puzzle(level: int) -> Dictionary:
	var rules: Dictionary = LEVELS[level - 1]
	var model := draw_model(rules)
	while not is_good_model(model, rules) or views_signature(model, rules) in _recent:
		model = draw_model(rules)
	_recent.append(views_signature(model, rules))
	if _recent.size() > RECENT_LIMIT:
		_recent.pop_front()
	return describe_puzzle(model, level)


func describe_puzzle(model: BlockBuild, level: int) -> Dictionary:
	var rules: Dictionary = LEVELS[level - 1]
	var puzzle := {"id": PUZZLE_ID, "title": rules["name"], "views": rules["views"], "colored": rules["colored"], "model": model.heights,
		"start": START_NOTES[level - 1], "right": RIGHT_NOTES[_random.randi_range(0, RIGHT_NOTES.size() - 1)]}
	if rules.has("spare"):
		var smallest := smallest_build(model)
		puzzle["model"] = smallest.heights
		puzzle["block_limit"] = smallest.block_count()
		puzzle["start"] = START_NOTES[level - 1] % smallest.block_count()
	return puzzle


## Pilhas de alturas sorteadas em lugares vizinhos, para parecer um objeto só.
func draw_model(rules: Dictionary) -> BlockBuild:
	var model := BlockBuild.new()
	var place_count := _random.randi_range(rules["places"][0], rules["places"][1])
	var places: Array = [Vector2i(_random.randi_range(0, 2), _random.randi_range(0, 2))]
	while places.size() < place_count:
		var beside: Vector2i = places[_random.randi_range(0, places.size() - 1)] + [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN][_random.randi_range(0, 3)]
		if Rect2i(0, 0, BlockBuild.VIEW_SIZE, BlockBuild.VIEW_SIZE).has_point(beside) and not beside in places:
			places.append(beside)
	for place in places:
		model.heights[place.y][place.x] = _random.randi_range(1, rules["tallest"])
	return model


## Com degraus (nem tudo da mesma altura), no tamanho do nível e, no último nível, com blocos que dá
## para poupar.
static func is_good_model(model: BlockBuild, rules: Dictionary) -> bool:
	var piles: Array = model.heights[0] + model.heights[1] + model.heights[2]
	var used_piles: Array = piles.filter(func(pile): return pile > 0)
	if used_piles.min() == used_piles.max():
		return false
	var solution := smallest_build(model) if rules.has("spare") else model
	var has_right_size: bool = solution.block_count() >= rules["blocks"][0] and solution.block_count() <= rules["blocks"][1]
	return has_right_size and (not rules.has("spare") or fullest_build(model).block_count() - solution.block_count() >= rules["spare"])


static func views_signature(model: BlockBuild, rules: Dictionary) -> String:
	return JSON.stringify(rules["views"].map(func(view): return model.view_squares(view)))


## A maior construção com as mesmas vistas: cada pilha tão alta quanto a frente e o lado deixam.
static func fullest_build(model: BlockBuild) -> BlockBuild:
	var fullest := BlockBuild.new()
	var front := model.skyline("front")
	var side := model.skyline("side")
	for row in BlockBuild.VIEW_SIZE:
		for column in BlockBuild.VIEW_SIZE:
			if model.heights[row][column] > 0:
				fullest.heights[row][column] = mini(front[column], side[BlockBuild.VIEW_SIZE - 1 - row])
	return fullest


## A menor construção com as mesmas vistas. Basta experimentar, em cada lugar, um bloco ou a pilha cheia:
## uma altura no meio não aparece em vista nenhuma.
static func smallest_build(model: BlockBuild) -> BlockBuild:
	var fullest := fullest_build(model)
	var tall_places: Array = []
	for place_index in BlockBuild.VIEW_SIZE * BlockBuild.VIEW_SIZE:
		if fullest.height_at(place_at(place_index)) > 1:
			tall_places.append(place_at(place_index))
	var smallest := fullest
	for choice in 1 << tall_places.size():
		var candidate := BlockBuild.new(fullest.heights)
		for tall_index in tall_places.size():
			if not choice & (1 << tall_index):
				candidate.heights[tall_places[tall_index].y][tall_places[tall_index].x] = 1
		if candidate.block_count() < smallest.block_count() and candidate.matches_views(fullest, BlockBuild.VIEWS):
			smallest = candidate
	return smallest


static func place_at(place_index: int) -> Vector2i:
	return Vector2i(place_index % BlockBuild.VIEW_SIZE, floori(place_index / float(BlockBuild.VIEW_SIZE)))
