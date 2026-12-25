extends CanvasLayer
## Cena da missão, aberta no mural: a conversa que os pais escreveram no roteiro (contrato 3.1), com a
## Professora Emma à esquerda e o parceiro à direita. O texto aparece aos poucos (E, Enter ou Espaço
## completa e avança) e as escolhas preenchem a hipótese. No fim, "Escrever o relatório" leva à mesa
## com a missão escolhida e a hipótese já escrita. A seta para a esquerda volta à fala anterior. Esc fecha.

signal scene_closed
signal report_requested(mission_id: String, hypothesis: String)

const GameTheme = preload("res://scripts/game_theme.gd")
const CharacterPortrait = preload("res://scripts/character_portrait.gd")
const LetterCatalog = preload("res://scripts/letter_catalog.gd")
const KeyHint = preload("res://scripts/key_hint.gd")
const TYPING_CHARACTERS_PER_SECOND := 45.0
const PORTRAIT_SIZE := Vector2(300, 300)
const CARD_SIZE := Vector2(1080, 660)
const DIMMED_SPEAKER := Color(1, 1, 1, 0.4)

var is_scene_open := false

var _scene_root: Control
var _title_label: Label
var _portrait_slots: Array[CenterContainer] = []
var _name_label: Label
var _line_label: Label
var _choices_box: VBoxContainer
var _hint_label: Label
var _hint_row: HFlowContainer
## As falas já vistas, para voltar à anterior.
var _history: Array = []
var _end_row: HBoxContainer
var _end_button: Button
## O que o botão do fim da cena faz: levar a missão para a mesa ou, numa conversa, o que ela pedir.
var _end_action: Callable
## Numa conversa, E no fim aperta o botão em destaque; na missão só Enter, para ela não ir sem querer.
var _is_conversation := false
var _mission := {}
var _nodes_by_id := {}
var _current_node := {}
var _partner_id := ""
var _mentor_id := ""
var _chosen_hypothesis := ""
var _typing_tween: Tween


func _ready() -> void:
	layer = 12
	_scene_root = Control.new()
	_scene_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_scene_root)
	_scene_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim_backdrop := ColorRect.new()
	dim_backdrop.color = Color(0, 0, 0, 0.55)
	_scene_root.add_child(dim_backdrop)
	dim_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center_box := CenterContainer.new()
	_scene_root.add_child(center_box)
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_box.add_child(build_scene_card())
	_scene_root.visible = false


func build_scene_card() -> PanelContainer:
	var scene_card := PanelContainer.new()
	scene_card.custom_minimum_size = CARD_SIZE
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = GameTheme.PANEL_BACKGROUND_COLOR
	card_style.set_corner_radius_all(18)
	card_style.set_border_width_all(4)
	card_style.border_color = GameTheme.PANEL_BORDER_COLOR
	card_style.set_content_margin_all(24)
	scene_card.add_theme_stylebox_override("panel", card_style)
	var card_column := VBoxContainer.new()
	card_column.add_theme_constant_override("separation", 12)
	scene_card.add_child(card_column)
	_title_label = build_scene_label(28, GameTheme.TITLE_COLOR)
	card_column.add_child(_title_label)
	card_column.add_child(build_portrait_row())
	card_column.add_child(build_dialog_box())
	return scene_card


func build_portrait_row() -> HBoxContainer:
	var portrait_row := HBoxContainer.new()
	portrait_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for _side in 2:
		var slot := CenterContainer.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		portrait_row.add_child(slot)
		_portrait_slots.append(slot)
	return portrait_row


func build_dialog_box() -> PanelContainer:
	var dialog_box := PanelContainer.new()
	var box_style := StyleBoxFlat.new()
	box_style.bg_color = Color.WHITE
	box_style.set_corner_radius_all(12)
	box_style.set_content_margin_all(16)
	dialog_box.add_theme_stylebox_override("panel", box_style)
	var box_column := VBoxContainer.new()
	box_column.add_theme_constant_override("separation", 8)
	dialog_box.add_child(box_column)
	_name_label = build_scene_label(22, GameTheme.TITLE_COLOR)
	_line_label = build_scene_label(22, GameTheme.BODY_COLOR)
	_line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line_label.custom_minimum_size = Vector2(0, 96)
	_choices_box = VBoxContainer.new()
	_hint_label = build_scene_label(18, GameTheme.HINT_COLOR)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_row = KeyHint.make_row([])
	_hint_row.alignment = FlowContainer.ALIGNMENT_END
	_end_row = build_end_row()
	for part in [_name_label, _line_label, _choices_box, _end_row, _hint_label, _hint_row]:
		box_column.add_child(part)
	return dialog_box


func build_end_row() -> HBoxContainer:
	var end_row := HBoxContainer.new()
	end_row.alignment = BoxContainer.ALIGNMENT_END
	end_row.add_theme_constant_override("separation", 12)
	end_row.add_child(build_scene_button("Fechar", close_mission_scene))
	_end_button = build_scene_button("", func(): _end_action.call())
	end_row.add_child(_end_button)
	return end_row


func build_scene_label(font_size: int, font_color: Color) -> Label:
	var scene_label := Label.new()
	scene_label.add_theme_font_size_override("font_size", font_size)
	scene_label.add_theme_color_override("font_color", font_color)
	return scene_label


func build_scene_button(text: String, action: Callable) -> Button:
	var scene_button := Button.new()
	scene_button.text = text
	scene_button.add_theme_font_size_override("font_size", 20)
	scene_button.pressed.connect(action)
	return scene_button


## Os nós da cena no formato do contrato 3.1; aceita os nomes antigos (`autor`, `texto`, `hipotese`).
## Sem roteiro, uma cena curta de duas falas, como no app antigo.
static func read_scene_nodes(mission: Dictionary) -> Array:
	var mentor := scene_mentor_id(mission)
	var raw: Array = mission.get("roteiro", mission.get("dialogo", []))
	var nodes := raw.map(func(node): return {
		"id": int(node.get("id", 0)), "speaker": str(node.get("speaker", node.get("autor", mentor))),
		"text": str(node.get("text", node.get("texto", ""))), "next": node.get("proximo"),
		"left": str(node.get("expressao_esquerda", node.get("expressao", "neutra"))), "right": str(node.get("expressao_direita", node.get("expressao", "neutra"))),
		"choices": node.get("escolhas", []).map(func(choice): return {"text": str(choice.get("texto", "")), "next": choice.get("proximo"),
			"hypothesis": str(choice.get("preencherHipotese", choice.get("hipotese", "")))}),
		"final": node.get("isFinal", false) == true,
	})
	if nodes.is_empty():
		var title: String = mission.get("titulo", "esta missão")
		nodes = [
			{"id": 1, "speaker": scene_partner_id(mission, []), "text": "%s! Temos uma dúvida sobre: \"%s\"!" % [CharacterPortrait.describe_character(mentor, SchoolCore.school_state)["name"], title], "next": 2, "left": "neutra", "right": "neutra", "choices": [], "final": false},
			{"id": 2, "speaker": mentor, "text": "Que pergunta maravilhosa! Vamos investigar e anotar tudo no caderno?", "next": null, "left": "curiosa", "right": "neutra", "choices": [], "final": true},
		]
	return nodes


## Quem fica à esquerda: o que a missão guardou (`personagens.esquerda`), mesmo que já tenha saído da
## escola, para a cena antiga tocar igual; numa missão sem isso, a mentora de agora.
static func scene_mentor_id(mission: Dictionary) -> String:
	var declared: String = str(mission.get("personagens", {}).get("esquerda", ""))
	return declared if declared != "" else LetterCatalog.mentor_id(SchoolCore.school_state)


static func scene_partner_id(mission: Dictionary, nodes: Array) -> String:
	var declared: String = str(mission.get("personagens", {}).get("direita", mission.get("personagemParceiro", "")))
	if declared != "":
		return declared
	for node in nodes:
		if node["speaker"] != scene_mentor_id(mission):
			return node["speaker"]
	return "chef_leo"


func open_mission_scene(mission: Dictionary) -> void:
	set_scene_ending("Escrever o relatório", func(): report_requested.emit(str(_mission.get("id", "")), _chosen_hypothesis))
	_is_conversation = false
	play_scene_script(mission)


## Uma conversa fora do mural (o Diego, na pizzaria): o mesmo roteiro, com outro botão no fim. Sem
## texto para o botão, a conversa só fecha.
func open_conversation(conversation: Dictionary, end_text: String, end_action: Callable) -> void:
	set_scene_ending(end_text, end_action)
	_is_conversation = true
	play_scene_script(conversation)


func set_scene_ending(end_text: String, end_action: Callable) -> void:
	_end_button.text = end_text
	_end_button.visible = end_text != ""
	_end_action = end_action


func play_scene_script(mission: Dictionary) -> void:
	_mission = mission
	var nodes := read_scene_nodes(mission)
	_nodes_by_id.clear()
	for node in nodes:
		_nodes_by_id[node["id"]] = node
	_partner_id = scene_partner_id(mission, nodes)
	_mentor_id = scene_mentor_id(mission)
	_chosen_hypothesis = ""
	_history.clear()
	_title_label.text = str(mission.get("titulo", "Missão"))
	_scene_root.visible = true
	is_scene_open = true
	show_scene_node(nodes[0])


## Vai para a próxima fala, guardando a de agora para poder voltar.
func move_to_scene_node(node: Dictionary) -> void:
	_history.append(_current_node)
	show_scene_node(node)


func go_back_one_line() -> void:
	if _history.is_empty():
		return
	show_scene_node(_history.pop_back())


func show_scene_node(node: Dictionary) -> void:
	_current_node = node
	var state: Dictionary = SchoolCore.school_state
	var speaker_is_mentor: bool = node["speaker"] == _mentor_id
	var right_id: String = _partner_id if speaker_is_mentor else node["speaker"]
	fill_portrait_slot(_portrait_slots[0], _mentor_id, node["left"], speaker_is_mentor)
	fill_portrait_slot(_portrait_slots[1], right_id, node["right"], not speaker_is_mentor)
	var speaker := CharacterPortrait.describe_character(node["speaker"], state)
	_name_label.text = speaker["name"]
	_name_label.add_theme_color_override("font_color", speaker["color"])
	_line_label.text = node["text"]
	clear_scene_choices()
	_end_row.visible = false
	start_typing_line()


func fill_portrait_slot(slot: CenterContainer, character_id: String, expression: String, is_speaking: bool) -> void:
	for old_portrait in slot.get_children():
		slot.remove_child(old_portrait)
		old_portrait.queue_free()
	var portrait := CharacterPortrait.build_portrait(character_id, expression, SchoolCore.school_state, PORTRAIT_SIZE)
	portrait.modulate = Color.WHITE if is_speaking else DIMMED_SPEAKER
	slot.add_child(portrait)


func start_typing_line() -> void:
	if _typing_tween:
		_typing_tween.kill()
	_line_label.visible_ratio = 0.0
	set_scene_hints("", ["E", "pular", finish_typing_line])
	_typing_tween = create_tween()
	_typing_tween.tween_property(_line_label, "visible_ratio", 1.0, maxf(0.2, _line_label.text.length() / TYPING_CHARACTERS_PER_SECOND))
	_typing_tween.finished.connect(finish_typing_line)


func finish_typing_line() -> void:
	if _typing_tween:
		_typing_tween.kill()
	_line_label.visible_ratio = 1.0
	if not _current_node["choices"].is_empty():
		show_scene_choices(_current_node["choices"])
		set_scene_hints("Escolha uma resposta", [])
	elif is_last_scene_node(_current_node):
		show_scene_end()
	else:
		set_scene_hints("", ["E", "continuar", advance_mission_scene])


## A frase de cima (quando há) e as teclas: a principal, voltar à fala anterior e fechar.
func set_scene_hints(sentence: String, main_key: Array) -> void:
	_hint_label.text = sentence
	_hint_label.visible = sentence != ""
	for old_hint in _hint_row.get_children():
		_hint_row.remove_child(old_hint)
		old_hint.queue_free()
	if not main_key.is_empty():
		_hint_row.add_child(KeyHint.make([main_key[0]], main_key[1], main_key[2]))
	if not _history.is_empty():
		_hint_row.add_child(KeyHint.make(["←"], "fala anterior", go_back_one_line))
	_hint_row.add_child(KeyHint.make(["Esc"], "fechar", close_mission_scene))


func is_last_scene_node(node: Dictionary) -> bool:
	return node["final"] or node["next"] == null or not _nodes_by_id.has(int(node["next"]))


func is_typing_line() -> bool:
	return _line_label.visible_ratio < 1.0


func clear_scene_choices() -> void:
	for old_choice in _choices_box.get_children():
		_choices_box.remove_child(old_choice)
		old_choice.queue_free()


func show_scene_choices(choices: Array) -> void:
	for choice_index in choices.size():
		_choices_box.add_child(build_scene_button(choices[choice_index]["text"], pick_scene_choice.bind(choice_index)))
	_choices_box.get_child(0).grab_focus()


func pick_scene_choice(choice_index: int) -> void:
	var choice: Dictionary = _current_node["choices"][choice_index]
	_chosen_hypothesis = choice["hypothesis"] if choice["hypothesis"] != "" else choice["text"]
	if choice["next"] != null and _nodes_by_id.has(int(choice["next"])):
		move_to_scene_node(_nodes_by_id[int(choice["next"])])
	else:
		clear_scene_choices()
		show_scene_end()


func show_scene_end() -> void:
	_end_row.visible = true
	scene_end_button().grab_focus()
	set_scene_hints("", ["E", "seguir", advance_mission_scene] if _is_conversation and _end_button.visible else [])


## O botão em destaque no fim: o da cena ou, quando ela não tem um, o de fechar.
func scene_end_button() -> Button:
	return _end_button if _end_button.visible else _end_row.get_child(0)


## E, Enter ou Espaço: completa o texto que está aparecendo ou vai para a próxima fala.
func advance_mission_scene() -> void:
	if is_typing_line():
		finish_typing_line()
	elif _current_node["choices"].is_empty() and not is_last_scene_node(_current_node):
		move_to_scene_node(_nodes_by_id[int(_current_node["next"])])
	elif _is_conversation and _end_row.visible:
		scene_end_button().pressed.emit()


## O que a cena mostra agora (para o teste da casa): quem fala, o texto, as escolhas e se acabou.
func describe_scene_moment() -> Dictionary:
	return {"speaker": _name_label.text, "text": _line_label.text, "choices": _choices_box.get_children().map(func(button): return button.text),
		"ended": _end_row.visible, "hypothesis": _chosen_hypothesis}


func close_mission_scene() -> void:
	if _typing_tween:
		_typing_tween.kill()
	_scene_root.visible = false
	is_scene_open = false
	scene_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not is_scene_open:
		return
	if event.is_action_pressed("ui_cancel"):
		close_mission_scene()
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		advance_mission_scene()
	elif event.is_action_pressed("move_left"):
		go_back_one_line()
	else:
		return
	get_viewport().set_input_as_handled()
