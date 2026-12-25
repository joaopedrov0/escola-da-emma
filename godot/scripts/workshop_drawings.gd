extends Control
## Os desenhos da oficina pregados ao lado da mesa: um cartão para cada vista, com o desenho e, depois
## das fotos, a foto do que ela montou. Onde os dois diferem, a foto marca o quadrado que falta (+) ou
## sobra (−). A foto fica até a próxima, para ela arrumar os blocos olhando para o erro.

const BlockBuild = preload("res://scripts/block_build.gd")
const GameTheme = preload("res://scripts/game_theme.gd")
const TableArt = preload("res://scripts/workshop_table_art.gd")
const CARD_SIZE := Vector2(416, 152)
const CARD_GAP := 11.0
const SQUARE := 34.0
const DRAWING_CORNER := Vector2(122, 12)
const PHOTO_CORNER := Vector2(278, 12)
const FONT_SIZE := 18
const PAPER := Color("fffaf0")
const PHOTO_FRAME := Color("ffffff")
const EMPTY_SQUARE := Color("f1e7d2")
const SQUARE_EDGE := Color("d9c3a0")
const SHADOW := Color(0, 0, 0, 0.24)
const RIGHT_COLOR := Color("2f7d4a")
const WRONG_COLOR := Color("c0392b")
const WOODEN_SQUARE := Color("d3a263")
const VIEW_COLORS := {"front": TableArt.FRONT_COLOR, "side": TableArt.SIDE_COLOR, "top": TableArt.TOP_COLOR}
const VIEW_TITLES := {"front": "De frente", "side": "De lado", "top": "De cima"}

var _views: Array = []
var _model: BlockBuild
var _is_colored := true
## vista -> quadrados da última foto.
var _photos := {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_drawings(model: BlockBuild, views: Array, is_colored: bool, photos: Dictionary) -> void:
	_model = model
	_views = views
	_is_colored = is_colored
	_photos = photos
	queue_redraw()


func show_photo(view: String, squares: Array) -> void:
	_photos[view] = squares
	queue_redraw()


func is_photo_right(view: String) -> bool:
	return _photos.get(view, []) == _model.view_squares(view)


func _draw() -> void:
	for index in _views.size():
		draw_card(_views[index], Vector2(0, index * (CARD_SIZE.y + CARD_GAP)))


func draw_card(view: String, corner: Vector2) -> void:
	draw_rect(Rect2(corner + Vector2(4, 6), CARD_SIZE), SHADOW)
	draw_rect(Rect2(corner, CARD_SIZE), PAPER)
	draw_rect(Rect2(corner, Vector2(8, CARD_SIZE.y)), VIEW_COLORS[view])
	draw_text(VIEW_TITLES[view], corner + Vector2(20, 34), 96, GameTheme.INK, HORIZONTAL_ALIGNMENT_LEFT)
	draw_eye(corner + Vector2(48, 66), VIEW_COLORS[view])
	draw_squares(_model.view_squares(view), corner + DRAWING_CORNER, view)
	draw_text("desenho", corner + DRAWING_CORNER + Vector2(0, 126), SQUARE * 3, GameTheme.HINT_COLOR)
	var photo_corner := corner + PHOTO_CORNER
	if not _photos.has(view):
		draw_empty_photo(photo_corner)
		return
	draw_rect(Rect2(photo_corner, Vector2.ONE * SQUARE * 3).grow(6), PHOTO_FRAME)
	draw_rect(Rect2(photo_corner, Vector2.ONE * SQUARE * 3).grow(6), SQUARE_EDGE, false, 2.0)
	draw_squares(_photos[view], photo_corner, view)
	draw_differences(_model.view_squares(view), _photos[view], photo_corner)
	draw_result_badge(is_photo_right(view), Vector2(corner.x + 251, corner.y + 63))
	draw_text("sua foto", photo_corner + Vector2(0, 126), SQUARE * 3, GameTheme.HINT_COLOR)


func draw_text(text: String, baseline: Vector2, width: float, color: Color, alignment := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	draw_string(get_theme_default_font(), baseline, text, alignment, width, FONT_SIZE, color)


## O olho que vê esta face: a mesma cor da faixa da mesa e dos blocos.
func draw_eye(middle: Vector2, color: Color) -> void:
	var outline := PackedVector2Array()
	for step in 24:
		var angle := TAU * step / 24.0
		outline.append(middle + Vector2(cos(angle) * 26.0, sin(angle) * absf(sin(angle)) * 15.0))
	draw_colored_polygon(outline, Color.WHITE)
	draw_circle(middle, 11.0, color, true, -1.0, true)
	draw_circle(middle, 5.0, GameTheme.INK, true, -1.0, true)
	outline.append(outline[0])
	draw_polyline(outline, GameTheme.INK, 3.0, true)


func draw_squares(squares: Array, corner: Vector2, view: String) -> void:
	for line in BlockBuild.VIEW_SIZE:
		for column in BlockBuild.VIEW_SIZE:
			var place := square_place(corner, line, column)
			draw_rect(place, EMPTY_SQUARE)
			draw_rect(place, SQUARE_EDGE, false, 1.0)
	for line in BlockBuild.VIEW_SIZE:
		for column in BlockBuild.VIEW_SIZE:
			if squares[line][column]:
				draw_rect(square_place(corner, line, column), VIEW_COLORS[view] if _is_colored else WOODEN_SQUARE)
				draw_rect(square_place(corner, line, column), GameTheme.INK, false, 2.0)
	draw_front_edge(corner, view)


func square_place(corner: Vector2, line: int, column: int) -> Rect2:
	return Rect2(corner + Vector2(column, line) * SQUARE, Vector2.ONE * SQUARE)


## O chão da mesa e a faixa azul da frente: embaixo no desenho de cima, à esquerda no de lado.
func draw_front_edge(corner: Vector2, view: String) -> void:
	var full := SQUARE * 3
	if view == "top":
		draw_rect(Rect2(corner + Vector2(0, full), Vector2(full, 5)), TableArt.FRONT_COLOR)
		return
	draw_rect(Rect2(corner + Vector2(0, full), Vector2(full, 5)), TableArt.MAT_COLOR)
	if view == "side":
		draw_rect(Rect2(corner + Vector2(-5, 0), Vector2(5, full + 5)), TableArt.FRONT_COLOR)


func draw_empty_photo(corner: Vector2) -> void:
	var frame := Rect2(corner, Vector2.ONE * SQUARE * 3)
	for side in [[frame.position, Vector2(frame.end.x, frame.position.y)], [Vector2(frame.position.x, frame.end.y), frame.end],
			[frame.position, Vector2(frame.position.x, frame.end.y)], [Vector2(frame.end.x, frame.position.y), frame.end]]:
		draw_dashed_line(side[0], side[1], SQUARE_EDGE, 3.0, 10.0)
	draw_text("sua foto", corner + Vector2(0, 57), frame.size.x, GameTheme.HINT_COLOR)


func draw_differences(wanted: Array, built: Array, corner: Vector2) -> void:
	for line in BlockBuild.VIEW_SIZE:
		for column in BlockBuild.VIEW_SIZE:
			if wanted[line][column] == built[line][column]:
				continue
			var place := square_place(corner, line, column).grow(-3)
			var middle := place.get_center()
			draw_rect(place, PAPER)
			draw_rect(place, WRONG_COLOR, false, 3.0)
			draw_line(middle - Vector2(8, 0), middle + Vector2(8, 0), WRONG_COLOR, 4.0)
			if wanted[line][column]:
				draw_line(middle - Vector2(0, 8), middle + Vector2(0, 8), WRONG_COLOR, 4.0)


## Entre o desenho e a foto: igual (verde, com o sinal =) ou diferente (vermelho, ≠).
func draw_result_badge(is_right: bool, middle: Vector2) -> void:
	draw_circle(middle, 15.0, RIGHT_COLOR if is_right else WRONG_COLOR, true, -1.0, true)
	for shift in [-4.0, 4.0]:
		draw_line(middle + Vector2(-7, shift), middle + Vector2(7, shift), Color.WHITE, 3.0)
	if not is_right:
		draw_line(middle + Vector2(-5, 9), middle + Vector2(5, -9), Color.WHITE, 3.0)
