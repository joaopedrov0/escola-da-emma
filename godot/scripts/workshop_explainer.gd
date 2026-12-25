extends RefCounted
## O que a personagem da oficina diz depois das fotos: qual vista ficou diferente do desenho e o que
## mudar. Uma coisa por vez, começando pelo chão, que é o mais fácil de arrumar.

const BlockBuild = preload("res://scripts/block_build.gd")
const WorkshopPuzzles = preload("res://scripts/workshop_puzzles.gd")
const EXPLAIN_ORDER := ["top", "front", "side"]
const VIEW_NAMES := {"front": "De frente", "side": "De lado", "top": "De cima"}
const COLUMN_NAMES := {
	"front": ["da esquerda", "do meio", "da direita"],
	"side": ["da esquerda (perto da frente)", "do meio", "da direita (perto do fundo)"],
}
const EMPTY_TABLE := "A mesa ainda está vazia. Ponha o primeiro bloco!"


## "" quando está certo; senão, a explicação.
static func explain_build(build: BlockBuild, puzzle: Dictionary) -> String:
	if build.block_count() == 0:
		return EMPTY_TABLE
	var model := BlockBuild.new(puzzle["model"])
	for view in EXPLAIN_ORDER:
		if view in puzzle["views"] and not build.has_same_view(model, view):
			return praise_right_views(build, model, puzzle["views"]) + explain_view(build, model, view)
	return explain_block_limit(build, WorkshopPuzzles.block_limit(puzzle))


## "De cima ficou igual! " quando pelo menos uma vista já bate.
static func praise_right_views(build: BlockBuild, model: BlockBuild, views: Array) -> String:
	var right_views := views.filter(func(view): return build.has_same_view(model, view))
	if right_views.is_empty():
		return ""
	var names := join_view_names(right_views)
	return names.left(1).to_upper() + names.substr(1) + (" ficou igual!\n" if right_views.size() == 1 else " ficaram iguais!\n")


## "de frente", "de frente e de cima" ou "de frente, de lado e de cima".
static func join_view_names(views: Array) -> String:
	var names := PackedStringArray(views.map(func(view): return str(VIEW_NAMES[view]).to_lower()))
	if names.size() == 1:
		return names[0]
	return ", ".join(names.slice(0, -1)) + " e " + names[-1]


static func explain_view(build: BlockBuild, model: BlockBuild, view: String) -> String:
	return explain_floor(build, model) if view == "top" else explain_skyline(build, model, view)


static func explain_floor(build: BlockBuild, model: BlockBuild) -> String:
	var difference := count_differences(model.view_squares("top"), build.view_squares("top"))
	var parts := PackedStringArray()
	if difference["missing"] > 0:
		parts.append("falta bloco em %s" % place_count(difference["missing"]))
	if difference["extra"] > 0:
		parts.append("sobra bloco em %s" % place_count(difference["extra"]))
	return "De cima, %s. Veja os quadrados marcados na sua foto." % " e ".join(parts)


static func place_count(count: int) -> String:
	return "1 lugar" if count == 1 else "%d lugares" % count


static func explain_skyline(build: BlockBuild, model: BlockBuild, view: String) -> String:
	var wanted := model.skyline(view)
	var built := build.skyline(view)
	for column in BlockBuild.VIEW_SIZE:
		if wanted[column] != built[column]:
			return "%s, a coluna %s tem altura %d no desenho e %d na foto." % [VIEW_NAMES[view], COLUMN_NAMES[view][column], wanted[column], built[column]]
	return ""


static func explain_block_limit(build: BlockBuild, limit: int) -> String:
	var used := build.block_count()
	if limit == 0 or used <= limit:
		return ""
	return "As fotos estão certas! Mas você usou %d blocos.\nTire alguns sem mudar nenhuma foto, até chegar a %d." % [used, limit]


## Quantos quadrados faltam e sobram na foto, comparada com o desenho.
static func count_differences(wanted: Array, built: Array) -> Dictionary:
	var difference := {"missing": 0, "extra": 0}
	for line in BlockBuild.VIEW_SIZE:
		for column in BlockBuild.VIEW_SIZE:
			if wanted[line][column] != built[line][column]:
				difference["missing" if wanted[line][column] else "extra"] += 1
	return difference


## O recado do último passo: repetir com cubos de verdade.
static func real_blocks_note(build: BlockBuild, puzzle: Dictionary) -> String:
	return "Agora com blocos de verdade! Separe %d cubos iguais, como dados.\nMonte igual e olhe %s: bateu?" % [build.block_count(), join_view_names(puzzle["views"])]
