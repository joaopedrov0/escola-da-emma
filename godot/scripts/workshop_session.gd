extends RefCounted
## O que acontece na oficina, sem tela: os desenhos guiados (`workshop_puzzles.gd`) ou o treino
## (`workshop_training.gd`), o que ela montou, o que a última conferência viu e em que momento está
## (`stage`). Trocar de desenho, ir para o treino ou sair não apaga nada enquanto o jogo está aberto; o que
## ela já resolveu vem do banco (`state.workshop`).

const BlockBuild = preload("res://scripts/block_build.gd")
const WorkshopPuzzles = preload("res://scripts/workshop_puzzles.gd")
const WorkshopTraining = preload("res://scripts/workshop_training.gd")
const WorkshopExplainer = preload("res://scripts/workshop_explainer.gd")

var is_training := false
var puzzle_index := 0
## De 1 a `WorkshopTraining.LEVELS.size()`.
var training_level := 1
## `building` (montando), `wrong` (a conferência achou diferença) ou `right` (igual aos desenhos).
var stage := "building"
var done_ids: Array = []
## nível -> treinos certos.
var training_solved := {}
var _training := WorkshopTraining.new()
var _training_puzzle := {}
## Um treino conta uma vez só, mesmo que ela mexa nos blocos e confira de novo.
var _is_training_counted := false
var _builds := {}
var _seen_views := {}
## O que estava na mesa antes de esvaziar, para trazer de volta.
var _emptied_heights: Array = []
## A explicação da última conferência: fica igual enquanto ela arruma os blocos.
var _last_explanation := ""
var _level_up_note := ""


## O que o banco guarda. Na primeira vez, abre no primeiro desenho que falta ou, sem nenhum, no treino.
func load_progress(workshop_state: Dictionary, is_first_time: bool) -> void:
	done_ids = workshop_state.get("completedDrawings", []).duplicate()
	training_solved = {}
	for level in range(1, WorkshopTraining.LEVELS.size() + 1):
		training_solved[level] = int(workshop_state.get("trainingSolvedByLevel", {}).get(str(level), 0))
	if not is_first_time:
		return
	training_level = first_open_level()
	var missing := range(WorkshopPuzzles.PUZZLES.size()).filter(func(index): return not WorkshopPuzzles.PUZZLES[index]["id"] in done_ids)
	if missing.is_empty():
		open_training()
	else:
		open_puzzle(missing[0])


func first_open_level() -> int:
	for level in training_solved:
		if training_solved[level] < WorkshopTraining.LEVEL_GOAL:
			return level
	return WorkshopTraining.LEVELS.size()


func has_saved_progress() -> bool:
	return not done_ids.is_empty() or total_training_solved() > 0


func total_training_solved() -> int:
	return training_solved.values().reduce(func(total, solved): return total + solved, 0)


func puzzle() -> Dictionary:
	return _training_puzzle if is_training else WorkshopPuzzles.PUZZLES[puzzle_index]


func model() -> BlockBuild:
	return BlockBuild.new(puzzle()["model"])


func build() -> BlockBuild:
	return _builds.get_or_add(puzzle()["id"], BlockBuild.new())


## vista -> quadrados que a última conferência viu.
func seen_views() -> Dictionary:
	return _seen_views.get_or_add(puzzle()["id"], {})


func open_puzzle(index: int) -> void:
	is_training = false
	puzzle_index = index
	start_building()


## O treino, no desenho em que ela estava ou num novo.
func open_training() -> void:
	is_training = true
	if _training_puzzle.is_empty() or _is_training_counted:
		draw_new_training()
	start_building()


func choose_training_level(level: int) -> void:
	if level == training_level:
		return
	training_level = level
	draw_new_training()
	start_building()


func draw_new_training() -> void:
	_training_puzzle = _training.new_puzzle(training_level)
	_is_training_counted = false
	_builds.erase(WorkshopTraining.PUZZLE_ID)
	_seen_views.erase(WorkshopTraining.PUZZLE_ID)


func start_building() -> void:
	stage = "building"
	_emptied_heights = []


func put_block(cell: Vector2i) -> bool:
	return note_change(build().put_block(cell))


func take_block(cell: Vector2i) -> bool:
	return note_change(build().take_block(cell))


## Mudar os blocos depois de acertar volta a montar.
func note_change(has_changed: bool) -> bool:
	if has_changed:
		_emptied_heights = []
		if stage == "right":
			stage = "building"
	return has_changed


## Tira tudo da mesa ou, logo depois, traz de volta.
func empty_or_restore() -> bool:
	if build().block_count() == 0 and not can_restore():
		return false
	if can_restore():
		build().heights = _emptied_heights
		_emptied_heights = []
	else:
		_emptied_heights = build().heights
		build().clear_blocks()
	stage = "building"
	return true


func can_restore() -> bool:
	return not _emptied_heights.is_empty()


## O resultado da conferência. Devolve o que é para guardar no banco: `{drawing}`, `{level}` ou `{}`.
func judge_build() -> Dictionary:
	_last_explanation = WorkshopExplainer.explain_build(build(), puzzle())
	stage = "right" if _last_explanation == "" else "wrong"
	if stage == "wrong":
		return {}
	if is_training:
		return count_training()
	if puzzle()["id"] in done_ids:
		return {}
	done_ids.append(puzzle()["id"])
	return {"drawing": puzzle()["id"]}


## Mais um treino certo; ao completar a meta do nível, o próximo desenho já vem do nível seguinte.
func count_training() -> Dictionary:
	if _is_training_counted:
		_level_up_note = ""
		return {}
	_is_training_counted = true
	_level_up_note = ""
	var solved_level := training_level
	training_solved[solved_level] += 1
	if training_solved[solved_level] == WorkshopTraining.LEVEL_GOAL and solved_level < WorkshopTraining.LEVELS.size():
		training_level += 1
		_level_up_note = level_up_note(solved_level)
	return {"level": solved_level}


static func level_up_note(solved_level: int) -> String:
	return "\nVocê fez %d no nível %d. O próximo já é do nível %d!" % [WorkshopTraining.LEVEL_GOAL, solved_level, solved_level + 1]


func note() -> String:
	match stage:
		"right":
			return puzzle()["right"] + (_level_up_note if is_training else "")
		"wrong":
			return _last_explanation
	return puzzle()["start"]


func expression() -> String:
	return {"right": "comemorando", "wrong": "investigadora"}.get(stage, "curiosa")


## Do acerto para o próximo desenho; depois do último guiado vem o treino.
func move_on() -> void:
	if is_training:
		draw_new_training()
		start_building()
	elif is_last_puzzle():
		open_training()
	else:
		open_puzzle(puzzle_index + 1)


func is_last_puzzle() -> bool:
	return puzzle_index == WorkshopPuzzles.PUZZLES.size() - 1


func title() -> String:
	if not is_training:
		return "Oficina de montar  ·  %s" % puzzle()["title"]
	var solved := total_training_solved()
	return "Treino  ·  %s  ·  %d %s" % [puzzle()["title"], solved, "feito" if solved == 1 else "feitos"]
