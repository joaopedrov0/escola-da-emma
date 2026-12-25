extends Control
## As três bandejas embaixo da mesa de máquinas: as máquinas da mão (`machine_table_hand.gd`), o meio
## (como fazer, ou os passos que a pizza já deu) e a alavanca (`machine_table_lever.gd`).

signal main_pressed
signal run_all_pressed
signal restart_pressed
signal machine_clicked(hand_index: int)
signal place_clicked(cell: Vector2i)

const GameTheme = preload("res://scripts/game_theme.gd")
const KeyHint = preload("res://scripts/key_hint.gd")
const PizzaLine = preload("res://scripts/pizza_line.gd")
const HandTray = preload("res://scripts/machine_table_hand.gd")
const LeverTray = preload("res://scripts/machine_table_lever.gd")
const StepTrail = preload("res://scripts/machine_table_trail.gd")
const TRAY_COLOR := Color("24160b")
const HAND_RECT := Rect2(0, 0, 300, 118)
const MIDDLE_RECT := Rect2(314, 0, 430, 118)
const FIRST_HINT_PLACE := Vector2(16, 36)
const CHANGE_HINT_PLACE := Vector2(222, 76)
const LEVER_RECT := Rect2(758, 0, 406, 118)

var _hand: HandTray
var _trail: StepTrail
var _lever: LeverTray
var _how_to: Control
var _choose_hint: Button
var _use_hint: Button
var _change_hint: Button
var _restart_hint: Button


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hand = HandTray.new()
	add_tray_part(_hand, HAND_RECT)
	_hand.machine_clicked.connect(func(hand_index): machine_clicked.emit(hand_index))
	_restart_hint = KeyHint.make(["R"], "recomeçar", func(): restart_pressed.emit())
	_restart_hint.inline = true
	_restart_hint.position = Vector2(136, 68)
	add_child(_restart_hint)
	_trail = StepTrail.new()
	add_tray_part(_trail, MIDDLE_RECT)
	_how_to = Control.new()
	add_tray_part(_how_to, MIDDLE_RECT)
	_choose_hint = add_how_to_hint(["left", "right"], "escolhem o lugar", FIRST_HINT_PLACE)
	_use_hint = add_how_to_hint(["E"], "coloca ou tira", Vector2(16, 76))
	_change_hint = add_how_to_hint(["↑", "↓"], "trocam", CHANGE_HINT_PLACE)
	_lever = LeverTray.new()
	add_tray_part(_lever, LEVER_RECT)
	_lever.main_pressed.connect(func(): main_pressed.emit())
	_lever.run_all_pressed.connect(func(): run_all_pressed.emit())


func add_tray_part(part: Control, place: Rect2) -> void:
	part.position = place.position
	part.size = place.size
	add_child(part)


func add_how_to_hint(keys: Array, caption: String, at: Vector2) -> Button:
	var hint := KeyHint.new(keys, caption)
	hint.position = at
	_how_to.add_child(hint)
	return hint


func show_trays(line: PizzaLine, stage_kind: String, mode: String, button_text: String) -> void:
	_hand.show_hand(line, stage_kind == "watch")
	_trail.show_steps(line)
	_trail.visible = mode != "edit" or stage_kind == "watch"
	_how_to.visible = not _trail.visible
	_choose_hint.visible = line.focus_cells().size() > 1
	_use_hint.visible = not line.placed.is_empty() or not line.hand.is_empty()
	_change_hint.visible = line.hand.size() > 1 or line.focus_cells().any(func(cell): return line.machine_at(cell).get("dial", false) or line.is_gate_with_choice(cell))
	_change_hint.caption = "trocam" if line.hand.size() > 1 else "mudam"
	_change_hint.position = CHANGE_HINT_PLACE if _choose_hint.visible else FIRST_HINT_PLACE
	_restart_hint.visible = line.has_started() and mode in ["run", "result"] and stage_kind != "watch"
	var can_pull := mode in ["edit", "run"]
	_lever.show_lever(button_text, "passo" if can_pull else "", "tudo" if can_pull else "")
	queue_redraw()


func show_pulled() -> void:
	_lever.show_pulled()


func tray_texts() -> PackedStringArray:
	return PackedStringArray([_hand.hand_text()]) + _trail.trail_texts()


func _draw() -> void:
	for place in [HAND_RECT, MIDDLE_RECT, LEVER_RECT]:
		draw_style_box(GameTheme.flat_box(TRAY_COLOR, 12, 0, 0), place)
	if _how_to.visible:
		draw_string(get_theme_default_font(), MIDDLE_RECT.position + Vector2(14, 21), "Como fazer", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, GameTheme.GOLD)
