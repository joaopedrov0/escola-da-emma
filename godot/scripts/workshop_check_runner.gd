extends RefCounted
## A oficina de montar no teste da casa (`-- --house-check`): todo desenho, guiado ou sorteado, tem
## solução, toda construção errada ganha uma explicação, a mesa vista de cada lado é igual ao desenho, e
## uma partida pelas teclas, da bancada ao treino, com o progresso guardado. Devolve as etapas para
## `house_check_runner.gd`.

const BlockBuild = preload("res://scripts/block_build.gd")
const BlockProjection = preload("res://scripts/block_projection.gd")
const WorkshopPuzzles = preload("res://scripts/workshop_puzzles.gd")
const WorkshopExplainer = preload("res://scripts/workshop_explainer.gd")
const WorkshopTraining = preload("res://scripts/workshop_training.gd")
## Construções sorteadas por desenho, sempre as mesmas, além das que ficam a um bloco da solução.
const RANDOM_BUILDS := 1500
const RANDOM_SEED := 20261225
## Treinos sorteados em cada nível, e construções erradas experimentadas em cada um.
const TRAINING_DRAWS := 60
const TRAINING_BUILDS := 40
## A conferência é toda na tela: nenhum bilhete fala de foto nem de blocos fora do jogo.
const OUTDATED_WORDS := ["foto", "câmera", "de verdade", "blocos reais", "dados", "cubos iguais"]

var _steps: Array = []


## Cada etapa é `[passou, nome, detalhe]`.
func run_workshop_check(house: Node) -> Array:
	for puzzle in WorkshopPuzzles.PUZZLES:
		_check_puzzle(puzzle)
	_check_block_limit_puzzle()
	for level in range(1, WorkshopTraining.LEVELS.size() + 1):
		_check_training_level(level)
	_check_camera_matches_drawings()
	_check_every_cell_is_clickable()
	_check_locked_door(house)
	_check_played_round(house)
	_check_blocks_and_leaving(house)
	_check_training_round(house)
	_check_every_note_fits(house)
	return _steps


## A solução guardada serve e qualquer outra construção ou serve também ou recebe uma explicação que
## fala de uma vista diferente de verdade.
func _check_puzzle(puzzle: Dictionary) -> void:
	var model := BlockBuild.new(puzzle["model"])
	var solved := WorkshopExplainer.explain_build(model, puzzle) == ""
	var badly_explained := 0
	var other_solutions := 0
	for build in _builds_to_try(model, RANDOM_BUILDS):
		var explanation := WorkshopExplainer.explain_build(build, puzzle)
		if explanation == "":
			other_solutions += 1
		if not _is_explanation_true(build, model, puzzle, explanation):
			badly_explained += 1
	_steps.append([solved and badly_explained == 0, "desenho %s tem solução e todo erro é explicado" % puzzle["id"],
		"resolvido %s, %d explicações erradas, %d outras construções também servem" % [solved, badly_explained, other_solutions]])


func _is_explanation_true(build: BlockBuild, model: BlockBuild, puzzle: Dictionary, explanation: String) -> bool:
	var limit := WorkshopPuzzles.block_limit(puzzle)
	if explanation == "":
		return build.matches_views(model, puzzle["views"]) and (limit == 0 or build.block_count() <= limit)
	if build.block_count() == 0:
		return explanation == WorkshopExplainer.EMPTY_TABLE
	if build.matches_views(model, puzzle["views"]):
		return limit > 0 and build.block_count() > limit and explanation.contains(str(limit))
	var last_line: String = explanation.split("\n")[-1]
	return puzzle["views"].any(func(view): return last_line.begins_with(WorkshopExplainer.VIEW_NAMES[view]) and not build.has_same_view(model, view))


func _builds_to_try(model: BlockBuild, random_builds: int) -> Array:
	var builds: Array = [BlockBuild.new()]
	for row in BlockBuild.VIEW_SIZE:
		for column in BlockBuild.VIEW_SIZE:
			for change in [model.put_block, model.take_block]:
				var heights_before: Array = model.heights.duplicate(true)
				if change.call(Vector2i(column, row)):
					builds.append(BlockBuild.new(model.heights))
				model.heights = heights_before
	var random := RandomNumberGenerator.new()
	random.seed = RANDOM_SEED
	for _index in random_builds:
		var heights: Array = []
		for _row in BlockBuild.VIEW_SIZE:
			heights.append([random.randi_range(0, 3), random.randi_range(0, 3), random.randi_range(0, 3)])
		builds.append(BlockBuild.new(heights))
	return builds


## Todo treino sorteado tem solução, não repete os últimos e explica os erros; no último nível, o limite é
## mesmo o menor número de blocos.
func _check_training_level(level: int) -> void:
	var training := WorkshopTraining.new(RANDOM_SEED + level)
	var recent: Array = []
	var problems := 0
	for _draw in TRAINING_DRAWS:
		var puzzle := training.new_puzzle(level)
		var model := BlockBuild.new(puzzle["model"])
		var signature := WorkshopTraining.views_signature(model, puzzle)
		if WorkshopExplainer.explain_build(model, puzzle) != "" or signature in recent.slice(-WorkshopTraining.RECENT_LIMIT):
			problems += 1
		recent.append(signature)
		for build in _builds_to_try(model, TRAINING_BUILDS):
			var explanation := WorkshopExplainer.explain_build(build, puzzle)
			var beats_limit: bool = explanation == "" and build.block_count() < WorkshopPuzzles.block_limit(puzzle)
			if beats_limit or not _is_explanation_true(build, model, puzzle, explanation):
				problems += 1
	var different := {}
	for signature in recent:
		different[signature] = true
	_steps.append([problems == 0, "treino nível %d: %s" % [level, WorkshopTraining.LEVELS[level - 1]["name"]],
		"%d sorteados, %d diferentes, %d problemas" % [TRAINING_DRAWS, different.size(), problems]])


## O cubo cheio dá os mesmos desenhos, mas passa do limite.
func _check_block_limit_puzzle() -> void:
	var puzzle: Dictionary = WorkshopPuzzles.PUZZLES[-1]
	var full_cube := BlockBuild.new([[2, 2, 2], [2, 2, 2], [2, 2, 2]])
	var explanation := WorkshopExplainer.explain_build(full_cube, puzzle)
	var same_views := full_cube.matches_views(BlockBuild.new(puzzle["model"]), puzzle["views"])
	_steps.append([same_views and explanation.contains("18 blocos"), "cubo cheio dá os mesmos desenhos e passa do limite", explanation.replace("\n", " ")])


## Com a câmera de frente, de lado e de cima, os blocos cobrem exatamente os quadrados do desenho.
func _check_camera_matches_drawings() -> void:
	var projection := BlockProjection.new()
	var different := 0
	for puzzle in WorkshopPuzzles.PUZZLES:
		var build := BlockBuild.new(puzzle["model"])
		for view in BlockBuild.VIEWS:
			var angles: Vector2 = BlockProjection.VIEW_ANGLES[view]
			projection.yaw = angles.x
			projection.pitch = angles.y
			if _squares_on_camera(projection, build, view) != build.view_squares(view):
				different += 1
	_steps.append([different == 0, "a mesa vista de frente, de lado e de cima é o desenho", "%d vistas diferentes" % different])


func _squares_on_camera(projection: BlockProjection, build: BlockBuild, view: String) -> Array:
	var squares: Array = [[false, false, false], [false, false, false], [false, false, false]]
	for block in projection.sorted_blocks(build):
		var middle := projection.project_point(block + Vector3.ONE / 2.0) / BlockProjection.BLOCK_SIZE
		var line := roundi(middle.y + 1.0) if view == "top" else roundi(middle.y + 2.5)
		squares[line][roundi(middle.x + 1.0)] = true
	return squares


## Um pedaço do topo de cada pilha aparece numa das quatro voltas da mesa, e apontar para ele acha a pilha.
func _check_every_cell_is_clickable() -> void:
	var projection := BlockProjection.new()
	var hidden: Array = []
	for puzzle in WorkshopPuzzles.PUZZLES:
		var build := BlockBuild.new(puzzle["model"])
		for cell_index in BlockBuild.VIEW_SIZE * BlockBuild.VIEW_SIZE:
			var cell := Vector2i(cell_index % BlockBuild.VIEW_SIZE, floori(cell_index / float(BlockBuild.VIEW_SIZE)))
			if not range(4).any(func(turn): return _is_pile_top_clickable(projection, build, cell, turn)):
				hidden.append("%s %s" % [puzzle["id"], cell])
	_steps.append([hidden.is_empty(), "toda pilha dá para clicar girando a mesa", "escondidas: %s" % [hidden]])


func _is_pile_top_clickable(projection: BlockProjection, build: BlockBuild, cell: Vector2i, turn: int) -> bool:
	projection.yaw = BlockProjection.RESTING_YAW + 90.0 * turn
	for across in [0.2, 0.5, 0.8]:
		for deep in [0.2, 0.5, 0.8]:
			var on_top := projection.project_point(Vector3(cell.x + across, build.height_at(cell), cell.y + deep))
			if projection.cell_at(on_top, build) == cell:
				return true
	return false


## A porta começa trancada, com a sala escondida; E faz ela pensar e a porta não abre. Depois do primeiro
## desenho guardado, abre.
func _check_locked_door(house: Node) -> void:
	var visit = house.workshop_visit()
	house._emma.position = Vector2(14.4, 14.0) * house.TILE
	var nearest = house.find_nearest_reachable_object()
	var is_closed: bool = nearest == visit.door() and visit.door().is_locked and visit._cover.visible
	house.open_house_object_closeup(visit.door())
	var thought: String = visit.door().thought_text
	var stayed_out: bool = not visit.is_workshop_open() and house._emma.can_walk and not visit.door().is_usable()
	SchoolCore.core.complete_workshop_drawing("porta_teste")
	SchoolCore.reload_school_state()
	var has_opened: bool = not visit.door().is_locked and not visit._cover.visible and house.find_nearest_reachable_object() != visit.door()
	_steps.append([is_closed and thought == visit.WorkshopDoor.LOCKED_THOUGHTS[0] and stayed_out and has_opened, "porta da oficina trancada e depois aberta",
		"trancada %s | %s | não entrou %s | abriu %s" % [is_closed, thought.replace("\n", " "), stayed_out, has_opened]])


## Da casa para a bancada; a escada errada, explicada, arrumada com as teclas, certa e guardada no banco.
func _check_played_round(house: Node) -> void:
	house._emma.position = house.workshop_visit().TRIAL_ARRIVAL_TILE * house.TILE
	var nearest = house.find_nearest_reachable_object()
	var opened: bool = nearest != null and nearest.art_kind == "workbench" and house.open_closeup_for_kind("workbench") and house.workshop_visit().is_workshop_open()
	var panel = house.workshop_visit().workshop_panel()
	for key in [KEY_E, KEY_E, KEY_RIGHT, KEY_E, KEY_E]:
		_press_key(panel, key)
	_check_build(panel)
	var wrong: String = panel.workshop_texts()[1]
	for key in [KEY_E, KEY_LEFT, KEY_LEFT, KEY_E, KEY_E, KEY_Q]:
		_press_key(panel, key)
	var kept_note: bool = panel.workshop_texts()[1] == wrong
	_check_build(panel)
	var is_saved: bool = panel.session.stage == "right" and SchoolCore.school_state["workshop"]["completedDrawings"].has("escada")
	_steps.append([opened and wrong.contains("coluna da esquerda tem altura 1 no desenho e 0") and kept_note and is_saved,
		"bancada abre, escada errada é explicada, arrumada e guardada", "abriu %s | %s | guardada %s" % [opened, wrong, is_saved]])


## O próximo desenho, clicar com o mouse, esvaziar e trazer de volta, sair e voltar sem perder.
func _check_blocks_and_leaving(house: Node) -> void:
	var visit = house.workshop_visit()
	var panel = visit.workshop_panel()
	_press_key(panel, KEY_SPACE)
	var next_opened: bool = panel.session.puzzle()["id"] == "podio"
	panel.use_clicked_cell(Vector2i(0, 1), false)
	panel.use_clicked_cell(Vector2i(2, 1), false)
	panel.use_clicked_cell(Vector2i(2, 1), true)
	var clicked: bool = panel.session.build().heights == [[0, 0, 0], [1, 0, 0], [0, 0, 0]]
	_press_key(panel, KEY_R)
	var emptied: bool = panel.session.build().block_count() == 0
	_press_key(panel, KEY_R)
	var restored: bool = panel.session.build().block_count() == 1
	_press_key(panel, KEY_ESCAPE)
	var closed: bool = not visit.is_workshop_open() and house._emma.can_walk
	visit.open_workshop()
	var kept: bool = panel.session.build().block_count() == 1 and panel.session.puzzle()["id"] == "podio"
	_steps.append([next_opened and clicked and emptied and restored and closed and kept,
		"próximo desenho, mouse, esvaziar e sair sem perder", "próximo %s, mouse %s, esvaziou %s, voltou %s, saiu %s, guardou %s" % [next_opened, clicked, emptied, restored, closed, kept]])


## Treinos seguidos: cada certo entra na conta uma vez, a meta sobe o nível, N troca o desenho e 1 a 5
## escolhem o nível; os guiados continuam onde estavam.
func _check_training_round(house: Node) -> void:
	var panel = house.workshop_visit().workshop_panel()
	_press_key(panel, KEY_T)
	for _round in WorkshopTraining.LEVEL_GOAL:
		panel.session.build().heights = panel.session.model().heights
		var filled_places := range(9).map(WorkshopTraining.place_at).filter(func(place): return panel.session.build().height_at(place) > 0)
		panel.select_cell(filled_places[0])
		_press_key(panel, KEY_SPACE)
		_press_key(panel, KEY_Q)
		_press_key(panel, KEY_E)
		_press_key(panel, KEY_SPACE)
		var is_last_round: bool = _round == WorkshopTraining.LEVEL_GOAL - 1
		if not is_last_round:
			_press_key(panel, KEY_SPACE)
	var saved: int = int(SchoolCore.school_state["workshop"]["trainingSolvedByLevel"]["1"])
	_press_key(panel, KEY_SPACE)
	var climbed: bool = panel.session.training_level == 2 and panel.session.puzzle()["views"].size() == 3
	var first_drawing: Array = panel.session.puzzle()["model"]
	_press_key(panel, KEY_N)
	var changed: bool = panel.session.puzzle()["model"] != first_drawing
	_press_key(panel, KEY_5)
	var chose_level: bool = panel.session.puzzle().has("block_limit")
	_press_key(panel, KEY_R)
	var hints_end: float = panel._trays.hints_end()
	_press_key(panel, KEY_T)
	var back: bool = panel.session.puzzle()["id"] == "podio" and panel.session.build().block_count() == 1
	_steps.append([saved == WorkshopTraining.LEVEL_GOAL and climbed and changed and chose_level and back and hints_end <= 712.0, "treino conta, sobe de nível e volta aos guiados",
		"guardados %d, subiu %s, trocou %s, escolheu o nível %s, voltou %s, teclas até %d" % [saved, climbed, changed, chose_level, back, hints_end]])


## Todo bilhete possível cabe no papel.
func _check_every_note_fits(house: Node) -> void:
	var panel = house.workshop_visit().workshop_panel()
	var notes := {}
	for puzzle in WorkshopPuzzles.PUZZLES:
		notes[puzzle["start"]] = true
		notes[puzzle["right"]] = true
		for build in _builds_to_try(BlockBuild.new(puzzle["model"]), 300):
			notes[WorkshopExplainer.explain_build(build, puzzle)] = true
	var training := WorkshopTraining.new(RANDOM_SEED)
	for level in range(1, WorkshopTraining.LEVELS.size() + 1):
		var training_puzzle := training.new_puzzle(level)
		notes[training_puzzle["start"]] = true
		for right_note in WorkshopTraining.RIGHT_NOTES:
			notes[right_note + panel.session.level_up_note(level)] = true
	var too_long := notes.keys().filter(func(note):
		panel._note.show_note(note, "professora_emma", "curiosa")
		return not panel._note.does_note_fit())
	panel.close_workshop()
	var outdated := notes.keys().filter(func(note): return OUTDATED_WORDS.any(func(word): return note.to_lower().contains(word)))
	_steps.append([notes.size() > 40 and too_long.is_empty() and outdated.is_empty(), "todo bilhete da oficina cabe no papel e não pede material",
		"%d bilhetes, longos: %s, com foto ou blocos reais: %s" % [notes.size(), too_long, outdated]])


func _check_build(panel) -> void:
	_press_key(panel, KEY_SPACE)
	_press_key(panel, KEY_SPACE)


func _press_key(panel, physical_key: int) -> void:
	var key_event := InputEventKey.new()
	key_event.physical_keycode = physical_key
	key_event.keycode = physical_key
	key_event.pressed = true
	panel._unhandled_input(key_event)
