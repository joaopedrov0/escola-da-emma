extends Control
## A bandeja da alavanca: a alavanca desenhada, o botão dourado (que muda conforme o momento) e as
## teclas dele. Espaço faz um passo; Enter liga a linha toda.

signal main_pressed
signal run_all_pressed

const KeyHint = preload("res://scripts/key_hint.gd")
const LEVER_UP := preload("res://art/pizzaria/alavanca.png")
const LEVER_DOWN := preload("res://art/pizzaria/alavanca-puxada.png")
const HINTS_LEFT := 96.0

var _lever_picture: TextureRect
var _main_button: Button
var _step_hint: Button
var _run_all_hint: Button


func _init() -> void:
	_lever_picture = TextureRect.new()
	_lever_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_lever_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lever_picture.position = Vector2(12, 8)
	_lever_picture.size = Vector2(78, 102)
	_lever_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lever_picture)
	_main_button = Button.new()
	_main_button.focus_mode = Control.FOCUS_NONE
	_main_button.theme_type_variation = "PrimaryButton"
	_main_button.add_theme_font_size_override("font_size", 20)
	_main_button.position = Vector2(HINTS_LEFT, 16)
	_main_button.custom_minimum_size = Vector2(292, 46)
	_main_button.pressed.connect(func(): main_pressed.emit())
	add_child(_main_button)
	_step_hint = add_lever_key("Espaço", func(): main_pressed.emit())
	_run_all_hint = add_lever_key("Enter", func(): run_all_pressed.emit())


func add_lever_key(key: String, action: Callable) -> Button:
	var hint := KeyHint.make([key], "", action)
	hint.inline = true
	hint.plain = true
	hint.position = Vector2(HINTS_LEFT, 74)
	add_child(hint)
	return hint


## `step_text` vai ao lado de Espaço; `run_all_text` vazio esconde a tecla Enter.
func show_lever(button_text: String, step_text: String, run_all_text: String) -> void:
	_lever_picture.texture = LEVER_UP
	_main_button.text = button_text
	_main_button.disabled = false
	_step_hint.caption = step_text
	_run_all_hint.caption = run_all_text
	_run_all_hint.visible = run_all_text != ""
	_run_all_hint.position.x = HINTS_LEFT + _step_hint.hint_size().x + 4


func show_pulled() -> void:
	_lever_picture.texture = LEVER_DOWN
	_main_button.disabled = true


func button_text() -> String:
	return _main_button.text
