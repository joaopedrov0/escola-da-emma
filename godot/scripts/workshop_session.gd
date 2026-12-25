extends RefCounted
## O que aconteceu na oficina desde que ela abriu, sem tela: o desenho de agora, o que ela montou em cada
## um, as últimas fotos e em que momento está (`stage`). Trocar de desenho ou sair não apaga nada; fechar
## o jogo apaga (o protótipo não grava).

const BlockBuild = preload("res://scripts/block_build.gd")
const WorkshopPuzzles = preload("res://scripts/workshop_puzzles.gd")
const WorkshopExplainer = preload("res://scripts/workshop_explainer.gd")

var puzzle_index := 0
## `building` (montando), `wrong` (as fotos não batem), `right` (batem), `home` (montar com blocos de
## verdade) ou `finished` (acabaram os desenhos).
var stage := "building"
var done_ids: Array = []
var _builds := {}
var _photos := {}
## O que estava na mesa antes de esvaziar, para trazer de volta.
var _emptied_heights: Array = []
## A explicação das últimas fotos: fica igual enquanto ela arruma os blocos, como as fotos.
var _photo_explanation := ""


func puzzle() -> Dictionary:
	return WorkshopPuzzles.PUZZLES[puzzle_index]


func model() -> BlockBuild:
	return BlockBuild.new(puzzle()["model"])


func build() -> BlockBuild:
	return _builds.get_or_add(puzzle()["id"], BlockBuild.new())


func photos() -> Dictionary:
	return _photos.get_or_add(puzzle()["id"], {})


func open_puzzle(index: int) -> void:
	puzzle_index = index
	stage = "building"
	_emptied_heights = []


func can_change_blocks() -> bool:
	return stage in ["building", "wrong", "right"]


func put_block(cell: Vector2i) -> bool:
	return can_change_blocks() and note_change(build().put_block(cell))


func take_block(cell: Vector2i) -> bool:
	return can_change_blocks() and note_change(build().take_block(cell))


## Mudar os blocos depois de acertar volta a montar.
func note_change(has_changed: bool) -> bool:
	if has_changed:
		_emptied_heights = []
		if stage == "right":
			stage = "building"
	return has_changed


## Tira tudo da mesa ou, logo depois, traz de volta.
func empty_or_restore() -> bool:
	if not can_change_blocks() or (build().block_count() == 0 and not can_restore()):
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


func explanation() -> String:
	return WorkshopExplainer.explain_build(build(), puzzle())


## Depois das fotos: certo ou errado.
func judge_photos() -> void:
	_photo_explanation = explanation()
	stage = "right" if _photo_explanation == "" else "wrong"
	if stage == "right" and not puzzle()["id"] in done_ids:
		done_ids.append(puzzle()["id"])


func note() -> String:
	match stage:
		"right":
			return puzzle()["right"]
		"wrong":
			return _photo_explanation
		"home":
			return WorkshopExplainer.real_blocks_note(build(), puzzle())
		"finished":
			return "Você chegou ao fim dos desenhos! Que tal inventar um objeto, desenhar as três vistas e pedir para alguém montar?"
	return puzzle()["start"]


func expression() -> String:
	return {"right": "comemorando", "wrong": "investigadora", "home": "curiosa", "finished": "comemorando"}.get(stage, "curiosa")


## Do acerto para os blocos de verdade, e deles para o próximo desenho.
func move_on() -> void:
	if stage == "right":
		stage = "home"
	elif stage == "home" and is_last_puzzle():
		stage = "finished"
	elif stage == "home":
		open_puzzle(puzzle_index + 1)


func is_last_puzzle() -> bool:
	return puzzle_index == WorkshopPuzzles.PUZZLES.size() - 1
