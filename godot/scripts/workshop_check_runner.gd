extends RefCounted
## A oficina de montar no teste da casa (`-- --house-check`): todo desenho tem solução, toda construção
## errada ganha uma explicação, a mesa vista de cada lado é igual ao desenho, e uma partida inteira com
## as teclas e o mouse de verdade. Devolve as etapas para `house_check_runner.gd`.

const BlockBuild = preload("res://scripts/block_build.gd")
const BlockProjection = preload("res://scripts/block_projection.gd")
const WorkshopPuzzles = preload("res://scripts/workshop_puzzles.gd")
const WorkshopExplainer = preload("res://scripts/workshop_explainer.gd")
## Construções sorteadas por desenho, sempre as mesmas, além das que ficam a um bloco da solução.
const RANDOM_BUILDS := 1500
const RANDOM_SEED := 20261225

var _steps: Array = []


## Cada etapa é `[passou, nome, detalhe]`.
func run_workshop_check(house: Node) -> Array:
	for puzzle in WorkshopPuzzles.PUZZLES:
		_check_puzzle(puzzle)
	_check_block_limit_puzzle()
	_check_camera_matches_drawings()
	_check_every_cell_is_clickable()
	_check_played_round(house)
	_check_round_ending(house)
	_check_every_note_fits(house)
	return _steps


## A solução guardada serve e qualquer outra construção ou serve também ou recebe uma explicação que
## fala de uma vista diferente de verdade.
func _check_puzzle(puzzle: Dictionary) -> void:
	var model := BlockBuild.new(puzzle["model"])
	var solved := WorkshopExplainer.explain_build(model, puzzle) == ""
	var badly_explained := 0
	var other_solutions := 0
	for build in _builds_to_try(model):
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


func _builds_to_try(model: BlockBuild) -> Array:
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
	for _index in RANDOM_BUILDS:
		var heights: Array = []
		for _row in BlockBuild.VIEW_SIZE:
			heights.append([random.randi_range(0, 3), random.randi_range(0, 3), random.randi_range(0, 3)])
		builds.append(BlockBuild.new(heights))
	return builds


## O cubo cheio dá as mesmas fotos, mas passa do limite.
func _check_block_limit_puzzle() -> void:
	var puzzle: Dictionary = WorkshopPuzzles.PUZZLES[-1]
	var full_cube := BlockBuild.new([[2, 2, 2], [2, 2, 2], [2, 2, 2]])
	var explanation := WorkshopExplainer.explain_build(full_cube, puzzle)
	var same_photos := full_cube.matches_views(BlockBuild.new(puzzle["model"]), puzzle["views"])
	_steps.append([same_photos and explanation.contains("18 blocos"), "cubo cheio tem as mesmas fotos e passa do limite", explanation.replace("\n", " ")])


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
	_steps.append([different == 0, "câmera de frente, de lado e de cima mostra o desenho", "%d vistas diferentes" % different])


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


## A escada: errada, explicada, arrumada com as teclas, certa.
func _check_played_round(house: Node) -> void:
	var visit = house.workshop_visit()
	visit.open_workshop()
	var panel = visit.workshop_panel()
	for key in [KEY_1, KEY_E, KEY_E, KEY_RIGHT, KEY_E, KEY_E]:
		_press_key(panel, key)
	_take_photos(panel)
	var wrong: String = panel.workshop_texts()[1]
	for key in [KEY_E, KEY_LEFT, KEY_LEFT, KEY_E, KEY_E, KEY_Q]:
		_press_key(panel, key)
	var kept_note: bool = panel.workshop_texts()[1] == wrong
	_take_photos(panel)
	var is_right: bool = panel.session.stage == "right" and "escada" in panel.session.done_ids
	_steps.append([wrong.contains("coluna da esquerda tem altura 1 no desenho e 0") and kept_note and is_right, "escada errada é explicada e arrumada pelas teclas",
		"%s | certa %s" % [wrong, is_right]])


## Blocos de verdade, o próximo desenho, esvaziar e trazer de volta, clicar com o mouse, sair e voltar.
func _check_round_ending(house: Node) -> void:
	var visit = house.workshop_visit()
	var panel = visit.workshop_panel()
	_press_key(panel, KEY_SPACE)
	var real_blocks: String = panel.workshop_texts()[1]
	_press_key(panel, KEY_P)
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
	_steps.append([real_blocks.contains("Separe 6 cubos") and next_opened and clicked and emptied and restored and closed and kept,
		"blocos de verdade, próximo desenho, mouse, esvaziar e sair sem perder", "%s | próximo %s, mouse %s, esvaziou %s, voltou %s, saiu %s, guardou %s" % [
			real_blocks.replace("\n", " "), next_opened, clicked, emptied, restored, closed, kept]])


## Todo bilhete possível cabe no papel.
func _check_every_note_fits(house: Node) -> void:
	var panel = house.workshop_visit().workshop_panel()
	var notes := {}
	for puzzle in WorkshopPuzzles.PUZZLES:
		notes[puzzle["start"]] = true
		notes[puzzle["right"]] = true
		notes[WorkshopExplainer.real_blocks_note(BlockBuild.new([[3, 3, 3], [3, 3, 3], [3, 3, 3]]), puzzle)] = true
		for build in _builds_to_try(BlockBuild.new(puzzle["model"])).slice(0, 300):
			notes[WorkshopExplainer.explain_build(build, puzzle)] = true
	panel.session.stage = "finished"
	notes[panel.session.note()] = true
	var too_long := notes.keys().filter(func(note):
		panel._note.show_note(note, "professora_emma", "curiosa")
		return not panel._note.does_note_fit())
	panel.session.open_puzzle(0)
	panel.close_workshop()
	_steps.append([notes.size() > 40 and too_long.is_empty(), "todo bilhete da oficina cabe no papel", "%d bilhetes, longos: %s" % [notes.size(), too_long]])


func _take_photos(panel) -> void:
	_press_key(panel, KEY_SPACE)
	_press_key(panel, KEY_SPACE)


func _press_key(panel, physical_key: int) -> void:
	var key_event := InputEventKey.new()
	key_event.physical_keycode = physical_key
	key_event.keycode = physical_key
	key_event.pressed = true
	panel._unhandled_input(key_event)
