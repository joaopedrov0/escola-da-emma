extends CanvasLayer
## Ajustes dos pais no jogo, atrás do PIN de uma conta `pais` ou `admin`: nome e endereço deste
## computador, código de pareamento para o app dos pais, computadores pareados e sincronização.
## A aluna não tem login no jogo; só esta tela pede PIN.

signal settings_closed

const CloseupStyle = preload("res://scripts/object_closeup_panel.gd")
const ERROR_COLOR := Color("a12c2c")
const PAIRING_CODE_COLOR := Color("2f3e66")

var is_settings_open := false

var _settings_root: Control
var _pin_box: VBoxContainer
var _pin_input: LineEdit
var _pin_message: Label
var _settings_box: VBoxContainer
var _device_name_input: LineEdit
var _address_label: Label
var _pairing_label: Label
var _pairing_button: Button
var _peers_box: VBoxContainer
var _sync_label: Label
var _refresh_timer: Timer
var _shown_peer_ids := ""


func _ready() -> void:
	layer = 12
	_settings_root = Control.new()
	_settings_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_settings_root)
	_settings_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim_backdrop := ColorRect.new()
	dim_backdrop.color = Color(0, 0, 0, 0.55)
	_settings_root.add_child(dim_backdrop)
	dim_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center_box := CenterContainer.new()
	_settings_root.add_child(center_box)
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_box.add_child(build_settings_card())
	_refresh_timer = Timer.new()
	_refresh_timer.wait_time = 1.0
	_refresh_timer.timeout.connect(refresh_sync_overview)
	add_child(_refresh_timer)
	_settings_root.visible = false


func build_settings_card() -> PanelContainer:
	var settings_card := PanelContainer.new()
	settings_card.custom_minimum_size = Vector2(900, 560)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = CloseupStyle.PANEL_BACKGROUND_COLOR
	card_style.set_corner_radius_all(18)
	card_style.set_border_width_all(4)
	card_style.border_color = CloseupStyle.PANEL_BORDER_COLOR
	card_style.set_content_margin_all(26)
	settings_card.add_theme_stylebox_override("panel", card_style)
	var card_column := VBoxContainer.new()
	card_column.add_theme_constant_override("separation", 12)
	settings_card.add_child(card_column)
	card_column.add_child(build_settings_label("Ajustes dos pais", 30, CloseupStyle.TITLE_COLOR))
	_pin_box = build_pin_box()
	card_column.add_child(_pin_box)
	_settings_box = build_sync_box()
	card_column.add_child(_settings_box)
	var close_button := build_settings_button("Fechar", close_parent_settings)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	card_column.add_child(close_button)
	return settings_card


func build_pin_box() -> VBoxContainer:
	var pin_box := VBoxContainer.new()
	pin_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pin_box.add_child(build_settings_label("Digite o PIN de uma conta dos pais ou do administrador.", 20, CloseupStyle.BODY_COLOR))
	var pin_row := HBoxContainer.new()
	_pin_input = LineEdit.new()
	_pin_input.secret = true
	_pin_input.max_length = 12
	_pin_input.custom_minimum_size = Vector2(220, 0)
	_pin_input.add_theme_font_size_override("font_size", 24)
	_pin_input.text_submitted.connect(func(_text): submit_parent_pin(_pin_input.text))
	pin_row.add_child(_pin_input)
	pin_row.add_child(build_settings_button("Entrar", func(): submit_parent_pin(_pin_input.text)))
	pin_box.add_child(pin_row)
	_pin_message = build_settings_label("", 18, ERROR_COLOR)
	pin_box.add_child(_pin_message)
	return pin_box


func build_sync_box() -> VBoxContainer:
	var sync_box := VBoxContainer.new()
	sync_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sync_box.add_theme_constant_override("separation", 10)
	var name_row := HBoxContainer.new()
	name_row.add_child(build_settings_label("Nome deste computador:", 18, CloseupStyle.HEADING_COLOR))
	_device_name_input = LineEdit.new()
	_device_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_device_name_input.max_length = 40
	name_row.add_child(_device_name_input)
	name_row.add_child(build_settings_button("Renomear", rename_this_device))
	sync_box.add_child(name_row)
	_address_label = build_settings_label("", 18, CloseupStyle.BODY_COLOR)
	sync_box.add_child(_address_label)
	sync_box.add_child(build_pairing_row())
	sync_box.add_child(build_settings_label("Computadores pareados", 20, CloseupStyle.HEADING_COLOR))
	_peers_box = VBoxContainer.new()
	sync_box.add_child(_peers_box)
	var sync_row := HBoxContainer.new()
	sync_row.add_child(build_settings_button("Sincronizar agora", _on_sync_now_pressed))
	_sync_label = build_settings_label("", 18, CloseupStyle.BODY_COLOR)
	_sync_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sync_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sync_row.add_child(_sync_label)
	sync_box.add_child(sync_row)
	return sync_box


func build_pairing_row() -> HBoxContainer:
	var pairing_row := HBoxContainer.new()
	pairing_row.add_theme_constant_override("separation", 16)
	_pairing_button = build_settings_button("Mostrar código de pareamento", _on_pairing_button_pressed)
	_pairing_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pairing_row.add_child(_pairing_button)
	_pairing_label = build_settings_label("", 20, PAIRING_CODE_COLOR)
	_pairing_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pairing_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pairing_row.add_child(_pairing_label)
	return pairing_row


func build_settings_label(text: String, font_size: int, font_color: Color) -> Label:
	var settings_label := Label.new()
	settings_label.text = text
	settings_label.add_theme_font_size_override("font_size", font_size)
	settings_label.add_theme_color_override("font_color", font_color)
	return settings_label


func build_settings_button(text: String, action: Callable) -> Button:
	var settings_button := Button.new()
	settings_button.text = text
	settings_button.add_theme_font_size_override("font_size", 18)
	settings_button.pressed.connect(action)
	return settings_button


func open_parent_settings() -> void:
	_pin_input.text = ""
	_pin_message.text = "" if SchoolCore.is_core_open() else "O banco do jogo não abriu: %s" % SchoolCore.open_error
	_pin_box.visible = true
	_settings_box.visible = false
	_settings_root.visible = true
	is_settings_open = true
	_pin_input.grab_focus()


## Confere o PIN no núcleo. Devolve true se abriu os ajustes.
func submit_parent_pin(pin: String) -> bool:
	if not SchoolCore.is_core_open() or not SchoolCore.core.verify_parent_pin(pin):
		_pin_input.text = ""
		_pin_message.text = "PIN incorreto."
		return false
	_pin_box.visible = false
	_settings_box.visible = true
	_shown_peer_ids = "(nenhuma lista mostrada)"
	_device_name_input.text = ""
	refresh_sync_overview()
	_refresh_timer.start()
	return true


func read_sync_overview() -> Dictionary:
	var parsed = JSON.parse_string(SchoolCore.core.sync_overview_json())
	return parsed if parsed is Dictionary and not parsed.has("error") else {}


func refresh_sync_overview() -> void:
	var overview := read_sync_overview()
	if overview.is_empty():
		return
	if not _device_name_input.has_focus():
		_device_name_input.text = overview.get("deviceName", "")
	var other: Array = overview.get("otherAddresses", [])
	_address_label.text = "Endereço para o app dos pais: %s (porta %d)%s\n%s" % [
		_text_or(overview.get("primaryAddress"), "não encontrado"), int(overview.get("port", 0)),
		"  ·  outros: %s" % ", ".join(PackedStringArray(other)) if not other.is_empty() else "", overview.get("listener", "")]
	show_pairing_code(overview.get("pairing"))
	show_paired_peers(overview.get("peers", []))
	_sync_label.text = describe_last_sync(overview.get("lastOutcome"))


func show_pairing_code(pairing) -> void:
	if pairing is Dictionary:
		_pairing_label.text = "Código: %s  (vale mais %d s)\nNo app dos pais: Pais → Manutenção → Sincronização, digite o endereço acima e este código." % [pairing.get("code", ""), int(pairing.get("expiresInSeconds", 0))]
		_pairing_button.text = "Fechar o código"
	else:
		_pairing_label.text = ""
		_pairing_button.text = "Mostrar código de pareamento"


func show_paired_peers(peers: Array) -> void:
	var peer_ids := ",".join(PackedStringArray(peers.map(func(peer): return "%s=%s" % [peer.get("deviceId", ""), peer.get("deviceName", "")])))
	if peer_ids == _shown_peer_ids:
		return
	_shown_peer_ids = peer_ids
	for old_row in _peers_box.get_children():
		old_row.queue_free()
	if peers.is_empty():
		_peers_box.add_child(build_settings_label("Nenhum ainda. Mostre o código e pareie pelo app dos pais.", 18, CloseupStyle.HINT_COLOR))
	for peer in peers:
		var peer_row := HBoxContainer.new()
		var peer_text := "%s  ·  %s" % [peer.get("deviceName", "?"), _text_or(peer.get("lastAddress"), "endereço desconhecido")]
		peer_row.add_child(build_settings_label(peer_text, 18, CloseupStyle.BODY_COLOR))
		peer_row.add_child(build_settings_button("Esquecer", forget_paired_peer.bind(peer.get("deviceId", ""))))
		_peers_box.add_child(peer_row)


static func _text_or(value, fallback: String) -> String:
	return fallback if value == null or str(value) == "" else str(value)


static func describe_last_sync(outcome) -> String:
	if not outcome is Dictionary:
		return "Ainda não sincronizou nesta sessão."
	var parts := PackedStringArray()
	for peer_result in outcome.get("peers", []):
		parts.append("%s: %s" % [peer_result.get("deviceName", "?"), "ok" if peer_result.get("ok", false) else peer_result.get("message", "falhou")])
	return "Última sincronização (%s): %s" % [str(outcome.get("finishedAt", "")).substr(11, 5), ", ".join(parts) if not parts.is_empty() else "nenhum par"]


func _on_pairing_button_pressed() -> void:
	if read_sync_overview().get("pairing") is Dictionary:
		SchoolCore.core.close_pairing()
	else:
		SchoolCore.core.open_pairing()
	refresh_sync_overview()


func _on_sync_now_pressed() -> void:
	SchoolCore.core.sync_now()
	_sync_label.text = "Sincronizando…"


func rename_this_device() -> void:
	var rename_error: String = SchoolCore.core.rename_device(_device_name_input.text)
	_sync_label.text = rename_error if rename_error != "" else "Nome salvo."
	_device_name_input.release_focus()
	refresh_sync_overview()


func forget_paired_peer(device_id: String) -> void:
	var forget_error: String = SchoolCore.core.forget_peer(device_id)
	_sync_label.text = forget_error if forget_error != "" else "Computador esquecido."
	refresh_sync_overview()


func close_parent_settings() -> void:
	_refresh_timer.stop()
	if SchoolCore.is_core_open() and read_sync_overview().get("pairing") is Dictionary:
		SchoolCore.core.close_pairing()
	_settings_root.visible = false
	is_settings_open = false
	settings_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if is_settings_open and event.is_action_pressed("ui_cancel"):
		close_parent_settings()
		get_viewport().set_input_as_handled()
