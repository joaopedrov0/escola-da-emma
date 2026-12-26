extends Control
## A mesa da oficina: mostra os blocos em pixel art (`workshop_table_art.gd`), gira, vira para ela a
## frente, o lado e o alto na hora de conferir e avisa em que pilha ela clicou. Quem manda é o painel
## (`workshop_panel.gd`).

signal cell_pressed(cell: Vector2i, wants_removal: bool)

const BlockBuild = preload("res://scripts/block_build.gd")
const BlockProjection = preload("res://scripts/block_projection.gd")
const GameTheme = preload("res://scripts/game_theme.gd")
const TableArt = preload("res://scripts/workshop_table_art.gd")
const PixelSheet = preload("res://scripts/pixel_sheet.gd")
const PIXEL := PixelSheet.PIXEL
const TABLE_SIZE := Vector2(720, 378)
const MAT_CENTER := Vector2(120, 80)
const WOOD_COLOR := Color("c8a27c")
const WOOD_EDGE := Color("8a5c38")
const WOOD_GRAIN := Color("bb946d")
const VIEW_BACKGROUND := Color("e9dfc8")
const TURN_SECONDS := 0.4
const VIEW_MOVE_SECONDS := 0.7
const VIEW_HOLD_SECONDS := 0.55
const VIEW_CAPTIONS := {"front": "De frente", "side": "De lado", "top": "De cima"}
## O nome de cada beirada, do ponto de vista dos desenhos, e a cor da plaquinha.
const EDGE_LABELS := [
	["front", "frente", Vector3(1.5, 0, 4.3), TableArt.FRONT_COLOR], ["right", "lado", Vector3(4.35, 0, 1.5), TableArt.SIDE_COLOR],
	["back", "atrás", Vector3(1.5, 0, -1.3), GameTheme.WOOD], ["left", "outro lado", Vector3(-1.35, 0, 1.5), GameTheme.WOOD],
]
const LABEL_FONT_SIZE := 18

var art := TableArt.new()
var quarter_turns := 0
var can_edit := true
## Volta e altura da câmera, em graus (para a animação).
var camera_angles: Vector2:
	get:
		return Vector2(art.projection.yaw, art.projection.pitch)
	set(angles):
		place_camera(angles)
## 0 montando, 1 com o fundo claro de quando ela confere um lado.
var _view_amount := 0.0
var _shown_view := ""
var _tween: Tween
var _picture: TextureRect
var _overlay: Control


func _init() -> void:
	custom_minimum_size = TABLE_SIZE
	size = TABLE_SIZE
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	var frame := SubViewport.new()
	frame.size = Vector2i(TABLE_SIZE / PIXEL)
	frame.transparent_bg = true
	frame.disable_3d = true
	frame.gui_disable_input = true
	frame.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	frame.add_child(art)
	add_child(frame)
	art.projection.center = MAT_CENTER
	_picture = TextureRect.new()
	_picture.texture = frame.get_texture()
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.size = TABLE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# O quadro é transparente: o que é translúcido nele (o próximo bloco) já vem multiplicado.
	var blend := CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_picture.material = blend
	add_child(_picture)
	_overlay = Control.new()
	_overlay.size = TABLE_SIZE
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(draw_overlay)
	add_child(_overlay)
	mouse_exited.connect(func(): hover_cell(Vector2i(-1, -1)))


func show_build(build: BlockBuild, is_colored: bool) -> void:
	art.build = build
	art.is_colored = is_colored
	redraw_table()


func select_cell(cell: Vector2i) -> void:
	art.selected_cell = cell
	redraw_table()


func hover_cell(cell: Vector2i) -> void:
	if art.hovered_cell != cell:
		art.hovered_cell = cell
		redraw_table()


func redraw_table() -> void:
	art.queue_redraw()
	_overlay.queue_redraw()
	queue_redraw()


func is_animating() -> bool:
	return _tween != null and _tween.is_valid()


## Um quarto de volta, para ela ver a parte de trás.
func turn_table() -> void:
	finish_animation()
	quarter_turns += 1
	_tween = create_tween()
	add_camera_move(resting_yaw(), BlockProjection.RESTING_PITCH, TURN_SECONDS)


func resting_yaw() -> float:
	return BlockProjection.RESTING_YAW + 90.0 * quarter_turns


func reset_camera() -> void:
	stop_animation()
	quarter_turns = 0
	place_camera(Vector2(resting_yaw(), BlockProjection.RESTING_PITCH))


## A mesa mostra cada lado dos desenhos, avisa (`on_view.call(vista)`) e volta.
func show_views(views: Array, on_view: Callable, on_done: Callable) -> void:
	finish_animation()
	_tween = create_tween()
	_tween.tween_method(set_view_amount, 0.0, 1.0, 0.2)
	var from_yaw := art.projection.yaw
	for view in views:
		var angles: Vector2 = BlockProjection.VIEW_ANGLES[view]
		from_yaw += wrapf(angles.x - from_yaw, -180.0, 180.0)
		_tween.tween_callback(func(): _shown_view = view)
		add_camera_move(from_yaw, angles.y, VIEW_MOVE_SECONDS)
		_tween.tween_callback(on_view.bind(view))
		_tween.tween_interval(VIEW_HOLD_SECONDS)
	quarter_turns = 0
	from_yaw += wrapf(resting_yaw() - from_yaw, -180.0, 180.0)
	_tween.tween_callback(func(): _shown_view = "")
	add_camera_move(from_yaw, BlockProjection.RESTING_PITCH, VIEW_MOVE_SECONDS)
	_tween.parallel().tween_method(set_view_amount, 1.0, 0.0, VIEW_MOVE_SECONDS)
	_tween.tween_callback(on_done)


## Leva a câmera do ângulo em que ela estiver na hora até o pedido.
func add_camera_move(to_yaw: float, to_pitch: float, seconds: float) -> void:
	_tween.tween_property(self, "camera_angles", Vector2(to_yaw, to_pitch), seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func place_camera(angles: Vector2) -> void:
	art.projection.yaw = angles.x
	art.projection.pitch = angles.y
	redraw_table()


func set_view_amount(amount: float) -> void:
	_view_amount = amount
	redraw_table()


## Pula para o fim do movimento (tecla apertada no meio dele, ou teste automático).
func finish_animation() -> void:
	if is_animating():
		_tween.custom_step(60.0)
		_tween.kill()


func stop_animation() -> void:
	if _tween != null:
		_tween.kill()
	_view_amount = 0.0
	_shown_view = ""


func cell_under_mouse(at: Vector2) -> Vector2i:
	return art.projection.cell_at(at / PIXEL, art.build)


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouse:
		return
	var cell := cell_under_mouse(event.position) if can_edit and not is_animating() else Vector2i(-1, -1)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if cell.x >= 0 else Control.CURSOR_ARROW
	hover_cell(cell)
	if cell.x < 0 or not event is InputEventMouseButton or not event.pressed:
		return
	if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		cell_pressed.emit(cell, event.button_index == MOUSE_BUTTON_RIGHT)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, TABLE_SIZE), WOOD_EDGE)
	draw_rect(Rect2(Vector2.ZERO, TABLE_SIZE).grow(-PIXEL), WOOD_COLOR.lerp(VIEW_BACKGROUND, _view_amount))
	for grain in range(1, 8):
		draw_rect(Rect2(PIXEL, roundf(grain * TABLE_SIZE.y / 8.0), TABLE_SIZE.x - 2 * PIXEL, PIXEL), Color(WOOD_GRAIN, 1.0 - _view_amount))


## Por cima dos blocos: os nomes das beiradas ou, enquanto confere, o lado que está à mostra.
func draw_overlay() -> void:
	if _view_amount == 0.0:
		for edge in EDGE_LABELS:
			if edge[0] in art.projection.visible_faces():
				draw_plate(edge[1], art.projection.project_point(edge[2]) * PIXEL, edge[3])
		return
	if _shown_view != "":
		draw_plate(VIEW_CAPTIONS[_shown_view], Vector2(TABLE_SIZE.x / 2.0, 34), GameTheme.WOOD)


func draw_plate(text: String, middle: Vector2, color: Color) -> void:
	var font := get_theme_default_font()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_FONT_SIZE).x + 22.0
	var plate := Rect2(middle - Vector2(width / 2.0, 15), Vector2(width, 30))
	_overlay.draw_style_box(GameTheme.flat_box(color.darkened(0.35), 8, 0, 0), plate)
	_overlay.draw_string(font, plate.position + Vector2(0, 21), text, HORIZONTAL_ALIGNMENT_CENTER, width, LABEL_FONT_SIZE, GameTheme.CREAM)
