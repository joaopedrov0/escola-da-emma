extends CanvasLayer
## Aviso de versão nova do jogo: um bilhete no canto de cima da casa e, num clique, a pergunta
## "Atualizar o jogo?", com a barra de download e o que acontece se der errado. Quem faz o trabalho
## é `game_update.gd`; aqui só ficam as telas.

signal notice_closed

const GameTheme = preload("res://scripts/game_theme.gd")

var is_dialog_open := false

var _updater
var _banner: PanelContainer
var _banner_version: Label
var _dialog_root: Control
var _dialog_title: Label
var _dialog_text: Label
var _progress: ProgressBar
var _confirm_button: Button
var _later_button: Button


func _ready() -> void:
	layer = 9
	_banner = build_banner()
	add_child(_banner)
	_banner.visible = false
	_dialog_root = build_dialog()
	add_child(_dialog_root)
	_dialog_root.visible = false


func watch_updater(updater) -> void:
	_updater = updater
	updater.update_available.connect(show_banner)
	updater.download_progress.connect(func(fraction): _progress.value = fraction * 100.0)
	updater.update_failed.connect(show_failure)
	updater.update_installed.connect(func(): show_step("Pronto! Abrindo a versão nova...", false))


func build_banner() -> PanelContainer:
	var banner := PanelContainer.new()
	var style := GameTheme.flat_box(GameTheme.PAPER, 10, 16, 10)
	style.set_border_width_all(3)
	style.border_color = GameTheme.GOLD
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 6
	banner.add_theme_stylebox_override("panel", style)
	banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	banner.offset_left = -330
	banner.offset_right = -16
	banner.offset_top = 16
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	banner.add_child(row)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_child(notice_label("Versão nova do jogo!", 18, GameTheme.WOOD_DARK))
	_banner_version = notice_label("", 14, GameTheme.FOCUS_BROWN)
	texts.add_child(_banner_version)
	row.add_child(texts)
	var open_button := Button.new()
	open_button.text = "Atualizar"
	open_button.theme_type_variation = "PrimaryButton"
	open_button.pressed.connect(open_update_dialog)
	row.add_child(open_button)
	return banner


func build_dialog() -> Control:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var card := PanelContainer.new()
	var style := GameTheme.flat_box(GameTheme.PAPER, 14, 40, 28)
	style.set_border_width_all(10)
	style.border_color = GameTheme.WOOD
	card.add_theme_stylebox_override("panel", style)
	center.add_child(card)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(460, 0)
	column.add_theme_constant_override("separation", 14)
	card.add_child(column)
	_dialog_title = notice_label("Atualizar o jogo?", 28, GameTheme.WOOD_DARK)
	_dialog_text = notice_label("", 18, GameTheme.BODY_COLOR)
	_progress = ProgressBar.new()
	_progress.custom_minimum_size = Vector2(0, 26)
	for part in [_dialog_title, _dialog_text, _progress, build_dialog_buttons()]:
		column.add_child(part)
	return root


func build_dialog_buttons() -> HBoxContainer:
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 10)
	_later_button = Button.new()
	_later_button.pressed.connect(close_update_dialog)
	_confirm_button = Button.new()
	_confirm_button.text = "Atualizar agora"
	_confirm_button.theme_type_variation = "PrimaryButton"
	_confirm_button.pressed.connect(confirm_update)
	buttons.add_child(_later_button)
	buttons.add_child(_confirm_button)
	return buttons


static func notice_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func show_banner(info: Dictionary) -> void:
	_banner_version.text = "Versão %s chegou" % info.get("version", "")
	_banner.visible = true


func has_update() -> bool:
	return _updater != null and not _updater.available.is_empty()


func available_version() -> String:
	return str(_updater.available.get("version", "")) if has_update() else ""


func open_update_dialog() -> void:
	if not has_update():
		return
	_dialog_title.text = "Atualizar o jogo?"
	_dialog_text.text = ("O jogo vai baixar a versão %s, fechar e abrir de novo sozinho. Suas cartas, relatórios, "
		+ "medalhas e o pareamento continuam guardados.") % available_version()
	_progress.visible = false
	_confirm_button.visible = true
	_later_button.text = "Depois"
	_later_button.visible = true
	_dialog_root.visible = true
	is_dialog_open = true


func confirm_update() -> void:
	show_step("Baixando a versão %s..." % available_version(), true)
	_updater.start_update()


func show_step(text: String, with_progress: bool) -> void:
	_dialog_title.text = "Atualizando o jogo"
	_dialog_text.text = text
	_progress.visible = with_progress
	_progress.value = 0
	_confirm_button.visible = false
	_later_button.visible = false


func show_failure(message: String) -> void:
	_dialog_title.text = "Não deu para atualizar"
	_dialog_text.text = message
	_progress.visible = false
	_confirm_button.visible = false
	_later_button.text = "Fechar"
	_later_button.visible = true


## Os textos que estão na tela (para o teste da casa e as fotos).
func notice_texts() -> PackedStringArray:
	return PackedStringArray([_banner_version.text if _banner.visible else "", _dialog_title.text if is_dialog_open else "", _dialog_text.text if is_dialog_open else ""])


func close_update_dialog() -> void:
	if _updater != null and _updater.is_downloading:
		return
	_dialog_root.visible = false
	is_dialog_open = false
	notice_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if is_dialog_open and event.is_action_pressed("ui_cancel"):
		close_update_dialog()
		get_viewport().set_input_as_handled()
