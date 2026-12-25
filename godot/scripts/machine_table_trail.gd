extends Control
## O caminho da pizza até agora: uma figura para a massa e uma para cada máquina por onde ela passou,
## na ordem. As máquinas que faltam ficam como quadros vazios, sem contar o que vai acontecer. Numa
## linha comprida, ficam os últimos passos.

const GameTheme = preload("res://scripts/game_theme.gd")
const PizzaLine = preload("res://scripts/pizza_line.gd")
const PizzaPicture = preload("res://scripts/pizza_picture.gd")
const FRAME_SIZE := Vector2(88, 76)
const FRAME_STEP := 98.0
const FRAMES_CORNER := Vector2(16, 30)
const EMPTY_COLOR := Color("4d331b")
const LABEL_TOP := 70.0
const MAX_FRAMES := 4

var _pictures: Array = []
var _frame_count := 0
var _headline := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func show_steps(line: PizzaLine) -> void:
	_pictures = [{"label": "massa", "pizza": line.steps[0]["before"] if line.has_started() else line.pizza}]
	for step in line.steps:
		if not step["machine"] in PizzaLine.LINE_ENDS:
			_pictures.append({"label": PizzaLine.describe_step(step)["label"], "pizza": step["after"]})
	var machine_count := line.cells.keys().filter(func(cell): return cell.y != PizzaLine.BOX_ROW and not line.machine_at(cell).get("name", "crate") in ["crate", "window"]).size()
	_frame_count = clampi(maxi(machine_count + 1, _pictures.size()), 1, MAX_FRAMES)
	_pictures = _pictures.slice(-MAX_FRAMES)
	_headline = "" if line.steps.is_empty() else "Passo %d: %s" % [line.steps.size(), PizzaLine.describe_step(line.steps[-1])["sentence"]]
	queue_redraw()


func trail_texts() -> PackedStringArray:
	return PackedStringArray([_headline] + _pictures.map(func(picture): return picture["label"]))


func _draw() -> void:
	var font := get_theme_default_font()
	draw_string(font, Vector2(14, 21), _headline, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, GameTheme.GOLD)
	for frame in _frame_count:
		var frame_rect := Rect2(FRAMES_CORNER + Vector2(frame * FRAME_STEP, 0), FRAME_SIZE)
		draw_trail_frame(frame, frame_rect)
		if frame < _frame_count - 1:
			var tip := Vector2(frame_rect.end.x + 9, frame_rect.get_center().y)
			draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-7, -6), tip + Vector2(-7, 6)]), GameTheme.PAPER_EDGE)


func draw_trail_frame(frame: int, frame_rect: Rect2) -> void:
	if frame >= _pictures.size():
		draw_style_box(GameTheme.flat_box(EMPTY_COLOR, 8, 0, 0), frame_rect)
		return
	var frame_style := GameTheme.flat_box(GameTheme.CREAM, 8, 0, 0)
	if frame == _pictures.size() - 1:
		frame_style.set_border_width_all(4)
		frame_style.border_color = GameTheme.GOLD
	draw_style_box(frame_style, frame_rect)
	var is_thick: bool = _pictures[frame]["pizza"]["crust"] == "thick"
	PizzaPicture.draw_pizza(self, _pictures[frame]["pizza"], frame_rect.position + (Vector2(14, 3) if is_thick else Vector2(8, -4)), 2.5 if is_thick else 3.0)
	draw_string(get_theme_default_font(), Vector2(frame_rect.position.x, LABEL_TOP + FRAMES_CORNER.y), _pictures[frame]["label"], HORIZONTAL_ALIGNMENT_CENTER, FRAME_SIZE.x, 18, GameTheme.INK)
