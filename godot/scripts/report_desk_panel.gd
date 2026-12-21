extends CanvasLayer
## Mesa de escrita: o relatório é escrito num livro aberto. A página da esquerda tem a missão e a
## caixa de ferramentas (parágrafo, título, "acertei?", imagem, Paint e voz); a da direita é o
## editor, que já vem com as seções sugeridas (hipótese, teste, acertei?, descoberta) que ela pode
## tirar no "×". Entregar grava pelo núcleo, que dá as medalhas e o título. Esc só fecha com o
## relatório vazio ou depois de entregar.

signal desk_closed
## A aluna pediu para trocar o relatório pela carta (mesma mesa).
signal letter_requested

const GameTheme = preload("res://scripts/game_theme.gd")
const ReportBlocks = preload("res://scripts/report_blocks.gd")
const ReportBlockEditor = preload("res://scripts/report_block_editor.gd")
const ReportMediaCapture = preload("res://scripts/report_media_capture.gd")
const VoiceRecorder = preload("res://scripts/voice_recorder.gd")
const HouseCloseupEntries = preload("res://scripts/house_closeup_entries.gd")
const FREE_MISSION_LABEL := "Descoberta livre (sem missão)"
const COVER_COLOR := Color("3b2f4f")
const PAGE_COLOR := Color("f6ecd6")
const CAPTION_COLOR := Color("7a5534")
const ERROR_COLOR := Color("a12c2c")
const SUCCESS_COLOR := Color("2f6b2a")

var is_desk_open := false

var _desk_root: Control
var _mission_picker: OptionButton
var _byline: Label
var _editor
var _editor_scroll: ScrollContainer
var _status_label: Label
var _submit_button: Button
var _cancel_button: Button
var _voice_button: Button
var _image_picker: FileDialog
var _voice_recorder
var _missions: Array = []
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
	dim_backdrop.color = Color(0, 0, 0, 0.55)
	_desk_root.add_child(dim_backdrop)
	dim_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center_box := CenterContainer.new()
	_desk_root.add_child(center_box)
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_box.add_child(build_open_book())
	_image_picker = build_image_picker()
	add_child(_image_picker)
	_desk_root.visible = false


func build_open_book() -> PanelContainer:
	var cover := PanelContainer.new()
	var cover_style := GameTheme.flat_box(COVER_COLOR, 14, 14, 14)
	cover_style.set_border_width_all(3)
	cover_style.border_color = GameTheme.GOLD_SHADOW
	cover.add_theme_stylebox_override("panel", cover_style)
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 0)
	cover.add_child(spread)
	spread.add_child(build_page(Vector2(450, 660), [12, 0, 0, 12], build_tools_page()))
	spread.add_child(build_page(Vector2(700, 660), [0, 12, 12, 0], build_writing_page()))
	return cover


## Página de papel; `corners` é [cima-esq, cima-dir, baixo-dir, baixo-esq].
func build_page(page_size: Vector2, corners: Array, content: Control) -> PanelContainer:
	var page := PanelContainer.new()
	page.custom_minimum_size = page_size
	var page_style := GameTheme.flat_box(PAGE_COLOR, 0, 28, 22)
	page_style.corner_radius_top_left = corners[0]
	page_style.corner_radius_top_right = corners[1]
	page_style.corner_radius_bottom_right = corners[2]
	page_style.corner_radius_bottom_left = corners[3]
	page.add_theme_stylebox_override("panel", page_style)
	page.add_child(content)
	return page


func build_tools_page() -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.add_child(page_label("Meu relatório", 30, GameTheme.WOOD))
	_mission_picker = OptionButton.new()
	_mission_picker.fit_to_longest_item = false
	_mission_picker.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_mission_picker.add_theme_font_size_override("font_size", 17)
	column.add_child(_mission_picker)
	_byline = page_label("", 15, CAPTION_COLOR)
	column.add_child(_byline)
	column.add_child(page_label("Colocar no relatório:", 17, CAPTION_COLOR))
	column.add_child(build_tool_grid())
	column.add_child(page_label("As partes que já vêm escritas são só ideias. Tire as que não quiser no ×, e escreva do seu jeito.", 15, CAPTION_COLOR))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)
	_status_label = page_label("", 16, CAPTION_COLOR)
	column.add_child(_status_label)
	column.add_child(build_footer_buttons())
	return column


func build_tool_grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.add_child(tool_button("+ Parágrafo", func(): insert_block({"type": "text", "text": ""})))
	grid.add_child(tool_button("+ Título", func(): insert_block({"type": "heading", "text": ""})))
	grid.add_child(tool_button("+ Imagem", func(): _image_picker.popup_centered_ratio(0.7)))
	grid.add_child(tool_button("Abrir o Paint", _on_open_paint_pressed))
	_voice_button = tool_button("Gravar voz", _on_voice_button_pressed)
	grid.add_child(_voice_button)
	grid.add_child(tool_button("+ Acertei?", func(): insert_block({"type": "result", "value": ""})))
	return grid


func tool_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 17)
	button.pressed.connect(action)
	return button


func build_footer_buttons() -> HBoxContainer:
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	footer.add_child(tool_button("Carta", _on_letter_button_pressed))
	_cancel_button = tool_button("Cancelar", close_report_desk)
	footer.add_child(_cancel_button)
	_submit_button = tool_button("Entregar", submit_report_form)
	_submit_button.theme_type_variation = "PrimaryButton"
	footer.add_child(_submit_button)
	return footer


func build_writing_page() -> ScrollContainer:
	_editor_scroll = ScrollContainer.new()
	_editor_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_editor = ReportBlockEditor.new()
	_editor.blocks_changed.connect(func(): show_desk_status("", CAPTION_COLOR))
	_editor_scroll.add_child(_editor)
	return _editor_scroll


func build_image_picker() -> FileDialog:
	var picker := FileDialog.new()
	picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.use_native_dialog = true
	picker.filters = PackedStringArray(ReportMediaCapture.IMAGE_FILE_FILTERS)
	picker.title = "Escolha o desenho ou a foto"
	picker.file_selected.connect(attach_image_file)
	return picker


static func page_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(390, 0)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func open_report_desk(missions: Array) -> void:
	_missions = missions
	_mission_picker.clear()
	_mission_picker.add_item(FREE_MISSION_LABEL)
	for mission in missions:
		_mission_picker.add_item(mission.get("titulo", "Missão"))
	start_new_report("")
	_desk_root.visible = true
	is_desk_open = true
	_editor.focus_first_paragraph()


## Vem da cena da missão: a mesa já abre na missão, com a hipótese que ela escolheu na conversa.
func open_report_desk_for_mission(missions: Array, mission_id: String, hypothesis: String) -> void:
	open_report_desk(missions)
	for mission_index in missions.size():
		if missions[mission_index].get("id", "") == mission_id:
			_mission_picker.select(mission_index + 1)
	start_new_report(hypothesis)


func start_new_report(hypothesis: String) -> void:
	var today := Time.get_datetime_string_from_system(true)
	_byline.text = "Escrito por %s em %s" % [SchoolCore.school_state.get("student", {}).get("name", "Exploradora"), HouseCloseupEntries.format_day(today)]
	_editor.set_blocks(ReportBlocks.suggested_blocks(hypothesis))
	_report_delivered = false
	_submit_button.disabled = false
	_cancel_button.text = "Cancelar"
	show_desk_status("", CAPTION_COLOR)


func insert_block(block: Dictionary) -> void:
	var row: Control = _editor.add_block(block)
	if block.get("type", "") in ["text", "heading"]:
		row.get_child(0).grab_focus()
	await get_tree().process_frame
	_editor_scroll.ensure_control_visible(row)


## Preenche o relatório sem a interface (teste automático): `missionIndex` e `blocks`.
func fill_report_form(fields: Dictionary) -> void:
	_mission_picker.select(int(fields.get("missionIndex", 0)))
	_editor.set_blocks(fields.get("blocks", []))


## Primeiro parágrafo escrito (a hipótese, quando vem da cena da missão).
func first_paragraph_text() -> String:
	for block in _editor.payload_blocks():
		if block.get("type", "") == "text":
			return str(block.get("text", ""))
	return ""


func build_report_payload() -> Dictionary:
	var payload := {"blocks": _editor.payload_blocks()}
	var mission_index := _mission_picker.selected - 1
	if mission_index >= 0 and mission_index < _missions.size():
		var mission: Dictionary = _missions[mission_index]
		payload.merge({"missionId": mission.get("id", ""), "missionTitle": mission.get("titulo", ""), "category": mission.get("categoria", ""),
			"categoryNome": mission.get("categoriaNome", ""), "icone": mission.get("icone", "")})
	return payload


## Entrega o relatório pelo núcleo. Devolve a resposta do núcleo (`report`, `newlyUnlockedBadges`) ou `{"error": ...}`.
func submit_report_form() -> Dictionary:
	if _report_delivered:
		return {"error": "Este relatório já foi entregue."}
	if not _editor.has_written_text():
		show_desk_status("Escreva pelo menos um parágrafo antes de entregar.", ERROR_COLOR)
		return {"error": "relatório sem texto"}
	var payload := build_report_payload()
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
	insert_block({"type": "image", "dataUrl": attached["data_url"]})


func _on_letter_button_pressed() -> void:
	if has_unsaved_report_text():
		show_desk_status("Entregue ou cancele o relatório antes de escrever uma carta.", CAPTION_COLOR)
		return
	close_report_desk()
	letter_requested.emit()


func _on_open_paint_pressed() -> void:
	var paint_error := ReportMediaCapture.open_windows_paint()
	var hint := "Desenhe no Paint, salve o arquivo e depois toque em \"+ Imagem\"."
	show_desk_status(paint_error if paint_error != "" else hint, ERROR_COLOR if paint_error != "" else CAPTION_COLOR)


func _on_voice_button_pressed() -> void:
	if _voice_recorder.is_recording:
		_voice_recorder.stop_voice_recording()
		return
	_voice_recorder.start_voice_recording()
	_voice_button.text = "Parar gravação"


func _on_voice_recording_stopped(recording: AudioStreamWAV) -> void:
	_voice_button.text = "Gravar voz"
	var converted := ReportMediaCapture.voice_recording_as_data_url(recording)
	if converted.has("error"):
		show_desk_status(converted["error"], ERROR_COLOR)
		return
	insert_block({"type": "audio", "dataUrl": converted["data_url"]})
	show_desk_status("Gravação de %.0f s colocada no relatório." % recording.get_length(), CAPTION_COLOR)


func _process(_delta: float) -> void:
	if is_desk_open and _voice_recorder.is_recording:
		show_desk_status("Gravando… %.0f s" % _voice_recorder.recorded_seconds(), CAPTION_COLOR)


func has_unsaved_report_text() -> bool:
	return not _report_delivered and _editor.has_written_text()


func close_report_desk() -> void:
	_voice_recorder.stop_voice_recording()
	_desk_root.visible = false
	is_desk_open = false
	desk_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not is_desk_open or not event.is_action_pressed("ui_cancel"):
		return
	if has_unsaved_report_text():
		show_desk_status("Para sair sem entregar, toque em Cancelar.", CAPTION_COLOR)
	else:
		close_report_desk()
	get_viewport().set_input_as_handled()
