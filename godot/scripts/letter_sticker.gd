extends Control
## Um adesivo colado na folha da carta, com a mesma arte do app (`art/adesivos/<id>.svg`), um pouco
## torto. Enquanto ela escreve, dá para arrastar o adesivo pela folha; um clique sem arrastar descola.

signal sticker_moved
signal sticker_removed

const STICKER_SIZE := 58.0
## Quanto o mouse precisa andar para contar como arrasto e não como clique.
const DRAG_THRESHOLD := 6.0

var sticker_id := ""
## Inclinação em graus, como no app (-35 a 35).
var tilt := 0.0
var is_editable := false
var _texture: Texture2D
var _press_position := Vector2.ZERO
var _grab_offset := Vector2.ZERO
var _is_pressed := false
var _was_dragged := false


static func sticker_texture(id: String) -> Texture2D:
	var path := "res://art/adesivos/%s.svg" % id
	return load(path) if ResourceLoader.exists(path) else null


func setup(id: String, rotation_degrees: float, editable: bool) -> void:
	sticker_id = id
	tilt = rotation_degrees
	is_editable = editable
	_texture = sticker_texture(id)
	size = Vector2(STICKER_SIZE, STICKER_SIZE)
	mouse_filter = Control.MOUSE_FILTER_STOP if editable else Control.MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = Control.CURSOR_MOVE if editable else Control.CURSOR_ARROW
	tooltip_text = "Arraste para mudar de lugar · clique para descolar" if editable else ""
	queue_redraw()


## Centro do adesivo em % da folha, como o núcleo guarda.
func center_percent(sheet_size: Vector2) -> Vector2:
	var center := position + size / 2
	return Vector2(center.x / sheet_size.x * 100.0, center.y / sheet_size.y * 100.0)


func place_at_percent(percent: Vector2, sheet_size: Vector2) -> void:
	position = Vector2(percent.x / 100.0 * sheet_size.x, percent.y / 100.0 * sheet_size.y) - size / 2


func _draw() -> void:
	if _texture == null:
		return
	var center := size / 2
	draw_set_transform(center, deg_to_rad(tilt), Vector2.ONE)
	draw_circle(Vector2(1.5, 2.5), STICKER_SIZE / 2 - 1, Color(0, 0, 0, 0.18))
	draw_texture_rect(_texture, Rect2(-center, size), false)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


func _gui_input(event: InputEvent) -> void:
	if not is_editable:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_is_pressed = true
			_was_dragged = false
			_press_position = event.global_position
			_grab_offset = event.position
		elif _is_pressed:
			_is_pressed = false
			if _was_dragged:
				sticker_moved.emit()
			else:
				sticker_removed.emit()
		accept_event()
	elif event is InputEventMouseMotion and _is_pressed:
		if event.global_position.distance_to(_press_position) > DRAG_THRESHOLD:
			_was_dragged = true
		var parent_size: Vector2 = get_parent().size
		position = (position + event.position - _grab_offset).clamp(-size / 2, parent_size - size / 2)
		accept_event()
