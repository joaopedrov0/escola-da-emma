extends Control
## A parte de baixo da oficina: as teclas (desenhadas e clicáveis) à esquerda e, à direita, quantos
## blocos ela usou e o botão principal.

signal put_requested
signal take_requested
signal turn_requested
signal empty_requested
signal training_requested
signal new_drawing_requested
signal main_requested

const GameTheme = preload("res://scripts/game_theme.gd")
const KeyHint = preload("res://scripts/key_hint.gd")
const WorkshopPuzzles = preload("res://scripts/workshop_puzzles.gd")
const TRAY_COLOR := Color("24160b")
const KEYS_TRAY := Rect2(0, 0, 720, 118)
const MAIN_TRAY := Rect2(736, 0, 416, 118)
const HINT_GAP := 8.0

var _arrows_hint: Button
var _put_hint: Button
var _take_hint: Button
var _turn_hint: Button
var _empty_hint: Button
var _training_hint: Button
var _new_drawing_hint: Button
var _count_label: Label
var _main_button: Button


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var keys_tray := add_tray(KEYS_TRAY)
	_arrows_hint = add_hint(keys_tray, ["←", "→", "↑", "↓"], "escolher o lugar", Callable())
	_put_hint = add_hint(keys_tray, ["E"], "pôr", func(): put_requested.emit())
	_take_hint = add_hint(keys_tray, ["Q"], "tirar", func(): take_requested.emit())
	_turn_hint = add_hint(keys_tray, ["G"], "girar a mesa", func(): turn_requested.emit())
	_empty_hint = add_hint(keys_tray, ["R"], "trazer de volta", func(): empty_requested.emit())
	_training_hint = add_hint(keys_tray, ["T"], "treino", func(): training_requested.emit())
	_new_drawing_hint = add_hint(keys_tray, ["N"], "pular", func(): new_drawing_requested.emit())
	build_main_tray(add_tray(MAIN_TRAY))


func add_tray(place: Rect2) -> Panel:
	var tray := Panel.new()
	tray.add_theme_stylebox_override("panel", GameTheme.flat_box(TRAY_COLOR, 12, 0, 0))
	tray.position = place.position
	tray.size = place.size
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tray)
	return tray


func add_hint(tray: Panel, keys: Array, caption: String, action: Callable) -> Button:
	var hint := KeyHint.make(keys, caption, action)
	hint.inline = true
	tray.add_child(hint)
	return hint


func build_main_tray(tray: Panel) -> void:
	_count_label = Label.new()
	_count_label.position = Vector2(18, 8)
	_count_label.add_theme_color_override("font_color", GameTheme.CREAM)
	tray.add_child(_count_label)
	_main_button = Button.new()
	_main_button.focus_mode = Control.FOCUS_NONE
	_main_button.theme_type_variation = "PrimaryButton"
	_main_button.add_theme_font_size_override("font_size", 20)
	_main_button.position = Vector2(16, 48)
	_main_button.size = Vector2(278, 50)
	_main_button.pressed.connect(func(): main_requested.emit())
	tray.add_child(_main_button)
	var space_hint := add_hint(tray, ["Espaço"], "", func(): main_requested.emit())
	space_hint.plain = true
	place_hint(space_hint, Vector2(304, 56), true)


## A placa se ajusta ao texto de agora.
func place_hint(hint: Button, at: Vector2, is_shown: bool) -> float:
	hint.visible = is_shown
	hint.custom_minimum_size = hint.hint_size()
	hint.reset_size()
	hint.position = at
	return at.x + hint.size.x + HINT_GAP if is_shown else at.x


func show_stage(session, is_busy: bool) -> void:
	var next_x := HINT_GAP
	for hint in [_arrows_hint, _put_hint, _take_hint, _new_drawing_hint]:
		next_x = place_hint(hint, Vector2(next_x, 9), hint != _new_drawing_hint or session.is_training)
	_empty_hint.caption = "trazer de volta" if session.can_restore() else "esvaziar a mesa"
	_training_hint.caption = "desenhos guiados" if session.is_training else "treino"
	next_x = HINT_GAP
	for hint in [_turn_hint, _empty_hint, _training_hint]:
		next_x = place_hint(hint, Vector2(next_x, 63), true)
	_count_label.text = count_text(session)
	_main_button.text = "Conferindo..." if is_busy else main_action(session)


func main_action(session) -> String:
	if session.stage != "right":
		return "Conferir"
	return "Ir para o treino" if not session.is_training and session.is_last_puzzle() else "Próximo desenho"


## Onde cada linha de teclas acaba (para o teste da oficina).
func hints_end() -> float:
	return find_children("*", "Button", true, false).filter(func(hint): return hint.visible and hint.has_method("hint_text") and hint.get_parent() == _arrows_hint.get_parent()) \
		.reduce(func(end, hint): return maxf(end, hint.position.x + hint.size.x), 0.0)


func count_text(session) -> String:
	var count: int = session.build().block_count()
	var limit := WorkshopPuzzles.block_limit(session.puzzle())
	return "Blocos na mesa: %d" % count + (" (use até %d)" % limit if limit > 0 else "")


func main_text() -> String:
	return _main_button.text
