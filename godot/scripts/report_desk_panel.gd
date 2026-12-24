extends CanvasLayer
## Mesa de escrita: o relatório é escrito no mesmo livro aberto da estante, como um documento.
## A barra de cima tem a missão, título/texto e o que dá para colocar (desenho, Paint, voz,
## "acertei?"); embaixo ficam as páginas e os botões de entregar. O relatório já começa com os
## títulos sugeridos (hipótese, teste, descoberta), que ela usa, troca ou apaga como qualquer texto.
## Entregar grava pelo núcleo, que dá as medalhas e o título. Fechar (Esc) guarda o rascunho, que
## volta quando ela abre a mesa de novo; "Começar de novo" pergunta antes de apagar. Um relatório só
## com desenho ou voz também vale, mas a mesa pergunta antes se ela quer mandar sem escrever.

signal desk_closed
## A aluna pediu para trocar o relatório pela carta (mesma mesa).
signal letter_requested

const GameTheme = preload("res://scripts/game_theme.gd")
const ReportBlocks = preload("res://scripts/report_blocks.gd")
const ReportBlockEditor = preload("res://scripts/report_block_editor.gd")
const ReportMediaCapture = preload("res://scripts/report_media_capture.gd")
const VoiceRecorder = preload("res://scripts/voice_recorder.gd")
const HouseCloseupEntries = preload("res://scripts/house_closeup_entries.gd")
const DeskDrafts = preload("res://scripts/desk_drafts.gd")
const DeskQuestion = preload("res://scripts/desk_question.gd")
const KeyHint = preload("res://scripts/key_hint.gd")
const DeliveredCard = preload("res://scripts/report_delivered_card.gd")
const PaintSheetWatcher = preload("res://scripts/paint_sheet_watcher.gd")
const DRAFT_PREFIX := "relatorio-"
const FREE_MISSION_LABEL := "Descoberta livre (sem missão)"
const PAGE_COLOR := Color("f6ecd6")
## Os avisos ficam embaixo do livro, sobre o fundo escuro: cores claras para dar para ler.
const CAPTION_COLOR := Color("f6ecd6")
const ERROR_COLOR := Color("ffb4a6")
const SUCCESS_COLOR := Color("bfe8a8")

var is_desk_open := false

var _desk_root: Control
var _mission_picker: OptionButton
var _style_buttons := {}
var _editor
var _page_label: Label
var _page_buttons: Array = []
var _status_label: Label
## Cartão "Relatório entregue!" por cima do livro: fora da fileira de botões, para ela não crescer.
var _delivered_card
var _question
var _paint_watcher
## A linha do desenho que veio do Paint, para trocar quando ela salvar de novo.
var _paint_row: Control
## O rascunho que a mesa abriu, para apagar se ela mudar de missão antes de fechar.
var _draft_key := ""
var _submit_button: Button
var _restart_button: Button
var _voice_button: Button
var _image_picker: FileDialog
var _voice_recorder
var _missions: Array = []
var _report_delivered := false
var _byline := ""


func _ready() -> void:
	layer = 11
	_voice_recorder = VoiceRecorder.new()
	add_child(_voice_recorder)
	_voice_recorder.recording_stopped.connect(_on_voice_recording_stopped)
	_paint_watcher = PaintSheetWatcher.new()
	add_child(_paint_watcher)
	_paint_watcher.drawing_saved.connect(_on_paint_drawing_saved)
	_desk_root = Control.new()
	_desk_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_desk_root)
	_desk_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim_backdrop := ColorRect.new()
	dim_backdrop.color = Color(0, 0, 0, 0.6)
	_desk_root.add_child(dim_backdrop)
	dim_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center_box := CenterContainer.new()
	_desk_root.add_child(center_box)
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	center_box.add_child(column)
	column.add_child(build_toolbar())
	_editor = ReportBlockEditor.new()
	_editor.blocks_changed.connect(func(): show_desk_status("", CAPTION_COLOR))
	_editor.spread_changed.connect(_on_spread_changed)
	_editor.focused_type_changed.connect(show_focused_type)
	column.add_child(_editor)
	column.add_child(build_footer())
	column.add_child(_status_label)
	column.move_child(_status_label, column.get_child_count() - 2)
	_delivered_card = DeliveredCard.new()
	_delivered_card.add_key_hints(start_over, close_report_desk)
	_desk_root.add_child(_delivered_card)
	_question = DeskQuestion.new()
	_desk_root.add_child(_question)
	_image_picker = build_image_picker()
	add_child(_image_picker)
	_desk_root.visible = false


## Barra de ferramentas do documento: missão | Título, Texto | Desenho, Paint, Voz, Acertei?
func build_toolbar() -> PanelContainer:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", GameTheme.flat_box(PAGE_COLOR, 10, 10, 3))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	bar.add_child(row)
	_mission_picker = OptionButton.new()
	_mission_picker.custom_minimum_size.x = 320
	_mission_picker.fit_to_longest_item = false
	_mission_picker.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_mission_picker.add_theme_font_size_override("font_size", 18)
	_mission_picker.item_selected.connect(func(_index): refresh_page_header())
	row.add_child(_mission_picker)
	row.add_child(VSeparator.new())
	for style in [["heading", "Título"], ["text", "Texto"]]:
		_style_buttons[style[0]] = toolbar_button(style[1], _editor_set_type.bind(style[0]))
		_style_buttons[style[0]].toggle_mode = true
		row.add_child(_style_buttons[style[0]])
	row.add_child(VSeparator.new())
	row.add_child(toolbar_button("Desenho ou foto", func(): _image_picker.popup_centered_ratio(0.7)))
	row.add_child(toolbar_button("Abrir o Paint", _on_open_paint_pressed))
	_voice_button = toolbar_button("Gravar voz", _on_voice_button_pressed)
	row.add_child(_voice_button)
	row.add_child(toolbar_button("Acertei?", func(): insert_block({"type": "result", "value": ""})))
	return bar


func toolbar_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = "ToolbarButton"
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 18)
	button.pressed.connect(action)
	return button


func _editor_set_type(block_type: String) -> void:
	_editor.set_focused_type(block_type)
	show_focused_type(block_type)


## Marca Título ou Texto conforme o bloco em que ela está.
func show_focused_type(block_type: String) -> void:
	for style in _style_buttons:
		_style_buttons[style].set_pressed_no_signal(style == block_type)
		_style_buttons[style].disabled = not block_type in ["heading", "text"]


## Embaixo do livro: virar páginas, o aviso da mesa e os botões de sair e entregar.
func build_footer() -> HBoxContainer:
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	_page_buttons = [footer_button("<", _editor_turn.bind(-1)), footer_button(">", _editor_turn.bind(1))]
	footer.add_child(_page_buttons[0])
	_page_label = status_label(170)
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_child(_page_label)
	footer.add_child(_page_buttons[1])
	## O aviso da mesa fica numa linha só dele, entre o livro e os botões (a mesa o coloca lá).
	_status_label = status_label(0)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	footer.add_child(footer_button("Escrever carta", _on_letter_button_pressed))
	_restart_button = footer_button("Começar de novo", ask_to_start_over)
	footer.add_child(_restart_button)
	_submit_button = footer_button("Entregar", ask_before_delivering)
	_submit_button.theme_type_variation = "PrimaryButton"
	footer.add_child(_submit_button)
	var esc_hint := KeyHint.make(["Esc"], "fechar", close_report_desk)
	esc_hint.inline = true
	footer.add_child(esc_hint)
	return footer


func _editor_turn(step: int) -> void:
	_editor.show_spread(_editor.current_spread() + step)


func footer_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 18)
	button.custom_minimum_size.y = 40
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(action)
	return button


static func status_label(width: float) -> Label:
	var label := Label.new()
	label.custom_minimum_size.x = width
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", CAPTION_COLOR)
	return label


func _on_spread_changed(spread: int, spread_count: int) -> void:
	var first_page := spread * 2 + 1
	_page_label.text = "páginas %d e %d de %d" % [first_page, first_page + 1, spread_count * 2]
	_page_buttons[0].disabled = spread == 0
	_page_buttons[1].disabled = spread >= spread_count - 1


func build_image_picker() -> FileDialog:
	var picker := FileDialog.new()
	picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.use_native_dialog = true
	picker.filters = PackedStringArray(ReportMediaCapture.IMAGE_FILE_FILTERS)
	picker.title = "Escolha o desenho ou a foto"
	picker.file_selected.connect(attach_image_file)
	return picker


## Título da missão e "escrito por" no alto da primeira página.
func refresh_page_header() -> void:
	var mission_index := _mission_picker.selected - 1
	var title: String = _missions[mission_index].get("titulo", "Missão") if mission_index >= 0 and mission_index < _missions.size() else "Descoberta livre"
	_editor.set_header(title, _byline)


func open_report_desk(missions: Array) -> void:
	_missions = missions
	_mission_picker.clear()
	_mission_picker.add_item(FREE_MISSION_LABEL)
	for mission in missions:
		_mission_picker.add_item(mission.get("titulo", "Missão"))
	var newest := DeskDrafts.newest_draft(DRAFT_PREFIX)
	if newest.is_empty() or not restore_report_draft(newest["key"], newest["data"]):
		start_new_report("")
	_desk_root.visible = true
	is_desk_open = true
	_editor.focus_first_paragraph()


## Vem da cena da missão: a mesa já abre na missão, com a hipótese que ela escolheu na conversa.
func open_report_desk_for_mission(missions: Array, mission_id: String, hypothesis: String) -> void:
	open_report_desk(missions)
	var key := DRAFT_PREFIX + mission_id
	if _draft_key == key or restore_report_draft(key, DeskDrafts.load_draft(key)):
		return
	select_mission(mission_id)
	start_new_report(hypothesis)
	_editor.focus_first_paragraph()


func select_mission(mission_id: String) -> void:
	_mission_picker.select(0)
	for mission_index in _missions.size():
		if _missions[mission_index].get("id", "") == mission_id:
			_mission_picker.select(mission_index + 1)


## Traz de volta o relatório que ela deixou ao fechar a mesa. Devolve se havia um rascunho.
func restore_report_draft(key: String, draft: Dictionary) -> bool:
	if draft.get("blocks", []).is_empty():
		return false
	select_mission(str(draft.get("missionId", "")))
	start_new_report("")
	_editor.set_blocks(draft["blocks"])
	_draft_key = key
	show_desk_status("O relatório que você estava escrevendo voltou.", CAPTION_COLOR)
	return true


func current_draft_key() -> String:
	var mission_id: String = build_report_payload().get("missionId", "")
	return DRAFT_PREFIX + (mission_id if mission_id != "" else "livre")


## Guarda o que está na mesa (ou apaga o rascunho, se a mesa está vazia ou o relatório foi entregue).
func save_report_draft() -> void:
	DeskDrafts.delete_draft(_draft_key)
	_draft_key = ""
	if not has_report_content():
		return
	_draft_key = current_draft_key()
	DeskDrafts.save_draft(_draft_key, {"missionId": build_report_payload().get("missionId", ""), "blocks": _editor.draft_blocks()})


func ask_to_start_over() -> void:
	if not has_report_content():
		start_over()
		return
	_question.ask("Apagar este relatório e começar outro do zero?", "apagar e começar de novo", "continuar escrevendo", start_over)


func start_over() -> void:
	DeskDrafts.delete_draft(_draft_key)
	_draft_key = ""
	start_new_report("")
	_editor.focus_first_paragraph()


func start_new_report(hypothesis: String) -> void:
	var today := Time.get_datetime_string_from_system(true)
	_byline = "Escrito por %s em %s" % [SchoolCore.school_state.get("student", {}).get("name", "Exploradora"), HouseCloseupEntries.format_day(today)]
	refresh_page_header()
	_editor.set_blocks(ReportBlocks.suggested_blocks(hypothesis))
	_report_delivered = false
	_submit_button.disabled = false
	_restart_button.text = "Começar de novo"
	_paint_watcher.stop_watching()
	_paint_row = null
	_delivered_card.visible = false
	show_desk_status("", CAPTION_COLOR)


func insert_block(block: Dictionary) -> void:
	_editor.add_block(block)
	_editor.relayout()


## Preenche o relatório sem a interface (teste automático): `missionIndex` e `blocks`.
func fill_report_form(fields: Dictionary) -> void:
	_mission_picker.select(int(fields.get("missionIndex", 0)))
	refresh_page_header()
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


## O botão Entregar: sem nada no relatório, avisa; só com desenho ou voz, pergunta antes de mandar.
func ask_before_delivering() -> void:
	if not _report_delivered and not _editor.has_written_text() and _editor.has_media():
		_question.ask("Você não escreveu nada. Quer mandar assim mesmo?", "mandar assim mesmo", "voltar ao relatório", submit_report_form)
		return
	submit_report_form()


## Entrega o relatório pelo núcleo. Devolve a resposta do núcleo (`report`, `newlyUnlockedBadges`) ou `{"error": ...}`.
func submit_report_form() -> Dictionary:
	if _report_delivered:
		return {"error": "Este relatório já foi entregue."}
	if not _editor.has_written_text() and not _editor.has_media():
		show_desk_status("Escreva, desenhe ou grave alguma coisa antes de entregar.", ERROR_COLOR)
		return {"error": "relatório vazio"}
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
	_restart_button.text = "Escrever outro"
	_paint_watcher.stop_watching()
	DeskDrafts.delete_draft(_draft_key)
	_draft_key = ""
	_delivered_card.show_delivery(response, str(SchoolCore.school_state.get("student", {}).get("title", "")))
	get_viewport().gui_release_focus()
	show_desk_status("Relatório entregue!", SUCCESS_COLOR)


func show_desk_status(text: String, color: Color) -> void:
	_status_label.text = text
	_status_label.add_theme_color_override("font_color", color)


func attach_image_file(file_path: String) -> void:
	var attached := ReportMediaCapture.read_image_file_as_data_url(file_path)
	if attached.has("error"):
		show_desk_status(attached["error"], ERROR_COLOR)
		return
	insert_block({"type": "image", "dataUrl": attached["data_url"]})


## Ir para a carta guarda o relatório como rascunho; ele volta quando ela abrir a mesa de novo.
func _on_letter_button_pressed() -> void:
	close_report_desk()
	letter_requested.emit()


func _on_open_paint_pressed() -> void:
	var paint_error: String = _paint_watcher.open_paint_sheet()
	var hint := "Desenhe no Paint e salve (Ctrl+S). O desenho entra aqui sozinho."
	show_desk_status(paint_error if paint_error != "" else hint, ERROR_COLOR if paint_error != "" else CAPTION_COLOR)


func _on_paint_drawing_saved(data_url: String) -> void:
	var block := {"type": "image", "dataUrl": data_url}
	var updated := _paint_row != null and is_instance_valid(_paint_row)
	_paint_row = _editor.replace_row(_paint_row, block) if updated else _editor.add_block(block)
	_editor.relayout()
	show_desk_status("O desenho do Paint mudou aqui também." if updated else "O seu desenho do Paint entrou no relatório!", SUCCESS_COLOR)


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


## Se há algo ainda não entregue na mesa: texto, desenho ou gravação.
func has_report_content() -> bool:
	return not _report_delivered and (_editor.has_written_text() or _editor.has_media())


func close_report_desk() -> void:
	_voice_recorder.stop_voice_recording()
	_paint_watcher.stop_watching()
	_question.answer_no()
	save_report_draft()
	_desk_root.visible = false
	is_desk_open = false
	desk_closed.emit()


## Esc fecha e guarda o rascunho (com a pergunta aberta, Esc só fecha a pergunta). Depois de
## entregar, E começa outro relatório.
func _unhandled_input(event: InputEvent) -> void:
	if not is_desk_open or _question.is_open:
		return
	if event.is_action_pressed("ui_cancel"):
		close_report_desk()
	elif _report_delivered and (event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")):
		start_over()
	else:
		return
	get_viewport().set_input_as_handled()


## Fechar a janela do jogo com a mesa aberta também guarda o rascunho.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_desk_open:
		save_report_draft()

