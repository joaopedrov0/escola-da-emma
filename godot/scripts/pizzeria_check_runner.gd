extends RefCounted
## A parte da pizzaria no teste da casa (`-- --house-check`): a porta da frente fechada, à espera da
## carta e aberta; a mesa com a prensa no lugar errado, esquecida e no lugar certo; a fase guardada e a
## conversa no balcão. Usa as teclas de verdade na mesa. Devolve as etapas para `house_check_runner.gd`.

const PizzaLine = preload("res://scripts/pizza_line.gd")
const PizzeriaLevels = preload("res://scripts/pizzeria_levels.gd")
const TableSurface = preload("res://scripts/machine_table_surface.gd")
const REPORTS_FOR_INVITATION := 3

var _steps: Array = []


## Cada etapa é `[passou, nome, detalhe]`.
func run_pizzeria_check(house: Node) -> Array:
	var visit = house.pizzeria_visit()
	_check_front_door(house, visit)
	house._emma.position = visit.ARRIVAL_TILE * visit.TILE
	_check_wrong_lines(house, visit)
	_check_right_line(house, visit)
	_check_every_pizza_has_picture()
	return _steps


func _check_front_door(house: Node, visit) -> void:
	visit.refresh_pizzeria_signs()
	var closed: bool = visit.front_door().thought_text == visit.THOUGHT_NOT_INVITED and not visit.front_door().is_usable()
	var own_reports := 0
	while not visit.pizzeria_state().get("invited", false) and own_reports < REPORTS_FOR_INVITATION:
		own_reports += 1
		SchoolCore.core.create_report(JSON.stringify({"discoveryText": "Descoberta %d" % own_reports, "missionTitle": "Pizzaria"}))
		SchoolCore.reload_school_state()
	var waiting: bool = visit.front_door().thought_text == visit.THOUGHT_LETTER_WAITING
	var invitation_id: String = visit.pizzeria_state().get("invitationLetterId", "")
	var mailbox = house.mailbox_panel()
	mailbox.mark_letter_read(invitation_id)
	visit.refresh_pizzeria_signs()
	var opened: bool = visit.front_door().is_usable()
	house.open_house_object_closeup(visit.front_door())
	_steps.append([closed and waiting and opened and visit.is_visiting, "porta da frente e convite do Diego",
		"fechada %s, carta à espera %s, aberta %s, na pizzaria %s" % [closed, waiting, opened, visit.is_visiting]])


func _check_wrong_lines(house: Node, visit) -> void:
	visit.open_machine_table()
	var table = visit.machine_table()
	var forgotten := _play_line(table)
	_press_key(table, KEY_R)
	_press_key(table, KEY_RIGHT)
	_press_key(table, KEY_E)
	var splashed := _play_line(table)
	var still_open: bool = visit.completed_levels().is_empty()
	_steps.append([forgotten == "ball" and splashed == "splashed" and still_open, "pizza errada mostra o que aconteceu",
		"sem prensa: %s, prensa depois do molho: %s, fase aberta %s" % [forgotten, splashed, still_open]])
	_press_key(table, KEY_SPACE)
	_press_key(table, KEY_ESCAPE)
	_steps.append([not visit.is_table_open() and house._emma.can_walk, "Esc sai da mesa de máquinas", "ela volta a andar"])


func _check_right_line(house: Node, visit) -> void:
	visit.open_machine_table()
	var table = visit.machine_table()
	_press_key(table, KEY_E)
	var note := _play_line(table)
	var saved: bool = PizzeriaLevels.LEVELS[0]["id"] in visit.completed_levels()
	_press_key(table, KEY_SPACE)
	var talking: bool = house.mission_scene_panel().is_scene_open and not visit.is_table_open()
	house.mission_scene_panel().close_mission_scene()
	visit.leave_pizzeria()
	_steps.append([note == "right" and saved and talking and not visit.is_visiting and house._emma.can_walk, "pizza certa guarda a fase",
		"bilhete %s, guardada %s, conversa com o Diego %s" % [note, saved, talking]])


## Todo estado que as máquinas conseguem fazer tem desenho.
func _check_every_pizza_has_picture() -> void:
	var states: Array = [PizzaLine.FRESH_DOUGH]
	for state in states:
		for machine in ["press", "sauce", "oven"]:
			var after := PizzaLine.pizza_after_machine(machine, state)
			if not after in states:
				states.append(after)
	var missing := states.filter(func(state): return not TableSurface.PIZZA_PICTURES.has(PizzaLine.pizza_picture_name(state)))
	_steps.append([missing.is_empty(), "todo estado da pizza tem desenho", "%d estados, faltando %s" % [states.size(), str(missing)]])


## Puxa a alavanca até a entrega e devolve qual bilhete da Emma ficou.
func _play_line(table) -> String:
	for _pull in table.line.level["cells"].size():
		if table.line.is_finished():
			break
		_press_key(table, KEY_SPACE)
		table.finish_step_animation()
	return table.line.note_key()


func _press_key(table, key: Key) -> void:
	var key_event := InputEventKey.new()
	key_event.keycode = key
	key_event.physical_keycode = key
	key_event.pressed = true
	table._unhandled_input(key_event)
