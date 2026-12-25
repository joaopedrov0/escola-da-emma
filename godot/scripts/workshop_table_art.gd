extends Node2D
## A base verde e os blocos da oficina em pixel art, desenhados num quadro pequeno (`workshop_table.gd`
## amplia 3x) a partir de `block_projection.gd`, para a mesa girar sem uma figura para cada ângulo.

const BlockBuild = preload("res://scripts/block_build.gd")
const BlockProjection = preload("res://scripts/block_projection.gd")
const GameTheme = preload("res://scripts/game_theme.gd")
const LINE := Color("3b2a1d")
const FRONT_COLOR := Color("4f8fc0")
const SIDE_COLOR := Color("cf6a45")
const TOP_COLOR := Color("f0c65a")
const COLORED_FACES := {"front": FRONT_COLOR, "back": Color("3f749d"), "right": SIDE_COLOR, "left": Color("a85334"), "top": TOP_COLOR}
const WOODEN_FACES := {"front": Color("d3a263"), "back": Color("d3a263"), "right": Color("b58145"), "left": Color("b58145"), "top": Color("ecca92")}
const MAT_COLOR := Color("4c8a6a")
const MAT_LINE := Color("86b897")
const MAT_FACES := {"front": Color("3a6d53"), "back": Color("3a6d53"), "right": Color("2f5c46"), "left": Color("2f5c46"), "top": MAT_COLOR}
const MAT_BORDER := 0.4
const MAT_THICKNESS := 0.22
const STRIP_WIDTH := 0.2

var projection := BlockProjection.new()
var build := BlockBuild.new()
var is_colored := true
## Lugar escolhido (teclado ou último clique) e o que está debaixo do mouse; (-1, -1) não mostra nada.
var selected_cell := Vector2i(1, 1)
var hovered_cell := Vector2i(-1, -1)


func _draw() -> void:
	draw_mat()
	for block in projection.sorted_blocks(build):
		draw_block(block)
	if hovered_cell.x >= 0 and hovered_cell != selected_cell:
		draw_outline(projection.face_corners(pile_top(hovered_cell) + Vector3.DOWN, "top"), GameTheme.CREAM)
	if selected_cell.x >= 0:
		draw_selected_place()


func pile_top(cell: Vector2i) -> Vector3:
	return Vector3(cell.x, build.height_at(cell), cell.y)


func draw_mat() -> void:
	var corner := Vector3(-MAT_BORDER, -MAT_THICKNESS, -MAT_BORDER)
	var side := BlockBuild.VIEW_SIZE + 2 * MAT_BORDER
	for face in projection.visible_faces():
		var corners := projection.face_corners(corner, face, Vector3(side, MAT_THICKNESS, side))
		fill_face(corners, MAT_FACES[face])
		draw_outline(corners, LINE)
	if not "top" in projection.visible_faces():
		return
	draw_mat_strips(corner + Vector3(0, MAT_THICKNESS, 0), side)
	for step in BlockBuild.VIEW_SIZE + 1:
		draw_pixel_line(projection.project_point(Vector3(step, 0, 0)), projection.project_point(Vector3(step, 0, BlockBuild.VIEW_SIZE)), MAT_LINE)
		draw_pixel_line(projection.project_point(Vector3(0, 0, step)), projection.project_point(Vector3(BlockBuild.VIEW_SIZE, 0, step)), MAT_LINE)


## As faixas que dizem onde é a frente (azul) e o lado (laranja), também nos blocos sem cor.
func draw_mat_strips(corner: Vector3, side: float) -> void:
	var flat_down := Vector3.DOWN
	var front_strip := projection.face_corners(corner + flat_down + Vector3(0, 0, side - STRIP_WIDTH), "top", Vector3(side, 1, STRIP_WIDTH))
	var side_strip := projection.face_corners(corner + flat_down + Vector3(side - STRIP_WIDTH, 0, 0), "top", Vector3(STRIP_WIDTH, 1, side))
	fill_face(side_strip, SIDE_COLOR)
	fill_face(front_strip, FRONT_COLOR)
	draw_outline(projection.face_corners(corner + flat_down, "top", Vector3(side, 1, side)), LINE)


func draw_block(block: Vector3) -> void:
	var colors: Dictionary = COLORED_FACES if is_colored else WOODEN_FACES
	for face in projection.visible_faces():
		var corners := projection.face_corners(block, face)
		fill_face(corners, colors[face])
		if face != "top":
			var shine: Color = colors[face].lightened(0.28)
			draw_pixel_line(corners[0] + Vector2.DOWN, corners[1] + Vector2.DOWN, shine)
		draw_outline(corners, LINE)


## O lugar escolhido: o próximo bloco em transparência ou, com a pilha cheia, só o topo dela.
func draw_selected_place() -> void:
	var top := pile_top(selected_cell)
	if build.height_at(selected_cell) >= BlockBuild.MAX_HEIGHT:
		draw_outline(projection.face_corners(top + Vector3.DOWN, "top"), GameTheme.CREAM)
		return
	for face in projection.visible_faces():
		var corners := projection.face_corners(top, face)
		fill_face(corners, Color(GameTheme.CREAM, 0.34))
		draw_outline(corners, GameTheme.CREAM)


## Uma face vista de quina vira uma linha: não há o que pintar.
func fill_face(corners: PackedVector2Array, color: Color) -> void:
	if absf((corners[1] - corners[0]).cross(corners[3] - corners[0])) > 1.0:
		draw_colored_polygon(corners, color)


func draw_outline(corners: PackedVector2Array, color: Color) -> void:
	for index in corners.size():
		draw_pixel_line(corners[index], corners[(index + 1) % corners.size()], color)


## Linha de 1 ponto, sem suavizar.
func draw_pixel_line(from: Vector2, to: Vector2, color: Color) -> void:
	draw_line(from + Vector2(0.5, 0.5), to + Vector2(0.5, 0.5), color, -1.0)
