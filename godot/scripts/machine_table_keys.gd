extends Node
## As teclas da mesa de máquinas (`machine_table_panel.gd`). Os mesmos gestos existem com o mouse.

var _table: CanvasLayer


func _init(table: CanvasLayer) -> void:
	_table = table


func _unhandled_input(event: InputEvent) -> void:
	if _table.is_table_open and event is InputEventKey and event.pressed and press_table_key(event):
		get_viewport().set_input_as_handled()


## Faz o gesto da tecla. Devolve falso quando a mesa não usa a tecla.
func press_table_key(event: InputEventKey) -> bool:
	var key: Key = event.physical_keycode
	if event.is_action_pressed("ui_cancel"):
		_table.close_machine_table()
	elif event.is_action_pressed("ui_accept"):
		if key == KEY_SPACE:
			_table.press_main_button()
		else:
			_table.run_all()
	elif event.is_action_pressed("interact"):
		_table.press_use_key()
	elif event.is_action_pressed("move_left") or event.is_action_pressed("move_right"):
		_table.press_side_key(-1 if event.is_action_pressed("move_left") else 1)
	elif event.is_action_pressed("move_up") or event.is_action_pressed("move_down"):
		_table.change_number(1 if event.is_action_pressed("move_up") else -1)
	elif key >= KEY_1 and key <= KEY_9 and not event.echo:
		_table.open_chapter(key - KEY_1)
	elif key == KEY_R and not event.echo:
		_table.restart_line()
	else:
		return false
	return true
