extends Control
## A bandeja "Máquinas": as máquinas que estão na mão dela, com a escolhida em destaque. Setas para
## cima e para baixo trocam a escolhida; com o mouse, é clicar nela.

signal machine_clicked(hand_index: int)

const GameTheme = preload("res://scripts/game_theme.gd")
const MachineArt = preload("res://scripts/machine_art.gd")
const PizzaLine = preload("res://scripts/pizza_line.gd")
const FRAMES_CORNER := Vector2(14, 28)
const FRAME_SIZE := Vector2(52, 82)
const FRAME_STEP := 56.0
const SINGLE_FRAME := Vector2(84, 82)
const FRAME_COLOR := Color("4d331b")

var _hand: Array = []
var _held := 0
## Quantas máquinas a etapa tem para ela mexer: com uma só, a bandeja diz o nome e onde ela está.
var _only_machine := {}
var _is_watching := false


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func show_hand(line: PizzaLine, is_watching: bool) -> void:
	_is_watching = is_watching
	_hand = line.hand
	_held = line.held
	var movable := line.hand + line.placed.values()
	_only_machine = movable[0] if movable.size() == 1 else {}
	queue_redraw()


func hand_text() -> String:
	if not _only_machine.is_empty():
		return "%s\n%s" % [PizzaLine.MACHINE_NAMES[_only_machine["name"]], "na mesa" if _hand.is_empty() else "na sua mão"]
	if _hand.is_empty():
		return "Esta linha já está pronta." if _is_watching else "Estão todas na mesa."
	return PizzaLine.MACHINE_NAMES[_hand[_held]["name"]]


func frame_rect(hand_index: int) -> Rect2:
	return Rect2(FRAMES_CORNER + Vector2(hand_index * FRAME_STEP, 0), FRAME_SIZE)


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	for hand_index in _hand.size():
		if frame_rect(hand_index).has_point(event.position):
			machine_clicked.emit(hand_index)


func _draw() -> void:
	var font := get_theme_default_font()
	draw_string(font, Vector2(14, 21), "Máquinas", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, GameTheme.GOLD)
	if not _only_machine.is_empty():
		draw_style_box(GameTheme.flat_box(FRAME_COLOR, 8, 0, 0), Rect2(FRAMES_CORNER, SINGLE_FRAME))
		MachineArt.draw_machine(self, _only_machine["name"], FRAMES_CORNER + Vector2(18, 4), 1.5, Color(1, 1, 1, 0.45 if _hand.is_empty() else 1.0))
		draw_multiline_string(font, Vector2(112, 54), hand_text(), HORIZONTAL_ALIGNMENT_LEFT, 180, 18, -1, GameTheme.CREAM)
		return
	if _hand.is_empty():
		draw_string(font, Vector2(14, 54), hand_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, GameTheme.CREAM)
		return
	draw_string(font, Vector2(100, 21), hand_text(), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 114, 18, GameTheme.CREAM)
	for hand_index in _hand.size():
		var frame_style := GameTheme.flat_box(FRAME_COLOR, 8, 0, 0)
		if hand_index == _held:
			frame_style.set_border_width_all(4)
			frame_style.border_color = GameTheme.GOLD
		draw_style_box(frame_style, frame_rect(hand_index))
		MachineArt.draw_machine(self, _hand[hand_index]["name"], frame_rect(hand_index).position + Vector2(2, 5), 1.5)
