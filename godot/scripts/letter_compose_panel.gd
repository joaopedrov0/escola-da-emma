extends CanvasLayer
## Mesa de escrita, modo carta: a aluna escolhe para quem, o assunto, o papel, a tinta, a letra e o
## selo, escreve e vê a folha ao lado. Enviar grava pelo núcleo; a folha dobra, entra no envelope
## lacrado e o envelope voa para fora da cena. Itens ainda presos mostram como desbloquear.

signal compose_closed

const CloseupStyle = preload("res://scripts/object_closeup_panel.gd")
const LetterCatalog = preload("res://scripts/letter_catalog.gd")
const LetterSheetView = preload("res://scripts/letter_sheet_view.gd")
const EnvelopeArt = preload("res://scripts/envelope_art.gd")
const CHILD_TEXT_LIMIT := 420
const ERROR_COLOR := Color("a12c2c")
const SUCCESS_COLOR := Color("2f6b2a")

var is_compose_open := false

var _compose_root: Control
var _recipient_picker: OptionButton
var _subject_input: LineEdit
var _body_input: TextEdit
var _paper_picker: OptionButton
var _ink_picker: OptionButton
var _font_picker: OptionButton
var _stamp_picker: OptionButton
var _status_label: Label
var _send_button: Button
var _preview_stage: Control
var _preview_sheet
var _envelope
var _recipients: Array = []
var _letter_sent := false
var _send_tween: Tween


func _ready() -> void:
	layer = 11
	_compose_root = Control.new()
	_compose_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_compose_root)
	_compose_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim_backdrop := ColorRect.new()
	dim_backdrop.color = Color(0, 0, 0, 0.45)
	_compose_root.add_child(dim_backdrop)
	dim_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center_box := CenterContainer.new()
	_compose_root.add_child(center_box)
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_box.add_child(build_compose_card())
	_compose_root.visible = false


func build_compose_card() -> PanelContainer:
	var compose_card := PanelContainer.new()
	compose_card.custom_minimum_size = Vector2(1180, 660)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = CloseupStyle.PANEL_BACKGROUND_COLOR
	card_style.set_corner_radius_all(18)
	card_style.set_border_width_all(4)
	card_style.border_color = CloseupStyle.PANEL_BORDER_COLOR
	card_style.set_content_margin_all(22)
	compose_card.add_theme_stylebox_override("panel", card_style)
	var body_row := HBoxContainer.new()
	body_row.add_theme_constant_override("separation", 22)
	compose_card.add_child(body_row)
	body_row.add_child(build_compose_form())
	_preview_stage = Control.new()
	_preview_stage.custom_minimum_size = Vector2(LetterSheetView.SHEET_SIZE.x + 20, 0)
	_preview_stage.clip_contents = true
	body_row.add_child(_preview_stage)
	_preview_sheet = LetterSheetView.new()
	_preview_stage.add_child(_preview_sheet)
	_envelope = EnvelopeArt.new()
	_envelope.visible = false
	_preview_stage.add_child(_envelope)
	return compose_card


func build_compose_form() -> VBoxContainer:
	var form := VBoxContainer.new()
	form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_theme_constant_override("separation", 8)
	form.add_child(build_compose_label("Escrever uma carta", 30, CloseupStyle.TITLE_COLOR))
	_recipient_picker = add_picker_row(form, "Para:")
	_subject_input = LineEdit.new()
	_subject_input.placeholder_text = "Assunto da carta"
	_subject_input.max_length = 80
	_subject_input.text_changed.connect(func(_text): refresh_letter_preview())
	form.add_child(_subject_input)
	_body_input = TextEdit.new()
	_body_input.placeholder_text = "Escreva aqui (a saudação e a sua assinatura a folha já põe)"
	_body_input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_body_input.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_input.add_theme_font_size_override("font_size", 18)
	_body_input.text_changed.connect(_on_body_text_changed)
	form.add_child(_body_input)
	_paper_picker = add_picker_row(form, "Papel:")
	_ink_picker = add_picker_row(form, "Tinta:")
	_font_picker = add_picker_row(form, "Letra:")
	_stamp_picker = add_picker_row(form, "Selo:")
	_ink_picker.item_selected.connect(func(_index): GameSound.play_sound("ink"))
	_paper_picker.item_selected.connect(func(_index): GameSound.play_sound("paper_focus"))
	_stamp_picker.item_selected.connect(func(_index): GameSound.play_sound("paper_rub"))
	_status_label = build_compose_label("", 18, CloseupStyle.BODY_COLOR)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	form.add_child(_status_label)
	form.add_child(build_compose_buttons())
	return form


func add_picker_row(form: VBoxContainer, caption: String) -> OptionButton:
	var picker_row := HBoxContainer.new()
	var caption_label := build_compose_label(caption, 18, CloseupStyle.HEADING_COLOR)
	caption_label.custom_minimum_size = Vector2(70, 0)
	picker_row.add_child(caption_label)
	var picker := OptionButton.new()
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.fit_to_longest_item = false
	picker.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	picker.custom_minimum_size = Vector2(200, 0)
	picker.add_theme_font_size_override("font_size", 17)
	picker.item_selected.connect(func(_index): refresh_letter_preview())
	picker_row.add_child(picker)
	form.add_child(picker_row)
	return picker


func build_compose_buttons() -> HBoxContainer:
	var button_row := HBoxContainer.new()
	button_row.alignment = BoxContainer.ALIGNMENT_END
	var close_button := Button.new()
	close_button.text = "Fechar"
	close_button.pressed.connect(close_letter_compose)
	button_row.add_child(close_button)
	_send_button = Button.new()
	_send_button.text = "Lacrar e enviar"
	_send_button.pressed.connect(send_composed_letter)
	button_row.add_child(_send_button)
	for row_button in [close_button, _send_button]:
		row_button.add_theme_font_size_override("font_size", 18)
	return button_row


func build_compose_label(text: String, font_size: int, font_color: Color) -> Label:
	var compose_label := Label.new()
	compose_label.text = text
	compose_label.add_theme_font_size_override("font_size", font_size)
	compose_label.add_theme_color_override("font_color", font_color)
	return compose_label


func open_letter_compose() -> void:
	var state: Dictionary = SchoolCore.school_state
	_recipients = LetterCatalog.list_letter_recipients(state)
	_recipient_picker.clear()
	for recipient in _recipients:
		_recipient_picker.add_item(recipient["name"])
	var catalog := LetterCatalog.catalog_of(state)
	fill_catalog_picker(_paper_picker, catalog.get("papers", {}), "Do papel", state)
	fill_catalog_picker(_ink_picker, catalog.get("inks", {}), "Do papel", state)
	fill_catalog_picker(_font_picker, catalog.get("fonts", {}), "Do papel", state)
	fill_stamp_picker(catalog.get("stamps", []), state)
	_subject_input.text = ""
	_body_input.text = ""
	_letter_sent = false
	_send_button.disabled = false
	show_compose_status("", CloseupStyle.BODY_COLOR)
	_envelope.visible = false
	_compose_root.visible = true
	is_compose_open = true
	refresh_letter_preview()


## Itens do catálogo num seletor; os presos ficam desativados com a regra para soltar.
## `default_label` (vazio no papel) abre a lista com "usar o padrão do papel".
func fill_catalog_picker(picker: OptionButton, items: Dictionary, default_label: String, state: Dictionary) -> void:
	picker.clear()
	var is_paper_picker := picker == _paper_picker
	if not is_paper_picker:
		picker.add_item(default_label)
		picker.set_item_metadata(0, "")
	for item_id in items:
		var item: Dictionary = items[item_id]
		var unlocked := LetterCatalog.is_unlocked(item.get("unlock"), state)
		var label: String = item.get("label", item_id)
		picker.add_item(label if unlocked else "%s (para soltar: %s)" % [label, LetterCatalog.describe_unlock(item.get("unlock"), state)])
		picker.set_item_metadata(picker.item_count - 1, item_id)
		picker.set_item_disabled(picker.item_count - 1, not unlocked)
	select_first_enabled_item(picker)


func fill_stamp_picker(stamps: Array, state: Dictionary) -> void:
	_stamp_picker.clear()
	for stamp in stamps:
		var unlocked := LetterCatalog.is_unlocked(stamp.get("unlock"), state)
		var label: String = stamp.get("title", stamp.get("id", ""))
		_stamp_picker.add_item(label if unlocked else "%s (para soltar: %s)" % [label, LetterCatalog.describe_unlock(stamp.get("unlock"), state)])
		_stamp_picker.set_item_metadata(_stamp_picker.item_count - 1, stamp.get("id", ""))
		_stamp_picker.set_item_disabled(_stamp_picker.item_count - 1, not unlocked)
	select_first_enabled_item(_stamp_picker)


func select_first_enabled_item(picker: OptionButton) -> void:
	for item_index in picker.item_count:
		if not picker.is_item_disabled(item_index):
			picker.select(item_index)
			return


func selected_metadata(picker: OptionButton) -> String:
	return str(picker.get_item_metadata(picker.selected)) if picker.selected >= 0 else ""


func selected_recipient_id() -> String:
	return _recipients[_recipient_picker.selected]["id"] if _recipient_picker.selected >= 0 and not _recipients.is_empty() else LetterCatalog.MENTOR_FALLBACK_ID


func build_letter_payload() -> Dictionary:
	var stamp := LetterCatalog.find_stamp(selected_metadata(_stamp_picker), SchoolCore.school_state)
	var payload := {
		"toCharacterId": selected_recipient_id(), "subject": _subject_input.text.strip_edges(), "bodyText": _body_input.text.strip_edges(),
		"paperStyle": selected_metadata(_paper_picker), "stampId": stamp.get("id", ""), "stampTitle": stamp.get("title", ""),
	}
	for pair in [["inkId", _ink_picker], ["fontId", _font_picker]]:
		var chosen := selected_metadata(pair[1])
		if chosen != "":
			payload[pair[0]] = chosen
	return payload


func refresh_letter_preview() -> void:
	if _letter_sent:
		return
	var state: Dictionary = SchoolCore.school_state
	var payload := build_letter_payload()
	var profile := LetterCatalog.character_letter_profile(payload["toCharacterId"], state)
	_preview_sheet.show_letter_sheet({"paper": payload["paperStyle"], "ink": payload.get("inkId", ""), "font": payload.get("fontId", ""),
		"greeting": profile.get("greetingTo", ""), "body": payload["bodyText"], "signature": state.get("student", {}).get("name", "Exploradora")}, state)
	_preview_sheet.position = Vector2(10, 0)
	_preview_sheet.scale = Vector2.ONE


func _on_body_text_changed() -> void:
	if _body_input.text.length() > CHILD_TEXT_LIMIT:
		_body_input.text = _body_input.text.substr(0, CHILD_TEXT_LIMIT)
		_body_input.set_caret_column(_body_input.get_line(_body_input.get_line_count() - 1).length())
		_body_input.set_caret_line(_body_input.get_line_count() - 1)
		show_compose_status("A folha está cheia: até %d letras." % CHILD_TEXT_LIMIT, CloseupStyle.BODY_COLOR)
	refresh_letter_preview()


## Envia pelo núcleo. Devolve `{"letter": ...}` ou `{"error": ...}`.
func send_composed_letter() -> Dictionary:
	if _letter_sent:
		return {"error": "Esta carta já foi enviada."}
	var payload := build_letter_payload()
	if payload["bodyText"] == "":
		show_compose_status("Escreva a sua carta antes de enviar.", ERROR_COLOR)
		return {"error": "carta vazia"}
	var response = JSON.parse_string(SchoolCore.core.create_letter(JSON.stringify(payload))) if SchoolCore.is_core_open() else {"error": SchoolCore.open_error}
	if not response is Dictionary or response.has("error"):
		show_compose_status("Não deu para enviar: %s" % (response.get("error", "?") if response is Dictionary else "?"), ERROR_COLOR)
		return response if response is Dictionary else {"error": "resposta inválida"}
	_letter_sent = true
	_send_button.disabled = true
	SchoolCore.reload_school_state()
	var recipient_name: String = _recipients[_recipient_picker.selected]["name"] if _recipient_picker.selected >= 0 else ""
	show_compose_status("Carta enviada para %s! A resposta chega na caixa de correio da entrada." % recipient_name, SUCCESS_COLOR)
	play_send_animation(Color(LetterCatalog.find_stamp(payload["stampId"], SchoolCore.school_state).get("wax", "#a3262a")))
	return response


## Folha dobra em três, entra no envelope lacrado e o envelope voa para fora.
func play_send_animation(wax_color: Color) -> void:
	_envelope.paint_envelope("kraft", wax_color)
	_envelope.position = Vector2((_preview_stage.size.x - _envelope.size.x) / 2, _preview_stage.size.y * 0.35)
	_envelope.modulate.a = 0.0
	_envelope.visible = true
	_preview_sheet.pivot_offset = Vector2(_preview_sheet.size.x / 2, 0)
	_send_tween = create_tween()
	GameSound.play_sound("paper_fold")
	for fold_scale in [0.67, 0.34, 0.02]:
		_send_tween.tween_property(_preview_sheet, "scale:y", fold_scale, 0.18).set_trans(Tween.TRANS_SINE)
	_send_tween.tween_property(_envelope, "modulate:a", 1.0, 0.2)
	_send_tween.tween_callback(GameSound.play_sound.bind("wax_melt"))
	_send_tween.tween_interval(0.35)
	_send_tween.tween_property(_envelope, "position", _envelope.position + Vector2(520, -420), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_send_tween.parallel().tween_property(_envelope, "rotation", 0.5, 0.6)


func finish_send_animation() -> void:
	if _send_tween and _send_tween.is_valid():
		_send_tween.custom_step(10.0)


func show_compose_status(text: String, color: Color) -> void:
	_status_label.text = text
	_status_label.add_theme_color_override("font_color", color)


func has_unsent_letter_text() -> bool:
	return not _letter_sent and _body_input.text.strip_edges() != ""


## Preenche a carta sem a interface (teste automático).
func fill_letter_form(fields: Dictionary) -> void:
	for recipient_index in _recipients.size():
		if _recipients[recipient_index]["id"] == fields.get("toCharacterId", ""):
			_recipient_picker.select(recipient_index)
	_subject_input.text = fields.get("subject", "")
	_body_input.text = fields.get("bodyText", "")
	refresh_letter_preview()


func close_letter_compose() -> void:
	finish_send_animation()
	_compose_root.visible = false
	is_compose_open = false
	compose_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not is_compose_open or not event.is_action_pressed("ui_cancel"):
		return
	if has_unsent_letter_text():
		show_compose_status("Para sair sem enviar, toque em Fechar.", CloseupStyle.BODY_COLOR)
	else:
		close_letter_compose()
	get_viewport().set_input_as_handled()
