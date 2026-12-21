extends RefCounted
## Folhas de pixel art da Kenney (CC0, `art/kenney/`): células de 16 x 16 px com 1 px de margem.
## Tudo é desenhado em 3x (um tile da casa tem 48 px) e com filtro "nearest", para os pixels
## ficarem nítidos.

const INDOORS: Texture2D = preload("res://art/kenney/roguelike-indoors.png")
const CHARACTERS: Texture2D = preload("res://art/kenney/roguelike-characters.png")
const CELL := 16
const CELL_STRIDE := 17
## Tamanho de um pixel da arte na tela.
const PIXEL := 3


static func cell_region(cell: Vector2i) -> Rect2:
	return Rect2(Vector2(cell) * CELL_STRIDE, Vector2(CELL, CELL))


## Desenha uma célula da folha esticada para `target_rect`.
static func draw_cell(canvas: CanvasItem, sheet: Texture2D, cell: Vector2i, target_rect: Rect2, flip_h := false) -> void:
	if flip_h:
		# Espelha em volta do meio do retângulo, para a figura não sair do lugar ao virar.
		canvas.draw_set_transform(Vector2(target_rect.get_center().x * 2.0, 0), 0.0, Vector2(-1, 1))
	canvas.draw_texture_rect_region(sheet, target_rect, cell_region(cell))
	if flip_h:
		canvas.draw_set_transform(Vector2.ZERO)


## Uma fileira de células lado a lado a partir de `top_left`, cada uma com `cell_size` px.
static func draw_cell_row(canvas: CanvasItem, sheet: Texture2D, cells: Array, top_left: Vector2, cell_size: float) -> void:
	for cell_index in cells.size():
		var cell_rect := Rect2(top_left + Vector2(cell_index * cell_size, 0), Vector2(cell_size, cell_size))
		draw_cell(canvas, sheet, cells[cell_index], cell_rect)


## Retrato de uma célula de personagem para a interface, sem borrar os pixels.
static func build_sprite_rect(sheet: Texture2D, cell: Vector2i, display_size: Vector2) -> TextureRect:
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = cell_region(cell)
	var sprite_rect := TextureRect.new()
	sprite_rect.texture = atlas
	sprite_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite_rect.custom_minimum_size = display_size
	sprite_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return sprite_rect
