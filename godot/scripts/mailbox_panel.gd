extends CanvasLayer
## Correio da entrada: a aluna escolhe um envelope e abre. O envelope chega, o selo de cera estala,
## a aba levanta, a carta sai e desdobra em três (tweens do Godot). E, Enter ou espaço pulam a
## animação. Cartas lidas ficam marcadas só nesta máquina, como no app.

signal mailbox_closed

const CloseupStyle = preload("res://scripts/object_closeup_panel.gd")
const GameTheme = preload("res://scripts/game_theme.gd")
const LetterCatalog = preload("res://scripts/letter_catalog.gd")
const LetterSheetView = preload("res://scripts/letter_sheet_view.gd")
const EnvelopeArt = preload("res://scripts/envelope_art.gd")
const READ_LETTERS_FILE := "cartas-lidas.json"
const RECEIVED_DIRECTION := "recebida"
const REPLIED_STATUS := "respondida"

var is_mailbox_open := false

var _mailbox_root: Control
var _envelope_list: ItemList
var _stage: Control
var _envelope
var _sheet
var _hint_label: Label
var _envelopes: Array = []
var _read_letter_ids := {}
var _open_tween: Tween


func _ready() -> void:
	layer = 11
	_mailbox_root = Control.new()
	_mailbox_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_mailbox_root)
	_mailbox_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim_backdrop := ColorRect.new()
	dim_backdrop.color = Color(0, 0, 0, 0.5)
	_mailbox_root.add_child(dim_backdrop)
	dim_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center_box := CenterContainer.new()
	_mailbox_root.add_child(center_box)
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_box.add_child(build_mailbox_card())
	_mailbox_root.visible = false


func build_mailbox_card() -> PanelContainer:
	var mailbox_card := PanelContainer.new()
	mailbox_card.custom_minimum_size = Vector2(1180, 660)
	var card_style := GameTheme.flat_box(GameTheme.WOOD, 18, 22, 22)
	card_style.set_border_width_all(4)
	card_style.border_color = GameTheme.GOLD_SHADOW
	mailbox_card.add_theme_stylebox_override("panel", card_style)
	var card_column := VBoxContainer.new()
	mailbox_card.add_child(card_column)
	var body_row := HBoxContainer.new()
	body_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_row.add_theme_constant_override("separation", 22)
	card_column.add_child(body_row)
	_envelope_list = build_envelope_list()
	body_row.add_child(_envelope_list)
	_stage = Control.new()
	_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage.clip_contents = true
	_stage.resized.connect(center_closed_envelope)
	body_row.add_child(_stage)
	_envelope = EnvelopeArt.new()
	_stage.add_child(_envelope)
	_sheet = LetterSheetView.new()
	_stage.add_child(_sheet)
	_hint_label = Label.new()
	_hint_label.text = "Setas para escolher  ·  E ou Enter para abrir  ·  Esc para fechar"
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_label.add_theme_color_override("font_color", Color("f3e6c8"))
	card_column.add_child(_hint_label)
	return mailbox_card


func build_envelope_list() -> ItemList:
	var envelope_list := ItemList.new()
	envelope_list.custom_minimum_size = Vector2(360, 0)
	envelope_list.allow_search = false
	envelope_list.add_theme_font_size_override("font_size", 19)
	var list_style := StyleBoxFlat.new()
	list_style.bg_color = Color("f3e6c8")
	list_style.set_corner_radius_all(10)
	list_style.set_content_margin_all(8)
	envelope_list.add_theme_stylebox_override("panel", list_style)
	envelope_list.add_theme_color_override("font_color", CloseupStyle.BODY_COLOR)
	envelope_list.add_theme_color_override("font_selected_color", Color.WHITE)
	var selected_style := StyleBoxFlat.new()
	selected_style.bg_color = CloseupStyle.SELECTED_ENTRY_COLOR
	selected_style.set_corner_radius_all(6)
	envelope_list.add_theme_stylebox_override("selected", selected_style)
	envelope_list.add_theme_stylebox_override("selected_focus", selected_style)
	envelope_list.item_activated.connect(open_mailbox_letter)
	envelope_list.item_selected.connect(show_closed_envelope)
	return envelope_list


## Envelopes da caixa: cartas que os personagens mandaram (incluindo as da Emma sobre relatórios),
## respostas às cartas dela e, por último, as que ainda esperam resposta.
static func build_mailbox_envelopes(state: Dictionary, read_letter_ids: Dictionary) -> Array:
	var openable: Array = []
	var waiting: Array = []
	for letter in state.get("letters", []):
		var received: bool = letter.get("direction", "") == RECEIVED_DIRECTION
		var character_id: String = letter.get("fromCharacterId" if received else "toCharacterId", LetterCatalog.MENTOR_FALLBACK_ID)
		var name: String = LetterCatalog.character_letter_profile(character_id, state).get("addressName", character_id)
		var subject: String = letter.get("subject", "Carta")
		if received or letter.get("status", "") == REPLIED_STATUS:
			var unread := not read_letter_ids.has(letter.get("id", ""))
			var label := ("De %s: %s" if received else "Resposta de %s: %s") % [name, subject]
			openable.append({"kind": "reply", "letter": letter, "character_id": character_id, "label": ("Nova! " if unread else "") + label})
		else:
			waiting.append({"kind": "waiting", "letter": letter, "character_id": character_id, "label": "Para %s: %s (esperando)" % [name, subject]})
	return openable + waiting


func open_mailbox() -> void:
	_read_letter_ids = load_read_letter_ids()
	_envelopes = build_mailbox_envelopes(SchoolCore.school_state, _read_letter_ids)
	_envelope_list.clear()
	for envelope_entry in _envelopes:
		_envelope_list.add_item(envelope_entry["label"])
	_envelope.visible = false
	_sheet.visible = false
	if _envelopes.is_empty():
		_envelope_list.add_item("A caixa está vazia.")
		_envelope_list.set_item_disabled(0, true)
	else:
		_envelope_list.select(0)
		show_closed_envelope(0)
	_mailbox_root.visible = true
	is_mailbox_open = true
	_envelope_list.grab_focus()


## Mostra o envelope escolhido fechado no meio da mesa, com o nome dela e a etiqueta das novas.
func show_closed_envelope(entry_index: int) -> void:
	if _open_tween and _open_tween.is_running():
		_open_tween.kill()
	var envelope_entry: Dictionary = _envelopes[entry_index]
	_sheet.visible = false
	_envelope.visible = envelope_entry["kind"] != "waiting"
	var profile := LetterCatalog.character_letter_profile(envelope_entry["character_id"], SchoolCore.school_state)
	_envelope.paint_envelope("cream", Color(profile.get("sealColor", "#8c1f2a")))
	_envelope.label_envelope(SchoolCore.school_state.get("student", {}).get("name", ""), str(envelope_entry["label"]).begins_with("Nova!"))
	center_closed_envelope()


## O palco só ganha tamanho quando o correio aparece, então o envelope fechado se recentra nele.
func center_closed_envelope() -> void:
	if not (_open_tween and _open_tween.is_running()) and not _sheet.visible:
		_envelope.position = (_stage.size - _envelope.size) / 2


## Abre o envelope da posição `entry_index`. Cartas que esperam resposta mostram a folha dela, sem envelope.
func open_mailbox_letter(entry_index: int) -> void:
	if entry_index < 0 or entry_index >= _envelopes.size():
		return
	var envelope_entry: Dictionary = _envelopes[entry_index]
	_sheet.show_letter_sheet(build_sheet_writing(envelope_entry), SchoolCore.school_state)
	if envelope_entry["kind"] == "waiting":
		_envelope.visible = false
		place_sheet_unfolded()
		return
	var profile := LetterCatalog.character_letter_profile(envelope_entry["character_id"], SchoolCore.school_state)
	_envelope.paint_envelope("cream", Color(profile.get("sealColor", "#8c1f2a")))
	play_envelope_opening()
	mark_letter_read(envelope_entry, entry_index)


func build_sheet_writing(envelope_entry: Dictionary) -> Dictionary:
	var letter: Dictionary = envelope_entry["letter"]
	var state: Dictionary = SchoolCore.school_state
	var profile := LetterCatalog.character_letter_profile(envelope_entry["character_id"], state)
	var student_name: String = state.get("student", {}).get("name", "Exploradora")
	if envelope_entry["kind"] == "waiting":
		return {"paper": letter.get("paperStyle", "caderno"), "ink": str(letter.get("inkId", "")), "font": str(letter.get("fontId", "")),
			"greeting": profile.get("greetingTo", ""), "body": LetterCatalog.clean_letter_text(letter.get("bodyText", "")), "signature": student_name}
	return {"paper": "pergaminho", "ink": profile.get("inkId", ""), "font": profile.get("fontId", ""),
		"greeting": str(profile.get("replyGreeting", "")).replace("{nome}", student_name),
		"body": LetterCatalog.clean_letter_text(letter.get("replyText", "")), "closing": profile.get("closing", ""), "signature": profile.get("signature", "")}


func play_envelope_opening() -> void:
	if _open_tween and _open_tween.is_running():
		_open_tween.kill()
	_envelope.visible = true
	_envelope.position = (_stage.size - _envelope.size) / 2
	_envelope.scale = Vector2(0.6, 0.6)
	_envelope.modulate.a = 0.0
	_sheet.visible = false
	var seal_x: float = _envelope.seal_left.position.x
	GameSound.play_sound("paper_rub")
	_open_tween = create_tween()
	_open_tween.tween_property(_envelope, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_open_tween.parallel().tween_property(_envelope, "modulate:a", 1.0, 0.25)
	_open_tween.tween_property(_envelope.seal_left, "position:x", seal_x - 36, 0.25)
	_open_tween.parallel().tween_property(_envelope.seal_right, "position:x", seal_x + 36, 0.25)
	_open_tween.parallel().tween_property(_envelope.seal_left, "modulate:a", 0.0, 0.3)
	_open_tween.parallel().tween_property(_envelope.seal_right, "modulate:a", 0.0, 0.3)
	_open_tween.tween_property(_envelope.flap, "scale:y", -1.0, 0.3)
	_open_tween.tween_callback(start_sheet_unfolding)
	for fold_scale in [0.34, 0.67, 1.0]:
		_open_tween.tween_property(_sheet, "scale:y", fold_scale, 0.18).set_trans(Tween.TRANS_SINE)
	_open_tween.parallel().tween_property(_envelope, "modulate:a", 0.0, 0.3)


func start_sheet_unfolding() -> void:
	GameSound.play_sound("paper_reveal")
	_sheet.visible = true
	_sheet.size = _sheet.custom_minimum_size
	_sheet.pivot_offset = Vector2(_sheet.size.x / 2, 0)
	_sheet.position = Vector2((_stage.size.x - _sheet.size.x) / 2, maxf(0.0, (_stage.size.y - _sheet.size.y) / 2))
	_sheet.scale = Vector2(1, 0.02)


func place_sheet_unfolded() -> void:
	start_sheet_unfolding()
	_sheet.scale = Vector2.ONE


## Pula a animação até a carta aberta (tecla ou teste automático).
func finish_envelope_opening() -> void:
	if _open_tween and _open_tween.is_valid():
		_open_tween.custom_step(10.0)


func is_letter_unfolded() -> bool:
	return _sheet.visible and is_equal_approx(_sheet.scale.y, 1.0) and not (_open_tween and _open_tween.is_running())


func shown_letter_body() -> String:
	return _sheet.letter_body_text()


func mark_letter_read(envelope_entry: Dictionary, entry_index: int) -> void:
	var letter_id: String = envelope_entry["letter"].get("id", "")
	if _read_letter_ids.has(letter_id):
		return
	_read_letter_ids[letter_id] = true
	_envelope_list.set_item_text(entry_index, str(envelope_entry["label"]).trim_prefix("Nova! "))
	var registry := FileAccess.open(read_letters_path(), FileAccess.WRITE)
	if registry:
		registry.store_string(JSON.stringify(_read_letter_ids.keys()))


func load_read_letter_ids() -> Dictionary:
	if not FileAccess.file_exists(read_letters_path()):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(read_letters_path()))
	var ids := {}
	for letter_id in (parsed if parsed is Array else []):
		ids[letter_id] = true
	return ids


func read_letters_path() -> String:
	return SchoolCore.data_dir.path_join(READ_LETTERS_FILE)


func close_mailbox() -> void:
	finish_envelope_opening()
	_mailbox_root.visible = false
	is_mailbox_open = false
	mailbox_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not is_mailbox_open:
		return
	if event.is_action_pressed("ui_cancel"):
		close_mailbox()
	elif _open_tween and _open_tween.is_running() and (event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")):
		finish_envelope_opening()
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		var selected := _envelope_list.get_selected_items()
		open_mailbox_letter(selected[0] if selected.size() > 0 else -1)
	else:
		return
	get_viewport().set_input_as_handled()
