extends CanvasLayer
## Correio como um app de mensagens: à esquerda, os personagens (com quantas cartas novas cada um
## mandou); à direita, a conversa com o escolhido, das mais antigas (lá em cima) às mais novas. As
## cartas dela ficam à direita; as recebidas, à esquerda. Uma carta nova chega lacrada: tocar nela
## (ou E/Enter) estala o selo, levanta a aba e a carta aparece. Cartas lidas ficam marcadas só
## nesta máquina. "Escrever" abre a carta na mesa já para aquele personagem.

signal mailbox_closed
## Ela quer escrever para este personagem (a casa abre a carta e volta para cá no fim).
signal compose_requested(character_id: String)

const GameTheme = preload("res://scripts/game_theme.gd")
const LetterCatalog = preload("res://scripts/letter_catalog.gd")
const MailConversations = preload("res://scripts/mail_conversations.gd")
const LetterCard = preload("res://scripts/letter_card.gd")
const EnvelopeArt = preload("res://scripts/envelope_art.gd")
const CharacterPortrait = preload("res://scripts/character_portrait.gd")
const KeyHint = preload("res://scripts/key_hint.gd")
const HouseNews = preload("res://scripts/house_news.gd")
const READ_LETTERS_FILE := HouseNews.READ_LETTERS_FILE
const CARD_SIZE := Vector2(1200, 690)
const SIDEBAR_COLOR := Color("24160b")
const HINT_COLOR := Color("d9c3a0")
const ENVELOPE_SCALE := 0.6
## Quadros até as folhas das cartas terminarem de medir o texto (`fit_height_to_text`) e a rolagem valer.
const LETTER_LAYOUT_FRAMES := 4

var is_mailbox_open := false

var _mailbox_root: Control
var _contact_list: VBoxContainer
var _conversation_title: Label
var _write_button: Button
var _thread_scroll: ScrollContainer
var _thread: VBoxContainer
var _conversations: Array = []
var _selected := 0
var _read_letter_ids := {}
var _open_tween: Tween


func _ready() -> void:
	layer = 11
	_mailbox_root = Control.new()
	_mailbox_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_mailbox_root)
	_mailbox_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim_backdrop := ColorRect.new()
	dim_backdrop.color = Color(0, 0, 0, 0.55)
	_mailbox_root.add_child(dim_backdrop)
	dim_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center_box := CenterContainer.new()
	_mailbox_root.add_child(center_box)
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_box.add_child(build_mailbox_card())
	_mailbox_root.visible = false


func build_mailbox_card() -> PanelContainer:
	var mailbox_card := PanelContainer.new()
	mailbox_card.custom_minimum_size = CARD_SIZE
	var card_style := GameTheme.flat_box(GameTheme.WOOD, 18, 18, 18)
	card_style.set_border_width_all(4)
	card_style.border_color = GameTheme.GOLD_SHADOW
	mailbox_card.add_theme_stylebox_override("panel", card_style)
	var body_row := HBoxContainer.new()
	body_row.add_theme_constant_override("separation", 18)
	mailbox_card.add_child(body_row)
	body_row.add_child(build_contact_sidebar())
	body_row.add_child(build_conversation_column())
	return mailbox_card


func build_contact_sidebar() -> PanelContainer:
	var sidebar := PanelContainer.new()
	sidebar.custom_minimum_size = Vector2(290, 0)
	sidebar.add_theme_stylebox_override("panel", GameTheme.flat_box(SIDEBAR_COLOR, 14, 10, 12))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	sidebar.add_child(column)
	column.add_child(cream_label("Correio", 28, GameTheme.GOLD))
	_contact_list = VBoxContainer.new()
	_contact_list.add_theme_constant_override("separation", 6)
	column.add_child(_contact_list)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)
	column.add_child(KeyHint.make_row([KeyHint.make(["↑", "↓"], "trocar de pessoa"),
		KeyHint.make(["E"], "abrir carta nova", open_new_letter),
		KeyHint.make(["Esc"], "fechar", close_mailbox)]))
	return sidebar


func build_conversation_column() -> VBoxContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 10)
	var header := HBoxContainer.new()
	_conversation_title = cream_label("", 26, GameTheme.CREAM)
	_conversation_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_conversation_title)
	_write_button = Button.new()
	_write_button.theme_type_variation = "PrimaryButton"
	_write_button.add_theme_font_size_override("font_size", 18)
	_write_button.pressed.connect(func(): compose_requested.emit(selected_character_id()))
	header.add_child(_write_button)
	column.add_child(header)
	_thread_scroll = ScrollContainer.new()
	_thread_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_thread_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_thread_scroll)
	_thread = VBoxContainer.new()
	_thread.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_thread.add_theme_constant_override("separation", 16)
	_thread_scroll.add_child(_thread)
	return column


static func cream_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func open_mailbox(character_id := "") -> void:
	_read_letter_ids = load_read_letter_ids()
	_conversations = MailConversations.build_conversations(SchoolCore.school_state, _read_letter_ids)
	var wanted := _conversations.map(func(conversation): return conversation["id"]).find(character_id)
	_selected = wanted if wanted >= 0 else 0
	rebuild_contacts()
	_mailbox_root.visible = true
	is_mailbox_open = true
	show_conversation(_selected)


func rebuild_contacts() -> void:
	for old_contact in _contact_list.get_children():
		_contact_list.remove_child(old_contact)
		old_contact.queue_free()
	for index in _conversations.size():
		_contact_list.add_child(build_contact_button(index))


## Linha do personagem: retrato, nome e quantas cartas novas (ou quantas no total).
func build_contact_button(index: int) -> Button:
	var conversation: Dictionary = _conversations[index]
	var contact := Button.new()
	contact.toggle_mode = true
	contact.button_pressed = index == _selected
	contact.focus_mode = Control.FOCUS_NONE
	contact.custom_minimum_size = Vector2(0, 64)
	contact.add_theme_stylebox_override("normal", GameTheme.flat_box(Color(0, 0, 0, 0), 10, 8, 6))
	contact.add_theme_stylebox_override("hover", contact_hover_box())
	contact.add_theme_stylebox_override("pressed", GameTheme.flat_box(Color("4d331b"), 10, 8, 6))
	contact.add_theme_stylebox_override("hover_pressed", GameTheme.flat_box(Color("4d331b"), 10, 8, 6))
	contact.pressed.connect(show_conversation.bind(index))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 10)
	contact.add_child(row)
	var portrait := CharacterPortrait.build_portrait(conversation["id"], "", SchoolCore.school_state, Vector2(52, 52))
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(portrait)
	var unread: int = conversation["unread"]
	var count_text := counted(unread, "carta nova", "cartas novas") if unread > 0 \
		else (counted(conversation["items"].size(), "carta", "cartas") if not conversation["items"].is_empty() else "nenhuma carta ainda")
	if conversation.get("removed", false):
		count_text += " · saiu da escola"
	var names := VBoxContainer.new()
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	names.add_child(cream_label(conversation["name"], 19, GameTheme.CREAM))
	names.add_child(cream_label(count_text, 18, GameTheme.GOLD if unread > 0 else HINT_COLOR))
	row.add_child(names)
	return contact


## "1 carta", "3 cartas novas".
static func counted(count: int, singular: String, plural: String) -> String:
	return "%d %s" % [count, singular if count == 1 else plural]


## Ao passar o mouse, só um contorno, para não parecer que dois personagens estão escolhidos.
static func contact_hover_box() -> StyleBoxFlat:
	var box := GameTheme.flat_box(Color(0, 0, 0, 0), 10, 8, 6)
	box.set_border_width_all(2)
	box.border_color = Color(GameTheme.GOLD, 0.45)
	return box


func selected_character_id() -> String:
	return _conversations[_selected]["id"] if not _conversations.is_empty() else LetterCatalog.MENTOR_FALLBACK_ID


func show_conversation(index: int) -> void:
	finish_envelope_opening()
	_selected = clampi(index, 0, _conversations.size() - 1)
	for contact_index in _contact_list.get_child_count():
		_contact_list.get_child(contact_index).set_pressed_no_signal(contact_index == _selected)
	var conversation: Dictionary = _conversations[_selected]
	_conversation_title.text = "Cartas com %s" % conversation["name"]
	_write_button.text = "Escrever para %s" % conversation["name"]
	_write_button.visible = not conversation.get("removed", false)
	for old_item in _thread.get_children():
		_thread.remove_child(old_item)
		old_item.queue_free()
	if conversation["items"].is_empty():
		_thread.add_child(cream_label("Vocês ainda não trocaram cartas. Que tal escrever a primeira?", 19, HINT_COLOR))
	for item in conversation["items"]:
		_thread.add_child(build_thread_row(item))
	scroll_thread_to_last_letter.call_deferred()


## Rola até a última carta, mostrando a folha a partir da borda de cima (uma carta inteira é mais alta
## que a conversa, e rolar até o fim escondia a saudação).
func scroll_thread_to_last_letter() -> void:
	for _frame in LETTER_LAYOUT_FRAMES:
		await get_tree().process_frame
	if _thread.get_child_count() > 0:
		scroll_to_row(_thread.get_child(_thread.get_child_count() - 1))


func scroll_to_row_after_layout(row: Control) -> void:
	for _frame in LETTER_LAYOUT_FRAMES:
		await get_tree().process_frame
	scroll_to_row(row)


func scroll_to_row(row: Control) -> void:
	_thread_scroll.scroll_vertical = int(row.position.y)


## Linha da conversa: a carta (ou o envelope lacrado, se for nova) encostada no lado de quem escreveu.
func build_thread_row(item: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var content: Control = build_sealed_envelope(item) if item["unread"] else build_letter_card(item)
	row.add_child(content if item["kind"] != "sent" else spacer)
	row.add_child(spacer if item["kind"] != "sent" else content)
	row.set_meta("item", item)
	return row


func build_letter_card(item: Dictionary) -> Control:
	var card = LetterCard.new()
	card.show_letter(MailConversations.letter_writing(item, SchoolCore.school_state), LetterCard.footer_for(item), SchoolCore.school_state, item["kind"] == "sent")
	return card


func build_sealed_envelope(item: Dictionary) -> Control:
	var holder := Button.new()
	holder.flat = true
	holder.custom_minimum_size = EnvelopeArt.ENVELOPE_SIZE * ENVELOPE_SCALE
	holder.tooltip_text = "Abrir a carta"
	var envelope = EnvelopeArt.new()
	envelope.mouse_filter = Control.MOUSE_FILTER_IGNORE
	envelope.scale = Vector2.ONE * ENVELOPE_SCALE
	envelope.pivot_offset = Vector2.ZERO
	var profile := LetterCatalog.character_letter_profile(MailConversations.letter_character(item["letter"]), SchoolCore.school_state)
	envelope.paint_envelope("cream", Color(profile.get("sealColor", "#8c1f2a")))
	envelope.scale = Vector2.ONE * ENVELOPE_SCALE
	envelope.label_envelope(SchoolCore.school_state.get("student", {}).get("name", ""), true)
	holder.add_child(envelope)
	holder.pressed.connect(open_sealed_row.bind(holder))
	return holder


## Estala o selo e levanta a aba; no fim, troca o envelope pela carta aberta e marca como lida.
func open_sealed_row(holder: Control) -> void:
	finish_envelope_opening()
	var row: HBoxContainer = holder.get_parent()
	var item: Dictionary = row.get_meta("item")
	var envelope = holder.get_child(0)
	GameSound.play_sound("paper_rub")
	var seal_x: float = envelope.seal_left.position.x
	_open_tween = create_tween()
	_open_tween.tween_property(envelope.seal_left, "position:x", seal_x - 36, 0.22)
	_open_tween.parallel().tween_property(envelope.seal_right, "position:x", seal_x + 36, 0.22)
	_open_tween.parallel().tween_property(envelope.seal_left, "modulate:a", 0.0, 0.25)
	_open_tween.parallel().tween_property(envelope.seal_right, "modulate:a", 0.0, 0.25)
	_open_tween.tween_property(envelope.flap, "scale:y", -1.0, 0.25)
	_open_tween.tween_callback(replace_envelope_with_letter.bind(row, holder, item))


func replace_envelope_with_letter(row: HBoxContainer, holder: Control, item: Dictionary) -> void:
	GameSound.play_sound("paper_reveal")
	var card := build_letter_card(item)
	row.add_child(card)
	row.move_child(card, holder.get_index())
	row.remove_child(holder)
	holder.queue_free()
	scroll_to_row_after_layout(row)
	item["unread"] = false
	mark_letter_read(item["letter"].get("id", ""))


## Pula a animação até a carta aberta (tecla ou teste automático).
func finish_envelope_opening() -> void:
	if _open_tween and _open_tween.is_valid():
		_open_tween.custom_step(10.0)


## Abre a carta nova mais antiga da conversa aberta (E ou Enter).
func open_next_sealed_letter() -> bool:
	for row in _thread.get_children():
		if row.has_meta("item") and row.get_meta("item")["unread"]:
			open_sealed_row(row.get_child(0) if row.get_meta("item")["kind"] != "sent" else row.get_child(1))
			return true
	return false


## Todos os textos das cartas abertas na conversa (para o teste da casa).
func conversation_texts() -> PackedStringArray:
	var texts := PackedStringArray()
	for row in _thread.get_children():
		for card in row.get_children():
			if card is LetterCard and not card.is_queued_for_deletion():
				texts.append(card.card_text())
	return texts


## Quantos adesivos a última carta da conversa aberta mostra (para o teste da casa).
func last_letter_sticker_count() -> int:
	for row_index in range(_thread.get_child_count() - 1, -1, -1):
		for card in _thread.get_child(row_index).get_children():
			if card is LetterCard and not card.is_queued_for_deletion():
				return card.sticker_count()
	return -1


func mark_letter_read(letter_id: String) -> void:
	if letter_id == "" or _read_letter_ids.has(letter_id):
		return
	_read_letter_ids[letter_id] = true
	save_read_letter_ids()
	var conversation: Dictionary = _conversations[_selected]
	conversation["unread"] = maxi(0, conversation["unread"] - 1)
	var old_contact: Button = _contact_list.get_child(_selected)
	var new_contact := build_contact_button(_selected)
	_contact_list.add_child(new_contact)
	_contact_list.move_child(new_contact, _selected)
	_contact_list.remove_child(old_contact)
	old_contact.queue_free()


func save_read_letter_ids() -> void:
	var registry := FileAccess.open(read_letters_path(), FileAccess.WRITE)
	if registry:
		registry.store_string(JSON.stringify(_read_letter_ids.keys()))


## A carta com este id volta a ser nova quando chegar outra vez (o convite do Diego, depois de um recomeço).
func forget_letter_read(letter_id: String) -> void:
	_read_letter_ids = load_read_letter_ids()
	if _read_letter_ids.erase(letter_id):
		save_read_letter_ids()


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


## E (ou clicar na dica): abre a próxima carta fechada, ou termina a que está abrindo.
func open_new_letter() -> void:
	if not open_next_sealed_letter():
		finish_envelope_opening()


func _unhandled_input(event: InputEvent) -> void:
	if not is_mailbox_open or not event is InputEventKey or not event.pressed:
		return
	if event.is_action_pressed("ui_cancel"):
		close_mailbox()
	elif event.is_action_pressed("move_up") or event.is_action_pressed("move_down"):
		show_conversation(wrapi(_selected + (-1 if event.is_action_pressed("move_up") else 1), 0, _conversations.size()))
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		open_new_letter()
	else:
		return
	get_viewport().set_input_as_handled()
