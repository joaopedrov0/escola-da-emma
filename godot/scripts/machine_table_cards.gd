extends Control
## Os três cartões com figura de uma pergunta da mesa de máquinas (qual pizza vai sair, por que
## funcionou). Setas escolhem e E responde; com o mouse, é clicar no cartão.

signal card_picked(card_index: int)

const GameTheme = preload("res://scripts/game_theme.gd")
const KeyHint = preload("res://scripts/key_hint.gd")
const MachineArt = preload("res://scripts/machine_art.gd")
const PizzaState = preload("res://scripts/pizza_state.gd")
const PizzaPicture = preload("res://scripts/pizza_picture.gd")
const TRAY_COLOR := Color("24160b")
const CARD_TOP := 10.0
const CARD_SIZE := Vector2(280, 98)
const CARDS_LEFT := 270.0
const CARD_STEP := 294.0
const PICTURE_WIDTH := 92.0
## A seta da descida é creme, como o cartão.
const CHUTE_BACK := Color("5d5a5e")

var selected_card := 0
var _cards: Array = []
var _question_label: Label
var _text_labels: Array = []


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_question_label = build_card_text(Rect2(18, 8, 236, 62), GameTheme.GOLD)
	var hint := KeyHint.new(["left", "right", "E"], "escolher")
	hint.position = Vector2(18, 76)
	add_child(hint)
	for card_index in 3:
		var text_place := Rect2(card_rect(card_index).position + Vector2(PICTURE_WIDTH + 6, 6), Vector2(CARD_SIZE.x - PICTURE_WIDTH - 16, CARD_SIZE.y - 12))
		var text_label := build_card_text(text_place, GameTheme.INK)
		text_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_text_labels.append(text_label)


func build_card_text(place: Rect2, color: Color) -> Label:
	var label := Label.new()
	label.position = place.position
	label.custom_minimum_size = place.size
	label.size = place.size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_constant_override("line_spacing", -4)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label


func show_cards(question: String, cards: Array) -> void:
	_question_label.text = question
	_cards = cards
	selected_card = 0
	for card_index in cards.size():
		_text_labels[card_index].text = cards[card_index]["text"]
	queue_redraw()


func select_next_card(direction: int) -> void:
	selected_card = wrapi(selected_card + direction, 0, _cards.size())
	queue_redraw()


func pick_selected_card() -> void:
	card_picked.emit(selected_card)


func card_texts() -> PackedStringArray:
	return PackedStringArray([_question_label.text] + _cards.map(func(card): return card["text"]))


static func card_rect(card_index: int) -> Rect2:
	return Rect2(Vector2(CARDS_LEFT + card_index * CARD_STEP, CARD_TOP), CARD_SIZE)


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouse:
		return
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	for card_index in _cards.size():
		if not card_rect(card_index).has_point(event.position):
			continue
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if selected_card != card_index:
			selected_card = card_index
			queue_redraw()
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			pick_selected_card()
		return


func _draw() -> void:
	draw_style_box(GameTheme.flat_box(TRAY_COLOR, 12, 0, 0), Rect2(Vector2.ZERO, size))
	for card_index in _cards.size():
		var place := card_rect(card_index)
		var card_style := GameTheme.flat_box(GameTheme.CREAM, 10, 0, 0)
		if card_index == selected_card:
			card_style.set_border_width_all(5)
			card_style.border_color = GameTheme.GOLD
		draw_style_box(card_style, place)
		draw_card_picture(_cards[card_index], place.position)


func draw_card_picture(card: Dictionary, corner: Vector2) -> void:
	if card.has("pizza"):
		PizzaPicture.draw_pizza(self, PizzaState.make_pizza(card["pizza"]), corner + Vector2(14, 20), 3.0)
		return
	var machine_corner := corner + Vector2(22, 13)
	if card["machine"] == "chute":
		draw_rect(Rect2(machine_corner + Vector2(3, 6), Vector2(42, 62)), CHUTE_BACK)
	MachineArt.draw_machine(self, card["machine"], machine_corner, 1.5)
	if card.has("picture"):
		MachineArt.draw_gate_card(self, card["picture"], machine_corner, 1.5)
	if card.has("times"):
		MachineArt.draw_repeat_dial(self, machine_corner + Vector2(-8, 58), card["times"], card["times"], 1.5)
