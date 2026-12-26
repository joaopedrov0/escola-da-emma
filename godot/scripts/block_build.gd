extends RefCounted
## O que ela montou na oficina, sem desenho: nove lugares, cada um com uma pilha de 0 a 3 cubos. Sem
## blocos no ar, para ela poder repetir tudo com cubos de verdade. Uma vista é o que se enxerga de um
## lado: `VIEW_SIZE` linhas de quadrados, de cima para baixo e da esquerda para a direita. Construções
## diferentes podem dar as mesmas vistas; todas valem.

const VIEW_SIZE := 3
const MAX_HEIGHT := 3
## De frente, da direita e de cima (com a frente embaixo).
const VIEWS := ["front", "side", "top"]

## Altura de cada pilha: `heights[fileira][coluna]`, com a fileira 0 no fundo e a 2 na frente.
var heights: Array = []


func _init(first_heights: Array = []) -> void:
	clear_blocks()
	if not first_heights.is_empty():
		heights = first_heights.duplicate(true)


func clear_blocks() -> void:
	heights = []
	for _row in VIEW_SIZE:
		heights.append([0, 0, 0])


func height_at(cell: Vector2i) -> int:
	return heights[cell.y][cell.x]


func put_block(cell: Vector2i) -> bool:
	if height_at(cell) >= MAX_HEIGHT:
		return false
	heights[cell.y][cell.x] += 1
	return true


func take_block(cell: Vector2i) -> bool:
	if height_at(cell) == 0:
		return false
	heights[cell.y][cell.x] -= 1
	return true


func block_count() -> int:
	var count := 0
	for row in heights:
		for pile in row:
			count += pile
	return count


## Altura que se vê em cada coluna, da esquerda para a direita, de frente (`front`) ou da direita (`side`,
## em que a esquerda é a fileira da frente).
func skyline(view: String) -> Array:
	var tallest := [0, 0, 0]
	for row in VIEW_SIZE:
		for column in VIEW_SIZE:
			var seen_column := column if view == "front" else VIEW_SIZE - 1 - row
			tallest[seen_column] = maxi(tallest[seen_column], heights[row][column])
	return tallest


## Os quadrados que se enxergam: `view_squares(...)[linha][coluna]` é verdadeiro onde há bloco.
func view_squares(view: String) -> Array:
	if view == "top":
		return heights.map(func(row): return row.map(func(pile): return pile > 0))
	var tallest := skyline(view)
	var squares: Array = []
	for line in VIEW_SIZE:
		squares.append(tallest.map(func(pile): return pile >= VIEW_SIZE - line))
	return squares


func has_same_view(other, view: String) -> bool:
	return view_squares(view) == other.view_squares(view)


func matches_views(model, views: Array) -> bool:
	return views.all(func(view): return has_same_view(model, view))
