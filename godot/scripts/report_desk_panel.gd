extends CanvasLayer
## Caderno da mesa de escrita: a aluna escolhe a missão e escreve o mini-relatório (hipótese, como
## testou, se acertou, descoberta, desenho e voz). Entregar grava pelo núcleo (`SchoolCore`), que
## também dá as medalhas e o título. Esc só fecha com o caderno vazio ou depois de entregar.

signal desk_closed
## A aluna pediu para trocar o relatório pela carta (mesma mesa).
signal letter_requested

const ReportMediaCapture = preload("res://scripts/report_media_capture.gd")
const VoiceRecorder = preload("res://scripts/voice_recorder.gd")
const CloseupStyle = preload("res://scripts/object_closeup_panel.gd")
const GameTheme = preload("res://scripts/game_theme.gd")
const HANDWRITING_FONT: Font = preload("res://fonts/patrick-hand-400.woff2")
## Tinta de caneta azul, como num caderno de verdade.
const NOTEBOOK_INK := Color("1f3f8f")
const FREE_MISSION_LABEL := "Descoberta livre (sem missão)"
const HYPOTHESIS_RESULT_OPTIONS := [["sim", "Sim, acertei!"], ["em_parte", "Em parte"], ["nao", "Não, descobri outra coisa"]]
const ERROR_COLOR := Color("a12c2c")
const SUCCESS_COLOR := Color("2f6b2a")

var is_desk_open := false


class NotebookPage extends PanelContainer:
	## Folha de caderno: papel, pauta clarinha e a margem vermelha à esquerda.
	const RULE_GAP := 32.0

	func _init() -> void:
		add_theme_stylebox_override("panel", GameTheme.flat_box(Color("fbf8ef"), 10, 40, 18))

	func _draw() -> void:
		var rule_y := 64.0
		while rule_y < size.y - 8:
			draw_line(Vector2(0, rule_y), Vector2(size.x, rule_y), Color("dbe3f2"), 1.0)
			rule_y += RULE_GAP
		draw_line(Vector2(24, 0), Vector2(24, size.y), Color("e9a3a3"), 2.0)

var _desk_root: Control
var _mission_picker: OptionButton
var _hypothesis_input: TextEdit
var _how_tested_input: TextEdit
var _discovery_input: TextEdit
var _result_group := ButtonGroup.new()
var _image_label: Label
var _voice_button: Button
var _voice_label: Label
var _status_label: Label
var _submit_button: Button
var _cancel_button: Button
var _image_picker: FileDialog
var _voice_recorder
var _missions: Array = []
var _image_data_url := ""
var _audio_data_url := ""
var _report_delivered := false


func _ready() -> void:
	layer = 11
	_voice_recorder = VoiceRecorder.new()
	add_child(_voice_recorder)
	_voice_recorder.recording_stopped.connect(_on_voice_recording_stopped)
	_desk_root = Control.new()
	_desk_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_desk_root)
	_desk_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim_backdrop := ColorRect.new()
	dim_backdrop.color = Color(0, 0, 0, 0.45)
	_desk_root.add_child(dim_backdrop)
	dim_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center_box := CenterContainer.new()
	_desk_root.add_child(center_box)
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_box.add_child(build_desk_card())
	_image_picker = build_image_picker()
	add_child(_image_picker)
	_desk_root.visible = false


func build_desk_card() -> PanelContainer:
	var desk_card := PanelContainer.new()
	desk_card.custom_minimum_size = Vector2(1200, 680)
	var card_style := GameTheme.flat_box(GameTheme.WOOD, 18, 14, 14)
	card_style.set_border_width_all(4)
	card_style.border_color = GameTheme.GOLD_SHADOW
	desk_card.add_theme_stylebox_override("panel", card_style)
	var notebook_page := NotebookPage.new()
	desk_card.add_child(notebook_page)
	var card_column := VBoxContainer.new()
	card_column.add_theme_constant_override("separation", 10)
	notebook_page.add_child(card_column)
	card_column.add_child(build_desk_label("Caderno de relatório", 30, CloseupStyle.TITLE_COLOR))
	card_column.add_child(build_mission_row())
	card_column.add_child(build_desk_columns())
	card_column.add_child(build_footer_row())
	return desk_card


func build_mission_row() -> HBoxContainer:
	var mission_row := HBoxContainer.new()
	mission_row.add_child(build_desk_label("Missão:", 20, CloseupStyle.BODY_COLOR))
	_mission_picker = OptionButton.new()
	_mission_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mission_picker.add_theme_font_size_override("font_size", 18)
	mission_row.add_child(_mission_picker)
	mission_row.add_child(build_desk_button("Escrever uma carta", _on_letter_button_pressed))
	return mission_row


func build_desk_columns() -> HBoxContainer:
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 22)
	var left_column := build_desk_column(columns)
	_hypothesis_input = add_text_field(left_column, "O que eu achava (hipótese)")
	_how_tested_input = add_text_field(left_column, "Como eu testei")
	left_column.add_child(build_desk_label("Minha hipótese estava certa?", 18, CloseupStyle.HEADING_COLOR))
	left_column.add_child(build_result_buttons())
	var right_column := build_desk_column(columns)
	_discovery_input = add_text_field(right_column, "O que eu descobri (obrigatório)")
	right_column.add_child(build_image_row())
	right_column.add_child(build_voice_row())
	return columns


func build_desk_column(columns: HBoxContainer) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	columns.add_child(column)
	return column


func add_text_field(column: VBoxContainer, caption: String) -> TextEdit:
	column.add_child(build_desk_label(caption, 18, CloseupStyle.HEADING_COLOR))
	var text_field := TextEdit.new()
	text_field.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	text_field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text_field.custom_minimum_size = Vector2(0, 110)
	text_field.add_theme_font_override("font", HANDWRITING_FONT)
	text_field.add_theme_font_size_override("font_size", 21)
	text_field.add_theme_color_override("font_color", NOTEBOOK_INK)
	column.add_child(text_field)
	return text_field


func build_result_buttons() -> HBoxContainer:
	var result_row := HBoxContainer.new()
	for option in HYPOTHESIS_RESULT_OPTIONS:
		var result_button := Button.new()
		result_button.text = option[1]
		result_button.toggle_mode = true
		result_button.button_group = _result_group
		result_button.set_meta("hypothesis_result", option[0])
		result_button.add_theme_stylebox_override("pressed", GameTheme.flat_box(GameTheme.GOLD, 10, 16, 7))
		result_button.add_theme_color_override("font_pressed_color", GameTheme.INK)
		result_button.add_theme_color_override("font_hover_pressed_color", GameTheme.INK)
		result_row.add_child(result_button)
	_result_group.allow_unpress = true
	return result_row


func build_image_row() -> HBoxContainer:
	var image_row := HBoxContainer.new()
	image_row.add_child(build_desk_button("Abrir o Paint", _on_open_paint_pressed))
	image_row.add_child(build_desk_button("Escolher desenho ou foto", func(): _image_picker.popup_centered_ratio(0.7)))
	_image_label = build_desk_label("Sem desenho", 16, CloseupStyle.HINT_COLOR)
	image_row.add_child(_image_label)
	return image_row


func build_voice_row() -> HBoxContainer:
	var voice_row := HBoxContainer.new()
	_voice_button = build_desk_button("Gravar minha voz", _on_voice_button_pressed)
	voice_row.add_child(_voice_button)
	_voice_label = build_desk_label("Sem gravação", 16, CloseupStyle.HINT_COLOR)
	voice_row.add_child(_voice_label)
	return voice_row


func build_footer_row() -> HBoxContainer:
	var footer_row := HBoxContainer.new()
	_status_label = build_desk_label("", 18, CloseupStyle.BODY_COLOR)
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer_row.add_child(_status_label)
	_cancel_button = build_desk_button("Cancelar", close_report_desk)
	footer_row.add_child(_cancel_button)
	_submit_button = build_desk_button("Entregar relatório", submit_report_form)
	_submit_button.theme_type_variation = "PrimaryButton"
	footer_row.add_child(_submit_button)
	return footer_row


func build_image_picker() -> FileDialog:
	var picker := FileDialog.new()
	picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.use_native_dialog = true
	picker.filters = PackedStringArray(ReportMediaCapture.IMAGE_FILE_FILTERS)
	picker.title = "Escolha o desenho ou a foto"
	picker.file_selected.connect(attach_image_file)
	return picker


func build_desk_label(text: String, font_size: int, font_color: Color) -> Label:
	var desk_label := Label.new()
	desk_label.text = text
	desk_label.add_theme_font_size_override("font_size", font_size)
	desk_label.add_theme_color_override("font_color", font_color)
	return desk_label


func build_desk_button(text: String, action: Callable) -> Button:
	var desk_button := Button.new()
	desk_button.text = text
	desk_button.add_theme_font_size_override("font_size", 18)
	desk_button.pressed.connect(action)
	return desk_button


func open_report_desk(missions: Array) -> void:
	_missions = missions
	_mission_picker.clear()
	_mission_picker.add_item(FREE_MISSION_LABEL)
	for mission in missions:
		_mission_picker.add_item(mission.get("titulo", "Missão"))
	clear_report_form()
	_desk_root.visible = true
	is_desk_open = true


## Vem da cena da missão: a mesa já abre na missão, com a hipótese que ela escolheu na conversa.
func open_report_desk_for_mission(missions: Array, mission_id: String, hypothesis: String) -> void:
	open_report_desk(missions)
	for mission_index in missions.size():
		if missions[mission_index].get("id", "") == mission_id:
			_mission_picker.select(mission_index + 1)
	_hypothesis_input.text = hypothesis


func clear_report_form() -> void:
	for text_field in [_hypothesis_input, _how_tested_input, _discovery_input]:
		text_field.text = ""
	var pressed := _result_group.get_pressed_button()
	if pressed:
		pressed.button_pressed = false
	_image_data_url = ""
	_audio_data_url = ""
	_image_label.text = "Sem desenho"
	_voice_label.text = "Sem gravação"
	_report_delivered = false
	_submit_button.disabled = false
	_cancel_button.text = "Cancelar"
	show_desk_status("", CloseupStyle.BODY_COLOR)


## Preenche o caderno sem a interface (teste automático): chaves iguais às do relatório no núcleo.
func fill_report_form(fields: Dictionary) -> void:
	_mission_picker.select(int(fields.get("missionIndex", 0)))
	_hypothesis_input.text = fields.get("hypothesis", "")
	_how_tested_input.text = fields.get("howTested", "")
	_discovery_input.text = fields.get("discoveryText", "")
	for result_button in _result_group.get_buttons():
		result_button.button_pressed = result_button.get_meta("hypothesis_result") == fields.get("hypothesisResult", "")
	_image_data_url = fields.get("imageDataUrl", "")
	_audio_data_url = fields.get("audioDataUrl", "")


func build_report_payload() -> Dictionary:
	var payload := {
		"hypothesis": _hypothesis_input.text.strip_edges(),
		"howTested": _how_tested_input.text.strip_edges(),
		"discoveryText": _discovery_input.text.strip_edges(),
	}
	var pressed := _result_group.get_pressed_button()
	if pressed:
		payload["hypothesisResult"] = pressed.get_meta("hypothesis_result")
	var mission_index := _mission_picker.selected - 1
	if mission_index >= 0 and mission_index < _missions.size():
		var mission: Dictionary = _missions[mission_index]
		payload.merge({"missionId": mission.get("id", ""), "missionTitle": mission.get("titulo", ""), "category": mission.get("categoria", ""),
			"categoryNome": mission.get("categoriaNome", ""), "icone": mission.get("icone", "")})
	for media_key in [["imageDataUrl", _image_data_url], ["audioDataUrl", _audio_data_url]]:
		if media_key[1] != "":
			payload[media_key[0]] = media_key[1]
	return payload


## Entrega o relatório pelo núcleo. Devolve a resposta do núcleo (`report`, `newlyUnlockedBadges`) ou `{"error": ...}`.
func submit_report_form() -> Dictionary:
	if _report_delivered:
		return {"error": "Este relatório já foi entregue."}
	var payload := build_report_payload()
	if payload["discoveryText"] == "":
		show_desk_status("Escreva o que você descobriu antes de entregar.", ERROR_COLOR)
		return {"error": "sem descoberta"}
	var response = JSON.parse_string(SchoolCore.core.create_report(JSON.stringify(payload))) if SchoolCore.is_core_open() else {"error": SchoolCore.open_error}
	if not response is Dictionary or response.has("error"):
		show_desk_status("Não deu para entregar: %s" % (response.get("error", "?") if response is Dictionary else "?"), ERROR_COLOR)
		return response if response is Dictionary else {"error": "resposta inválida"}
	SchoolCore.reload_school_state()
	GameSound.play_sound("paper_fold")
	show_delivery_celebration(response)
	return response


func show_delivery_celebration(response: Dictionary) -> void:
	_report_delivered = true
	_submit_button.disabled = true
	_cancel_button.text = "Fechar"
	var lines := PackedStringArray(["Relatório entregue! Ele já está na biblioteca."])
	lines.append("Seu título agora: %s." % SchoolCore.school_state.get("student", {}).get("title", ""))
	var badge_titles: Array = response.get("newlyUnlockedBadges", []).map(func(badge): return badge.get("title", ""))
	if not badge_titles.is_empty():
		lines.append("Medalhas novas: %s." % ", ".join(PackedStringArray(badge_titles)))
	show_desk_status(" ".join(lines), SUCCESS_COLOR)


func show_desk_status(text: String, color: Color) -> void:
	_status_label.text = text
	_status_label.add_theme_color_override("font_color", color)


func attach_image_file(file_path: String) -> void:
	var attached := ReportMediaCapture.read_image_file_as_data_url(file_path)
	if attached.has("error"):
		show_desk_status(attached["error"], ERROR_COLOR)
		return
	_image_data_url = attached["data_url"]
	_image_label.text = "Desenho: %s" % file_path.get_file()


func _on_letter_button_pressed() -> void:
	if has_unsaved_report_text():
		show_desk_status("Entregue ou cancele o relatório antes de escrever uma carta.", CloseupStyle.BODY_COLOR)
		return
	close_report_desk()
	letter_requested.emit()


func _on_open_paint_pressed() -> void:
	var paint_error := ReportMediaCapture.open_windows_paint()
	var hint := "Desenhe no Paint, salve o arquivo e depois toque em \"Escolher desenho ou foto\"."
	show_desk_status(paint_error if paint_error != "" else hint, ERROR_COLOR if paint_error != "" else CloseupStyle.BODY_COLOR)


func _on_voice_button_pressed() -> void:
	if _voice_recorder.is_recording:
		_voice_recorder.stop_voice_recording()
		return
	_voice_recorder.start_voice_recording()
	_voice_button.text = "Parar gravação"


func _on_voice_recording_stopped(recording: AudioStreamWAV) -> void:
	_voice_button.text = "Gravar de novo"
	var converted := ReportMediaCapture.voice_recording_as_data_url(recording)
	if converted.has("error"):
		_voice_label.text = converted["error"]
		return
	_audio_data_url = converted["data_url"]
	_voice_label.text = "Gravação de %.0f s pronta" % recording.get_length()


func _process(_delta: float) -> void:
	if is_desk_open and _voice_recorder.is_recording:
		_voice_label.text = "Gravando… %.0f s" % _voice_recorder.recorded_seconds()


func has_unsaved_report_text() -> bool:
	return not _report_delivered and (_discovery_input.text + _hypothesis_input.text + _how_tested_input.text).strip_edges() != ""


func close_report_desk() -> void:
	_voice_recorder.stop_voice_recording()
	_desk_root.visible = false
	is_desk_open = false
	desk_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not is_desk_open or not event.is_action_pressed("ui_cancel"):
		return
	if has_unsaved_report_text():
		show_desk_status("Para sair sem entregar, toque em Cancelar.", CloseupStyle.BODY_COLOR)
	else:
		close_report_desk()
	get_viewport().set_input_as_handled()
