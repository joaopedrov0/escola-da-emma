extends "res://scripts/house_layout.gd"
## Tampa da oficina enquanto a porta está trancada: desenha parede no lugar da sala, com o mesmo traço do
## resto da casa, para ela só ver a porta e a luz que passa por baixo. Não cria paredes sólidas; quem
## segura a menina é a porta (`workshop_door.gd`).

## Colunas e linhas do mapa que a tampa redesenha: a sala e as paredes em volta.
const COVERED_TILES := Rect2i(15, 8, 10, 9)


func room_map() -> Array:
	return HOUSE_MAP.map(func(row): return row.replace("O", "#"))


func _ready() -> void:
	pass


func _draw() -> void:
	var walls := room_map()
	for row_index in range(COVERED_TILES.position.y, COVERED_TILES.end.y):
		for column_index in range(COVERED_TILES.position.x, COVERED_TILES.end.x):
			draw_house_tile(walls[row_index][column_index], column_index, row_index)
