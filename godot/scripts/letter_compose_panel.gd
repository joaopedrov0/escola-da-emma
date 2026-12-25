extends CanvasLayer
## Mesa de escrita, modo carta, no jeito do app antigo: à esquerda a gaveta de escolhas (para quem,
## papel, tinta, letra, selo e adesivos, em ladrilhos que mostram cada coisa); à direita a própria
## folha, em que ela escreve o assunto e o texto e cola os adesivos. "Lacrar a carta" grava pelo núcleo; a folha dobra, entra no
## envelope lacrado e o envelope voa para fora da cena. Itens presos dizem como soltar. Fechar (Esc)
## guarda a carta como rascunho, que volta quando ela escreve de novo para a mesma pessoa.

signal compose_closed

const GameTheme = preload("res://scripts/game_theme.gd")
const LetterCatalog = preload("res://scripts/letter_catalog.gd")
const MailConversations = preload("res://scripts/mail_conversations.gd")
const LetterWritingSheet = preload("res://scripts/letter_writing_sheet.gd")
const LetterChoiceTiles = preload("res://scripts/letter_choice_tiles.gd")
const EnvelopeArt = preload("res://scripts/envelope_art.gd")
const DeskDrafts = preload("res://scripts/desk_drafts.gd")
const DeskQuestion = preload("res://scripts/desk_question.gd")
const KeyHint = preload("res://scripts/key_hint.gd")
const DRAFT_PREFIX := "carta-"
## A partir de quantas letras faltando a mesa mostra a conta.
const COUNT_FROM := 60
const CARD_SIZE := Vector2(1200, 690)
const DRAWER_WIDTH := 300.0
const DRAWER_COLOR := Color("24160b")
const ERROR_COLOR := Color("ffb4a8")
const SUCCESS_COLOR := Color("b8e6a8")
const HINT_COLOR := Color("d9c3a0")
## Abas da gaveta: chave em `_choice` e o nome no botão.
const TABS := [["to", "Para"], ["paper", "Papel"], ["ink", "Tinta"], ["font", "Letra"], ["stamp", "Selo"], ["sticker", "Adesivos"]]
const TAB_SOUNDS := {"paper": "paper_focus", "ink": "ink", "font": "paper_rub", "stamp": "paper_rub", "to": "paper_focus", "sticker": "paper_rub"}

var is_compose_open := false

var _compose_root: Control
var _tab := "to"
var _tab_group := ButtonGroup.new()
var _tile_group := ButtonGroup.new()
var _tile_grid: GridContainer
var _drawer_hint: Label
var _sheet_stage: Control
var _sheet
var _envelope
var _status_label: Label
var _send_button: Button
var _recipients: Array = []
var _choice := {}
var _letter_sent := false
var _send_tween: Tween
var _question
## O rascunho que a mesa abriu, para apagar se ela trocar para quem escreve antes de fechar.
var _draft_key := ""


func _ready() -> void:
	layer = 11
	_compose_root = Control.new()
	_compose_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_compose_root)
	_compose_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim_backdrop := ColorRect.new()
	dim_backdrop.color = Color(0, 0, 0, 0.55)
	_compose_root.add_child(dim_backdrop)
	dim_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center_box := CenterContainer.new()
	_compose_root.add_child(center_box)
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_box.add_child(build_compose_card())
	_question = DeskQuestion.new()
	_compose_root.add_child(_question)
	_compose_root.visible = false


func build_compose_card() -> PanelContainer:
	var compose_card := PanelContainer.new()
	compose_card.custom_minimum_size = CARD_SIZE
	var card_style := GameTheme.flat_box(GameTheme.WOOD, 18, 18, 18)
	card_style.set_border_width_all(4)
	card_style.border_color = GameTheme.GOLD_SHADOW
	compose_card.add_theme_stylebox_override("panel", card_style)
	var body_row := HBoxContainer.new()
	body_row.add_theme_constant_override("separation", 22)
	compose_card.add_child(body_row)
	body_row.add_child(build_choice_drawer())
	body_row.add_child(build_writing_column())
	return compose_card


func build_choice_drawer() -> PanelContainer:
	var drawer := PanelContainer.new()
	drawer.custom_minimum_size = Vector2(DRAWER_WIDTH, 0)
	drawer.add_theme_stylebox_override("panel", GameTheme.flat_box(DRAWER_COLOR, 14, 12, 12))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	drawer.add_child(column)
	column.add_child(build_cream_label("Escrever uma carta", 26, GameTheme.CREAM))
	column.add_child(build_tab_row())
	var tile_scroll := ScrollContainer.new()
	tile_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tile_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(tile_scroll)
	_tile_grid = GridContainer.new()
	_tile_grid.columns = 2
	_tile_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tile_grid.add_theme_constant_override("h_separation", 8)
	_tile_grid.add_theme_constant_override("v_separation", 8)
	tile_scroll.add_child(_tile_grid)
	_drawer_hint = build_cream_label("", 18, HINT_COLOR)
	_drawer_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_drawer_hint)
	return drawer


func build_tab_row() -> GridContainer:
	var tab_row := GridContainer.new()
	tab_row.columns = 3
	tab_row.add_theme_constant_override("h_separation", 4)
	tab_row.add_theme_constant_override("v_separation", 4)
	for tab in TABS:
		var tab_button := Button.new()
		tab_button.text = tab[1]
		tab_button.toggle_mode = true
		tab_button.button_group = _tab_group
		tab_button.focus_mode = Control.FOCUS_NONE
		tab_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab_button.add_theme_font_size_override("font_size", 18)
		tab_button.add_theme_stylebox_override("pressed", GameTheme.flat_box(GameTheme.GOLD, 8, 4, 6))
		tab_button.add_theme_color_override("font_pressed_color", GameTheme.INK)
		tab_button.pressed.connect(show_choice_tab.bind(tab[0]))
		tab_row.add_child(tab_button)
	return tab_row


func build_writing_column() -> VBoxContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 10)
	_sheet_stage = Control.new()
	_sheet_stage.custom_minimum_size = LetterWritingSheet.SHEET_SIZE + Vector2(12, 12)
	_sheet_stage.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_sheet_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_sheet_stage)
	_sheet = LetterWritingSheet.new()
	_sheet.letter_text_changed.connect(_on_sheet_changed)
	_sheet.text_limit_reached.connect(func(): show_compose_status("A carta chegou ao tamanho máximo (%d letras). Para contar mais, mande esta e escreva outra." % LetterWritingSheet.TEXT_LIMIT, ERROR_COLOR))
	_sheet_stage.add_child(_sheet)
	_envelope = EnvelopeArt.new()
	_envelope.visible = false
	_sheet_stage.add_child(_envelope)
	column.add_child(build_compose_buttons())
	return column


func build_compose_buttons() -> HBoxContainer:
	var button_row := HBoxContainer.new()
	button_row.add_theme_constant_override("separation", 10)
	_status_label = build_cream_label("", 18, HINT_COLOR)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button_row.add_child(_status_label)
	var restart_button := Button.new()
	restart_button.text = "Começar de novo"
	restart_button.pressed.connect(ask_to_start_over)
	button_row.add_child(restart_button)
	_send_button = Button.new()
	_send_button.text = "Lacrar a carta"
	_send_button.theme_type_variation = "PrimaryButton"
	_send_button.pressed.connect(send_composed_letter)
	button_row.add_child(_send_button)
	for row_button in [restart_button, _send_button]:
		row_button.add_theme_font_size_override("font_size", 20)
		row_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var esc_hint := KeyHint.make(["Esc"], "fechar", close_letter_compose)
	esc_hint.inline = true
	button_row.add_child(esc_hint)
	return button_row


func build_cream_label(text: String, font_size: int, font_color: Color) -> Label:
	var cream_label := Label.new()
	cream_label.text = text
	cream_label.add_theme_font_size_override("font_size", font_size)
	cream_label.add_theme_color_override("font_color", font_color)
	return cream_label


## `recipient_id` vazio começa no primeiro personagem; o correio passa o da conversa aberta.
func open_letter_compose(recipient_id := "") -> void:
	var state: Dictionary = SchoolCore.school_state
	_recipients = LetterCatalog.list_letter_recipients(state)
	var first_recipient: String = _recipients[0]["id"] if not _recipients.is_empty() else LetterCatalog.MENTOR_FALLBACK_ID
	_choice = {"to": recipient_id if recipient_id != "" else first_recipient,
		"paper": LetterCatalog.DEFAULT_PAPER, "ink": "", "font": "", "stamp": first_unlocked_stamp_id(state)}
	_sheet.subject_input.text = ""
	_sheet.body_input.text = ""
	_sheet.set_stickers([])
	_draft_key = ""
	var draft := DeskDrafts.newest_draft(DRAFT_PREFIX) if recipient_id == "" else {"key": DRAFT_PREFIX + recipient_id, "data": DeskDrafts.load_draft(DRAFT_PREFIX + recipient_id)}
	restore_letter_draft(draft.get("key", ""), draft.get("data", {}))
	_sheet.scale = Vector2.ONE
	_sheet.position = Vector2.ZERO
	_letter_sent = false
	_send_button.disabled = false
	show_compose_status("", HINT_COLOR)
	_envelope.visible = false
	_compose_root.visible = true
	is_compose_open = true
	show_choice_tab("to")
	refresh_letter_sheet()
	_sheet.body_input.grab_focus()


## Traz de volta a carta que ela deixou ao fechar a mesa (quem, papel, texto e adesivos).
func restore_letter_draft(key: String, draft: Dictionary) -> void:
	if str(draft.get("bodyText", "")) == "" and str(draft.get("subject", "")) == "" and draft.get("stickers", []).is_empty():
		return
	_choice.merge(draft.get("choice", {}), true)
	_sheet.subject_input.text = str(draft.get("subject", ""))
	_sheet.body_input.text = str(draft.get("bodyText", ""))
	_sheet.set_stickers(draft.get("stickers", []))
	_draft_key = key


## Guarda a carta ainda não lacrada (ou apaga o rascunho, se a folha está vazia ou a carta foi enviada).
func save_letter_draft() -> void:
	DeskDrafts.delete_draft(_draft_key)
	_draft_key = ""
	if _letter_sent or (_sheet.body_input.text.strip_edges() == "" and _sheet.subject_input.text.strip_edges() == "" and _sheet.stickers().is_empty()):
		return
	_draft_key = DRAFT_PREFIX + str(_choice.get("to", ""))
	DeskDrafts.save_draft(_draft_key, {"choice": _choice, "subject": _sheet.subject_input.text, "bodyText": _sheet.body_input.text, "stickers": _sheet.stickers()})


func ask_to_start_over() -> void:
	if not has_unsent_letter_text() and _sheet.stickers().is_empty():
		start_over()
		return
	_question.ask("Apagar esta carta e começar outra do zero?", "apagar e começar de novo", "continuar escrevendo", start_over)


func start_over() -> void:
	DeskDrafts.delete_draft(_draft_key)
	var recipient: String = _choice.get("to", "")
	open_letter_compose(recipient)


## Avisa quando falta pouco para o tamanho máximo, para o texto não ser cortado de surpresa.
func _on_sheet_changed() -> void:
	var left: int = LetterWritingSheet.TEXT_LIMIT - _sheet.body_input.text.length()
	show_compose_status(("Faltam %d letras para o tamanho máximo da carta." % left) if left <= COUNT_FROM else "", HINT_COLOR)


func first_unlocked_stamp_id(state: Dictionary) -> String:
	for stamp in LetterCatalog.catalog_of(state).get("stamps", []):
		if LetterCatalog.is_unlocked(stamp.get("unlock"), state):
			return stamp.get("id", "")
	return ""


## Monta os ladrilhos da aba: `[id, prévia, nome, regra de desbloqueio]` de cada opção.
func show_choice_tab(tab: String) -> void:
	_tab = tab
	_drawer_hint.text = ""
	for tab_index in TABS.size():
		_tab_group.get_buttons()[tab_index].set_pressed_no_signal(TABS[tab_index][0] == tab)
	for old_tile in _tile_grid.get_children():
		old_tile.queue_free()
	var state: Dictionary = SchoolCore.school_state
	for option in list_tab_options(tab, state):
		var locked := not LetterCatalog.is_unlocked(option[3], state)
		var tile := LetterChoiceTiles.build_tile(option[1], option[2], locked, _tile_group)
		tile.button_pressed = _choice.get(tab, "") == option[0]
		tile.pressed.connect(pick_choice.bind(tab, option[0], option[3]))
		_tile_grid.add_child(tile)


func list_tab_options(tab: String, state: Dictionary) -> Array:
	var catalog := LetterCatalog.catalog_of(state)
	var paper: String = _choice.get("paper", LetterCatalog.DEFAULT_PAPER)
	match tab:
		"to":
			return _recipients.map(func(recipient): return [recipient["id"], LetterChoiceTiles.recipient_preview(recipient["id"], state), recipient["name"], null])
		"paper":
			return catalog.get("papers", {}).keys().map(func(id): return [id, LetterChoiceTiles.paper_preview(id), catalog["papers"][id].get("label", id), catalog["papers"][id].get("unlock")])
		"ink":
			var inks: Array = [["", LetterChoiceTiles.ink_preview(LetterCatalog.ink_color("", paper, state)), "Do papel", null]]
			return inks + catalog.get("inks", {}).keys().map(func(id): return [id, LetterChoiceTiles.ink_preview(LetterCatalog.ink_color(id, paper, state)), catalog["inks"][id].get("label", id), catalog["inks"][id].get("unlock")])
		"font":
			var fonts: Array = [["", LetterChoiceTiles.font_preview(LetterCatalog.handwriting_font("", paper, state)), "Do papel", null]]
			return fonts + catalog.get("fonts", {}).keys().map(func(id): return [id, LetterChoiceTiles.font_preview(LetterCatalog.handwriting_font(id, paper, state)), catalog["fonts"][id].get("label", id), catalog["fonts"][id].get("unlock")])
		"sticker":
			return catalog.get("stickers", {}).keys().map(func(id): return [id, LetterChoiceTiles.sticker_preview(id), catalog["stickers"][id].get("label", id), catalog["stickers"][id].get("unlock")])
	return catalog.get("stamps", []).map(func(stamp): return [stamp.get("id", ""), LetterChoiceTiles.stamp_preview(Color(stamp.get("wax", "#a3262a"))), stamp.get("title", ""), stamp.get("unlock")])


func pick_choice(tab: String, option_id: String, unlock) -> void:
	var state: Dictionary = SchoolCore.school_state
	if not LetterCatalog.is_unlocked(unlock, state):
		show_choice_tab(tab)
		_drawer_hint.text = "Ainda está presa. Para soltar: %s." % LetterCatalog.describe_unlock(unlock, state)
		return
	if tab == "sticker":
		stick_sticker(option_id)
		return
	_choice[tab] = option_id
	GameSound.play_sound(TAB_SOUNDS.get(tab, "paper_focus"))
	refresh_letter_sheet()


## Adesivos não são uma escolha só: cada clique cola mais um na folha, até o máximo.
func stick_sticker(sticker_id: String) -> void:
	var stuck: bool = _sheet.add_sticker(sticker_id)
	show_choice_tab("sticker")
	if stuck:
		GameSound.play_sound("paper_rub")
		_drawer_hint.text = "Colado! Arraste na folha para mudar de lugar; um clique no adesivo descola."
	else:
		_drawer_hint.text = "A carta já tem %d adesivos, o máximo. Clique num deles na folha para descolar." % LetterWritingSheet.MAX_STICKERS


func build_letter_payload() -> Dictionary:
	var stamp := LetterCatalog.find_stamp(_choice.get("stamp", ""), SchoolCore.school_state)
	var payload := {
		"toCharacterId": _choice.get("to", LetterCatalog.MENTOR_FALLBACK_ID), "subject": _sheet.subject_input.text.strip_edges(),
		"bodyText": _sheet.body_input.text.strip_edges(), "paperStyle": _choice.get("paper", LetterCatalog.DEFAULT_PAPER),
		"stampId": stamp.get("id", ""), "stampTitle": stamp.get("title", ""), "stickers": _sheet.stickers(), "freeForm": true,
	}
	for pair in [["inkId", "ink"], ["fontId", "font"]]:
		if _choice.get(pair[1], "") != "":
			payload[pair[0]] = _choice[pair[1]]
	return payload


func refresh_letter_sheet() -> void:
	if _letter_sent:
		return
	var state: Dictionary = SchoolCore.school_state
	var payload := build_letter_payload()
	var profile := LetterCatalog.character_letter_profile(payload["toCharacterId"], state)
	var stamp := LetterCatalog.find_stamp(payload["stampId"], state)
	_sheet.dress_sheet({"paper": payload["paperStyle"], "ink": payload.get("inkId", ""), "font": payload.get("fontId", ""),
		"greeting": "", "signature": "", "placeholder": "Escreva aqui a sua carta para %s: o oi, o que quiser contar, a despedida e o seu nome." % profile.get("addressName", "o personagem"),
		"wax": str(stamp.get("wax", "#a3262a")), "seal_emblem": str(stamp.get("emblem", "lupa")), "seed": "nova",
		"date": MailConversations.long_date(Time.get_datetime_string_from_system(false, true))}, state)


## Envia pelo núcleo. Devolve `{"letter": ...}` ou `{"error": ...}`.
func send_composed_letter() -> Dictionary:
	if _letter_sent:
		return {"error": "Esta carta já foi enviada."}
	var payload := build_letter_payload()
	if payload["bodyText"] == "":
		show_compose_status("Escreva a sua carta antes de lacrar.", ERROR_COLOR)
		return {"error": "carta vazia"}
	var response = JSON.parse_string(SchoolCore.core.create_letter(JSON.stringify(payload))) if SchoolCore.is_core_open() else {"error": SchoolCore.open_error}
	if not response is Dictionary or response.has("error"):
		show_compose_status("Não deu para enviar: %s" % (response.get("error", "?") if response is Dictionary else "?"), ERROR_COLOR)
		return response if response is Dictionary else {"error": "resposta inválida"}
	_letter_sent = true
	_send_button.disabled = true
	DeskDrafts.delete_draft(_draft_key)
	_draft_key = ""
	SchoolCore.reload_school_state()
	var recipient_name: String = LetterCatalog.character_letter_profile(payload["toCharacterId"], SchoolCore.school_state).get("addressName", "")
	show_compose_status("Carta enviada para %s! A resposta chega na caixa de correio da entrada." % recipient_name, SUCCESS_COLOR)
	play_send_animation(Color(LetterCatalog.find_stamp(payload["stampId"], SchoolCore.school_state).get("wax", "#a3262a")), recipient_name)
	return response


## Folha dobra em três, entra no envelope lacrado e o envelope voa para fora.
func play_send_animation(wax_color: Color, recipient_name: String) -> void:
	_envelope.paint_envelope("kraft", wax_color)
	_envelope.label_envelope(recipient_name, false)
	_envelope.position = Vector2((_sheet_stage.size.x - _envelope.size.x) / 2, _sheet_stage.size.y * 0.35)
	_envelope.modulate.a = 0.0
	_envelope.visible = true
	_send_tween = create_tween()
	GameSound.play_sound("paper_fold")
	for fold_scale in [0.67, 0.34, 0.02]:
		_send_tween.tween_property(_sheet, "scale:y", fold_scale, 0.18).set_trans(Tween.TRANS_SINE)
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
	return not _letter_sent and _sheet.body_input.text.strip_edges() != ""


## Preenche a carta sem a interface (teste automático).
func fill_letter_form(fields: Dictionary) -> void:
	if fields.has("toCharacterId"):
		_choice["to"] = fields["toCharacterId"]
	_sheet.subject_input.text = fields.get("subject", "")
	_sheet.body_input.text = fields.get("bodyText", "")
	for sticker_id in fields.get("stickers", []):
		_sheet.add_sticker(sticker_id)
	show_choice_tab(_tab)
	refresh_letter_sheet()


func close_letter_compose() -> void:
	finish_send_animation()
	_question.answer_no()
	save_letter_draft()
	_compose_root.visible = false
	is_compose_open = false
	compose_closed.emit()


## Esc fecha e guarda o rascunho (com a pergunta aberta, Esc só fecha a pergunta).
func _unhandled_input(event: InputEvent) -> void:
	if not is_compose_open or _question.is_open or not event.is_action_pressed("ui_cancel"):
		return
	close_letter_compose()
	get_viewport().set_input_as_handled()


## Fechar a janela do jogo com a carta aberta também guarda o rascunho.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_compose_open:
		save_letter_draft()
