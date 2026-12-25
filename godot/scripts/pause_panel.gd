extends CanvasLayer
## Pausa (Esc na casa): mostra o nome da aluna, o título dela e a roupa do espelho, e dá acesso aos
## ajustes dos pais. Assim nada disso ocupa a tela enquanto ela anda. Mostra também a versão do
## jogo e, quando o GitHub tem uma mais nova, o botão de atualizar. "Som" passa por alto, baixo e
## desligado. "Sair do jogo" fecha o jogo (tudo já fica gravado no banco na hora em que ela faz).

signal pause_closed
signal parent_settings_requested
signal update_requested

const GameTheme = preload("res://scripts/game_theme.gd")
const PlayerLooks = preload("res://scripts/player_looks.gd")
const ScreenSettings = preload("res://scripts/screen_settings.gd")
const KeyHint = preload("res://scripts/key_hint.gd")

var is_pause_open := false

var _root: Control
var _name_label: Label
var _title_label: Label
var _look_label: Label
var _version_label: Label
var _update_button: Button
var _fullscreen_button: Button
var _sound_button: Button
var _quit_button: Button
## Onde a escolha da tela cheia fica guardada (o teste da casa usa outro arquivo).
var screen_settings_path := ScreenSettings.SETTINGS_PATH


func _ready() -> void:
	layer = 12
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim_backdrop := ColorRect.new()
	dim_backdrop.color = Color(0, 0, 0, 0.6)
	_root.add_child(dim_backdrop)
	dim_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center_box := CenterContainer.new()
	_root.add_child(center_box)
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_box.add_child(build_pause_card())
	_root.visible = false


func build_pause_card() -> PanelContainer:
	var card := PanelContainer.new()
	var card_style := GameTheme.flat_box(GameTheme.PAPER, 14, 44, 30)
	card_style.set_border_width_all(10)
	card_style.border_color = GameTheme.WOOD
	card.add_theme_stylebox_override("panel", card_style)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(380, 0)
	column.add_theme_constant_override("separation", 10)
	card.add_child(column)
	column.add_child(pause_label("Pausa", 18, GameTheme.FOCUS_BROWN))
	_name_label = pause_label("", 34, GameTheme.WOOD_DARK)
	_title_label = pause_label("", 20, GameTheme.FOCUS_BROWN)
	_look_label = pause_label("", 18, GameTheme.BODY_COLOR)
	for label in [_name_label, _title_label, _look_label]:
		column.add_child(label)
	column.add_child(HSeparator.new())
	var resume_button := Button.new()
	resume_button.text = "Continuar"
	resume_button.theme_type_variation = "PrimaryButton"
	resume_button.pressed.connect(close_pause)
	column.add_child(resume_button)
	var settings_button := Button.new()
	settings_button.text = "Ajustes dos pais"
	settings_button.pressed.connect(open_parent_settings)
	column.add_child(settings_button)
	_fullscreen_button = Button.new()
	_fullscreen_button.pressed.connect(toggle_fullscreen)
	column.add_child(_fullscreen_button)
	_sound_button = Button.new()
	_sound_button.pressed.connect(func(): show_sound_level(GameSound.next_sound_level(screen_settings_path)))
	column.add_child(_sound_button)
	_update_button = Button.new()
	_update_button.pressed.connect(request_update)
	column.add_child(_update_button)
	_quit_button = Button.new()
	_quit_button.text = "Sair do jogo"
	_quit_button.pressed.connect(quit_game)
	column.add_child(_quit_button)
	_version_label = pause_label("", 18, GameTheme.PLACEHOLDER)
	column.add_child(_version_label)
	var hints := KeyHint.make_row([KeyHint.make(["Esc"], "voltar ao jogo", close_pause)])
	hints.alignment = FlowContainer.ALIGNMENT_CENTER
	column.add_child(hints)
	return card


func show_sound_level(level: String) -> void:
	_sound_button.text = "Som: %s" % level


static func pause_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


## `new_version` vazio esconde o botão de atualizar; com uma versão, ele aparece.
func open_pause(state: Dictionary, new_version := "") -> void:
	_version_label.text = "Versão do jogo: %s" % (SchoolCore.core.game_version() if SchoolCore.is_core_open() else "?")
	_update_button.text = "Atualizar para a versão %s" % new_version
	_update_button.visible = new_version != ""
	show_fullscreen_choice()
	show_sound_level(GameSound.sound_level)
	show_student(state)


## O botão segue a escolha guardada (a janela obedece a ela; num teste sem tela a janela não muda).
func show_fullscreen_choice() -> void:
	_fullscreen_button.text = "Sair da tela cheia" if ScreenSettings.saved_fullscreen(screen_settings_path) else "Tela cheia"


func toggle_fullscreen() -> void:
	ScreenSettings.set_fullscreen(not ScreenSettings.saved_fullscreen(screen_settings_path), screen_settings_path)
	show_fullscreen_choice()


func show_student(state: Dictionary) -> void:
	var student: Dictionary = state.get("student", {})
	var look: String = student.get("playerLook", PlayerLooks.DEFAULT_LOOK)
	if not PlayerLooks.is_known_look(look):
		look = PlayerLooks.DEFAULT_LOOK
	_name_label.text = student.get("name", "Exploradora")
	_title_label.text = student.get("title", "")
	_look_label.text = "Roupa do espelho: %s" % PlayerLooks.LOOKS[look]["name"]
	_root.visible = true
	is_pause_open = true


## Os textos da pausa, para o teste da casa.
func pause_texts() -> PackedStringArray:
	return PackedStringArray([_name_label.text, _title_label.text, _look_label.text, _fullscreen_button.text, _sound_button.text, _quit_button.text, _version_label.text, _update_button.text if _update_button.visible else ""])


func close_pause() -> void:
	_root.visible = false
	is_pause_open = false
	pause_closed.emit()


func quit_game() -> void:
	get_tree().quit()


func request_update() -> void:
	_root.visible = false
	is_pause_open = false
	update_requested.emit()


func open_parent_settings() -> void:
	_root.visible = false
	is_pause_open = false
	parent_settings_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not is_pause_open or not event is InputEventKey or not event.pressed:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept"):
		close_pause()
		get_viewport().set_input_as_handled()
