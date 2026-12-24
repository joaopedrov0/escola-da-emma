extends CanvasLayer
## A mesa de máquinas aberta: o bilhete da Emma, o pedido do Diego, o tampo com a esteira
## (`machine_table_surface.gd`) e, embaixo, a máquina dela, os passos que a pizza já deu e a alavanca.
## Setas escolhem o lugar, E põe ou tira a máquina, Espaço ou Enter puxam a alavanca, R recomeça e Esc
## sai; com o mouse, é clicar no lugar ou nos botões. Errar não custa nada: a pizza mostra o que
## aconteceu e a mesa volta com as máquinas onde ela deixou.

signal table_closed
## A pizza saiu certa e ela a levou para o Diego.
signal order_delivered

const GameTheme = preload("res://scripts/game_theme.gd")
const PizzaLine = preload("res://scripts/pizza_line.gd")
const TableSurface = preload("res://scripts/machine_table_surface.gd")
const TableTexts = preload("res://scripts/machine_table_papers.gd")
const StepTrail = preload("res://scripts/machine_table_trail.gd")
const KeyHint = preload("res://scripts/key_hint.gd")
const CARD_SIZE := Vector2(1200, 690)
const TRAY_COLOR := Color("24160b")
const HINT_COLOR := Color("d9c3a0")
## Ícone das máquinas feitas de mais de um desenho.
const WHOLE_MACHINES := {"press": preload("res://art/pizzaria/maquina-prensa-inteira.png")}
const LEVER_UP := preload("res://art/pizzaria/alavanca.png")
const LEVER_DOWN := preload("res://art/pizzaria/alavanca-puxada.png")

var is_table_open := false
var line: PizzaLine

var _root: Control
var _card: Control
var _surface: TableSurface
var _papers: TableTexts
var _trail: StepTrail
var _title_label: Label
var _machine_button: Button
var _machine_label: Label
var _restart_button: Button
var _how_to: Control
var _lever_picture: TextureRect
var _lever_button: Button
var _lever_hint: KeyHint


func _ready() -> void:
	layer = 11
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim_backdrop := ColorRect.new()
	dim_backdrop.color = Color(0, 0, 0, 0.55)
	_root.add_child(dim_backdrop)
	dim_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center_box := CenterContainer.new()
	_root.add_child(center_box)
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_box.add_child(build_table_card())
	_root.visible = false


func build_table_card() -> Control:
	_card = Control.new()
	_card.custom_minimum_size = CARD_SIZE
	var frame := Panel.new()
	var frame_style := GameTheme.flat_box(GameTheme.WOOD, 18, 0, 0)
	frame_style.set_border_width_all(4)
	frame_style.border_color = GameTheme.GOLD_SHADOW
	frame.add_theme_stylebox_override("panel", frame_style)
	place_on_card(frame, Rect2(Vector2.ZERO, CARD_SIZE))
	_title_label = add_card_label(_card, "", Vector2(24, 10), 26, GameTheme.CREAM)
	var esc_label := add_card_label(_card, "Esc sai da mesa", Vector2(976, 20), 15, HINT_COLOR)
	esc_label.size.x = 200
	esc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_papers = TableTexts.new()
	place_on_card(_papers, Rect2(24, 60, 1160, 136))
	_surface = TableSurface.new()
	place_on_card(_surface, Rect2(Vector2(18, 203), TableSurface.SURFACE_SIZE))
	_surface.slot_clicked.connect(use_slot)
	_surface.slot_hovered.connect(select_slot)
	build_machine_tray(add_tray(Rect2(18, 555, 300, 118), "Máquinas"))
	build_steps_tray(add_tray(Rect2(332, 555, 430, 118), ""))
	build_lever_tray(add_tray(Rect2(776, 555, 406, 118), ""))
	return _card


func place_on_card(part: Control, place: Rect2) -> void:
	part.position = place.position
	part.size = place.size
	_card.add_child(part)


static func add_card_label(parent: Control, text: String, at: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func add_tray(place: Rect2, tray_title: String) -> Panel:
	var tray := Panel.new()
	tray.add_theme_stylebox_override("panel", GameTheme.flat_box(TRAY_COLOR, 12, 0, 0))
	place_on_card(tray, place)
	add_card_label(tray, tray_title, Vector2(14, 3), 15, GameTheme.GOLD)
	return tray


## A máquina desta fase: na mão dela ou já na mesa, e o botão de recomeçar com a esteira andando.
func build_machine_tray(tray: Panel) -> void:
	_machine_button = Button.new()
	_machine_button.focus_mode = Control.FOCUS_NONE
	_machine_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_machine_button.expand_icon = true
	_machine_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_machine_button.position = Vector2(14, 28)
	_machine_button.size = Vector2(84, 82)
	_machine_button.tooltip_text = "Pôr ou tirar no lugar escolhido"
	_machine_button.pressed.connect(func(): use_slot(_surface.selected_slot))
	tray.add_child(_machine_button)
	_machine_label = add_card_label(tray, "", Vector2(112, 28), 18, GameTheme.CREAM)
	_restart_button = build_table_button("Recomeçar (R)", restart_line, false, 15)
	_restart_button.position = Vector2(110, 72)
	tray.add_child(_restart_button)


func build_steps_tray(tray: Panel) -> void:
	_how_to = Control.new()
	_how_to.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_card_label(_how_to, "Como fazer", Vector2(14, 3), 15, GameTheme.GOLD)
	var move_hint := KeyHint.new(["left", "right"], "escolhem o lugar da máquina")
	move_hint.position = Vector2(16, 32)
	_how_to.add_child(move_hint)
	var place_hint := KeyHint.new(["E"], "coloca ou tira a máquina")
	place_hint.position = Vector2(16, 75)
	_how_to.add_child(place_hint)
	tray.add_child(_how_to)
	_trail = StepTrail.new()
	_trail.size = tray.size
	tray.add_child(_trail)


func build_lever_tray(tray: Panel) -> void:
	_lever_picture = TextureRect.new()
	_lever_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_lever_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lever_picture.position = Vector2(12, 8)
	_lever_picture.size = Vector2(78, 102)
	tray.add_child(_lever_picture)
	_lever_button = build_table_button("Puxar a alavanca", press_main_button, true, 20)
	_lever_button.position = Vector2(110, 18)
	_lever_button.custom_minimum_size = Vector2(280, 46)
	tray.add_child(_lever_button)
	_lever_hint = KeyHint.new(["Espaço"], "")
	_lever_hint.position = Vector2(112, 76)
	tray.add_child(_lever_hint)


func build_table_button(text: String, action: Callable, is_primary: bool, font_size: int) -> Button:
	var table_button := Button.new()
	table_button.text = text
	table_button.focus_mode = Control.FOCUS_NONE
	if is_primary:
		table_button.theme_type_variation = "PrimaryButton"
	table_button.add_theme_font_size_override("font_size", font_size)
	table_button.pressed.connect(action)
	return table_button


func open_machine_table(level: Dictionary, completed_levels: Array) -> void:
	line = PizzaLine.new(level)
	_title_label.text = level["title"] + ("  ·  já feita" if level["id"] in completed_levels else "")
	_papers.show_order(level["order"], SchoolCore.school_state)
	_surface.stop_animation()
	_surface.selected_slot = line.slot_columns()[0]
	_root.visible = true
	is_table_open = true
	refresh_table()


## Põe na tela o que a linha tem agora (sem animação).
func refresh_table() -> void:
	_surface.show_line(line)
	_papers.show_note(line.level["notes"][line.note_key()], note_expression())
	refresh_trays()


func note_expression() -> String:
	return {"right": "comemorando", "splashed": "surpresa", "ball": "investigadora"}.get(line.note_key(), "curiosa")


func refresh_trays() -> void:
	var machine: String = line.level["hand"][0]
	var in_hand := not line.hand.is_empty()
	_machine_button.icon = WHOLE_MACHINES.get(machine, TableSurface.PICTURES[machine])
	_machine_button.modulate.a = 1.0 if in_hand else 0.45
	_machine_button.disabled = line.has_started()
	_machine_label.text = PizzaLine.MACHINE_NAMES[machine]
	if not line.has_started():
		_machine_label.text += "\nna sua mão" if in_hand else "\nna mesa"
	_restart_button.visible = line.has_started()
	_how_to.visible = not line.has_started()
	_trail.visible = line.has_started()
	_trail.show_steps(line)
	_lever_picture.texture = LEVER_UP
	_lever_button.text = "Puxar a alavanca"
	_lever_hint.caption = "um passo por vez"
	if line.is_finished():
		_lever_button.text = "Levar para o Diego" if line.is_order_right() else "Tentar de novo"
		_lever_hint.caption = "" if line.is_order_right() else "massa nova na esteira"


func select_slot(column: int) -> void:
	if line.has_started() or _surface.selected_slot == column:
		return
	_surface.selected_slot = column
	_surface.queue_redraw()


func select_next_slot(direction: int) -> void:
	var slots := line.slot_columns()
	select_slot(slots[wrapi(slots.find(_surface.selected_slot) + direction, 0, slots.size())])


func use_slot(column: int) -> void:
	select_slot(column)
	if line.toggle_slot(column):
		GameSound.play_sound("book_place" if line.placed.has(column) else "paper_rub")
		refresh_table()


## O botão dourado: puxa a alavanca ou, com a pizza entregue, leva para o Diego ou tenta de novo.
func press_main_button() -> void:
	if _surface.is_animating():
		return
	if not line.is_finished():
		pull_lever()
	elif line.is_order_right():
		deliver_order()
	else:
		restart_line()


## Um passo da linha. A fase certa fica guardada já no último puxão, mesmo que ela saia com Esc antes de
## a pizza chegar ou sem levá-la para o Diego.
func pull_lever() -> void:
	var step := line.pull_lever()
	if line.is_order_right():
		save_completed_level()
	GameSound.play_sound("book_slide")
	refresh_trays()
	_lever_picture.texture = LEVER_DOWN
	_lever_button.disabled = true
	_surface.animate_step(step, finish_lever_pull)


## A pizza parou: a alavanca volta e, no fim da esteira, a Emma comenta.
func finish_lever_pull() -> void:
	_lever_button.disabled = false
	GameSound.play_sound("paper_fold")
	refresh_table()


func save_completed_level() -> void:
	var write_error: String = SchoolCore.core.complete_pizzeria_level(line.level["id"])
	if write_error != "":
		push_warning("fase da pizzaria não gravada: " + write_error)
	SchoolCore.reload_school_state()


func restart_line() -> void:
	if not line.has_started():
		return
	_surface.stop_animation()
	_lever_button.disabled = false
	line.restart_line()
	GameSound.play_sound("paper_rub")
	refresh_table()


func deliver_order() -> void:
	close_machine_table()
	order_delivered.emit()


## Termina a animação do passo na hora (teste automático).
func finish_step_animation() -> void:
	_surface.finish_animation()


## O que a mesa mostra agora (para o teste da casa).
func table_texts() -> PackedStringArray:
	return PackedStringArray([_title_label.text, _papers.note_text(), _lever_button.text]) + _trail.trail_texts()


func close_machine_table() -> void:
	_surface.stop_animation()
	_lever_button.disabled = false
	_root.visible = false
	is_table_open = false
	table_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not is_table_open or not event is InputEventKey or not event.pressed:
		return
	if event.is_action_pressed("ui_cancel"):
		close_machine_table()
	elif event.is_action_pressed("ui_accept"):
		press_main_button()
	elif event.is_action_pressed("interact"):
		use_slot(_surface.selected_slot)
	elif event.is_action_pressed("move_left") or event.is_action_pressed("move_right"):
		select_next_slot(-1 if event.is_action_pressed("move_left") else 1)
	elif event.physical_keycode == KEY_R and not event.echo:
		restart_line()
	else:
		return
	get_viewport().set_input_as_handled()
