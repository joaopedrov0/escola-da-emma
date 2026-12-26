extends RefCounted
## Como a mesa da oficina aparece na tela: a câmera dá a volta (`yaw`, em graus: 0 é de frente, 90 é da
## direita) e sobe (`pitch`: 0 é na altura da mesa, 90 é de cima). Sem perspectiva, então de frente, de
## lado e de cima os blocos viram os mesmos quadrados dos desenhos. As medidas são em pontos da pixel art.

const BlockBuild = preload("res://scripts/block_build.gd")
const BLOCK_SIZE := 20.8
## A câmera de montar: a frente e a direita aparecem, e as linhas descem 1 ponto a cada 3 e 1 a cada 1.
const RESTING_YAW := 30.0
const RESTING_PITCH := 35.264
const VIEW_ANGLES := {"front": Vector2(0, 0), "side": Vector2(90, 0), "top": Vector2(0, 90)}
## As faces de um cubo: para onde apontam e os quatro cantos, dando a volta.
const FACES := {
	"front": [Vector3(0, 0, 1), [Vector3(0, 1, 1), Vector3(1, 1, 1), Vector3(1, 0, 1), Vector3(0, 0, 1)]],
	"back": [Vector3(0, 0, -1), [Vector3(1, 1, 0), Vector3(0, 1, 0), Vector3(0, 0, 0), Vector3(1, 0, 0)]],
	"right": [Vector3(1, 0, 0), [Vector3(1, 1, 1), Vector3(1, 1, 0), Vector3(1, 0, 0), Vector3(1, 0, 1)]],
	"left": [Vector3(-1, 0, 0), [Vector3(0, 1, 0), Vector3(0, 1, 1), Vector3(0, 0, 1), Vector3(0, 0, 0)]],
	"top": [Vector3(0, 1, 0), [Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(0, 1, 1)]],
}

var yaw := RESTING_YAW
var pitch := RESTING_PITCH
## Onde o meio do chão da mesa aparece, em pontos.
var center := Vector2.ZERO


func project_point(point: Vector3) -> Vector2:
	var turn := deg_to_rad(yaw)
	var rise := deg_to_rad(pitch)
	var middle := BlockBuild.VIEW_SIZE / 2.0
	var across := (point.x - middle) * cos(turn) - (point.z - middle) * sin(turn)
	var toward := (point.x - middle) * sin(turn) + (point.z - middle) * cos(turn)
	return (center + BLOCK_SIZE * Vector2(across, toward * sin(rise) - point.y * cos(rise))).round()


## Para onde se olha a partir da mesa: quanto maior, mais perto da câmera.
func nearness(point: Vector3) -> float:
	return camera_direction().dot(point)


func camera_direction() -> Vector3:
	var turn := deg_to_rad(yaw)
	var rise := deg_to_rad(pitch)
	return Vector3(sin(turn) * cos(rise), sin(rise), cos(turn) * cos(rise))


func visible_faces() -> Array:
	return FACES.keys().filter(func(face): return camera_direction().dot(FACES[face][0]) > 0.01)


func face_corners(block: Vector3, face: String, box_size := Vector3.ONE) -> PackedVector2Array:
	return PackedVector2Array(FACES[face][1].map(func(corner): return project_point(block + corner * box_size)))


## O canto de baixo de cada bloco, do mais longe para o mais perto da câmera.
func sorted_blocks(build: BlockBuild) -> Array:
	var blocks: Array = []
	for row in BlockBuild.VIEW_SIZE:
		for column in BlockBuild.VIEW_SIZE:
			for level in build.height_at(Vector2i(column, row)):
				blocks.append(Vector3(column, level, row))
	blocks.sort_custom(func(first, second): return nearness(first) < nearness(second))
	return blocks


## O lugar debaixo do mouse: a pilha do bloco apontado ou o quadrado do chão. (-1, -1) fora da mesa.
func cell_at(point: Vector2, build: BlockBuild) -> Vector2i:
	var blocks := sorted_blocks(build)
	blocks.reverse()
	for block in blocks:
		for face in visible_faces():
			if Geometry2D.is_point_in_polygon(point, face_corners(block, face)):
				return Vector2i(int(block.x), int(block.z))
	for row in BlockBuild.VIEW_SIZE:
		for column in BlockBuild.VIEW_SIZE:
			if Geometry2D.is_point_in_polygon(point, face_corners(Vector3(column, -1, row), "top")):
				return Vector2i(column, row)
	return Vector2i(-1, -1)


## O vizinho na direção da seta como ela aparece na tela, com a mesa girada `quarter_turns` vezes.
static func neighbor_cell(cell: Vector2i, screen_direction: Vector2i, quarter_turns: int) -> Vector2i:
	var step := screen_direction
	for _turn in posmod(quarter_turns, 4):
		step = Vector2i(step.y, -step.x)
	var limit := Vector2i.ONE * (BlockBuild.VIEW_SIZE - 1)
	return (cell + step).clamp(Vector2i.ZERO, limit)
