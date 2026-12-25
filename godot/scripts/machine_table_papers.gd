extends Control
## Os papéis em cima da mesa de máquinas: o bilhete, que muda conforme o que acontece na esteira
## (quase sempre da Professora Emma; na última etapa, a pergunta do Diego), e os pedidos, com a pizza
## que o Diego quer. Com dois pedidos, cada um tem o seu papel e o de agora fica em destaque.

const GameTheme = preload("res://scripts/game_theme.gd")
const CharacterPortrait = preload("res://scripts/character_portrait.gd")
const PizzaState = preload("res://scripts/pizza_state.gd")
const PizzaPicture = preload("res://scripts/pizza_picture.gd")
const NOTE_FONT = preload("res://fonts/kalam-400.woff2")
const NOTE_RECT := Rect2(0, 7, 640, 124)
const ORDER_RECT := Rect2(660, 7, 494, 118)
const TWO_ORDERS_GAP := 10.0
const NOTE_COLOR := Color("fff3c9")
const NOTE_EDGE := Color("f3e2a4")
const NOTE_INK := Color("4a2a14")
const ORDER_COLOR := Color("fffaf0")
const PIN_COLOR := Color("c0392b")
const SHADOW := Color(0, 0, 0, 0.24)
const DONE_COLOR := Color("4f8f4a")
const TEETH := 12.0

var _note_label: Label
var _speaker_slot: Control
## Tudo o que está nos papéis dos pedidos, refeito a cada etapa.
var _order_parts: Control
var _order_count := 1
var _current_order := 0
var _delivered_orders := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speaker_slot = add_portrait_slot(self, NOTE_RECT.position + Vector2(18, 20), Vector2(104, 104))
	_note_label = add_paper_label(self, Rect2(NOTE_RECT.position + Vector2(140, 12), Vector2(NOTE_RECT.size.x - 156, 106)), 21, NOTE_INK)
	_note_label.add_theme_font_override("font", NOTE_FONT)
	_order_parts = Control.new()
	_order_parts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_order_parts)


func add_portrait_slot(parent: Control, at: Vector2, slot_size: Vector2) -> Control:
	var slot := Control.new()
	slot.position = at
	slot.size = slot_size
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(slot)
	return slot


func add_paper_label(parent: Control, place: Rect2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = place.position
	label.custom_minimum_size = place.size
	label.size = place.size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("line_spacing", -4)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func show_note(note: String, expression: String, speaker_id: String) -> void:
	_note_label.text = note
	fill_portrait(_speaker_slot, speaker_id, expression)


## Os pedidos da etapa; `first_number` é o número do primeiro.
func show_orders(orders: Array, first_number: int, host_id: String) -> void:
	for old_part in _order_parts.get_children():
		_order_parts.remove_child(old_part)
		old_part.queue_free()
	_order_count = orders.size()
	for order_index in orders.size():
		add_order_paper(orders[order_index], order_index, first_number + order_index, host_id)
	mark_current_order(0, 0)


func add_order_paper(order: Dictionary, order_index: int, number: int, host_id: String) -> void:
	var paper := order_rect(order_index)
	var is_single := _order_count == 1
	var text_left := 112.0 if is_single else 14.0
	if is_single:
		fill_portrait(add_portrait_slot(_order_parts, paper.position + Vector2(12, 12), Vector2(90, 90)), host_id, "")
	var picture := PizzaPicture.new(PizzaState.make_pizza(order["pizza"]), 4.0 if is_single else 3.0)
	picture.position = paper.position + Vector2(paper.size.x - picture.size.x - 10, (paper.size.y - picture.size.y) / 2.0 - 4)
	_order_parts.add_child(picture)
	var text_width := picture.position.x - paper.position.x - text_left - 6
	var number_label := add_paper_label(_order_parts, Rect2(paper.position + Vector2(text_left, 8), Vector2(text_width, 24)), 18, GameTheme.HEADING_COLOR)
	number_label.text = "PEDIDO Nº %d" % number
	var order_label := add_paper_label(_order_parts, Rect2(paper.position + Vector2(text_left, 31), Vector2(text_width, 80)), 19 if is_single else 18, GameTheme.INK)
	order_label.text = order["text"]


func mark_current_order(current: int, delivered: int) -> void:
	_current_order = current
	_delivered_orders = delivered
	queue_redraw()


func order_rect(order_index: int) -> Rect2:
	var width := (ORDER_RECT.size.x - TWO_ORDERS_GAP * (_order_count - 1)) / _order_count
	return Rect2(ORDER_RECT.position + Vector2(order_index * (width + TWO_ORDERS_GAP), 0), Vector2(width, ORDER_RECT.size.y))


func fill_portrait(slot: Control, character_id: String, expression: String) -> void:
	for old_portrait in slot.get_children():
		slot.remove_child(old_portrait)
		old_portrait.queue_free()
	var portrait := CharacterPortrait.build_portrait(character_id, expression, SchoolCore.school_state, slot.size)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.size = slot.size
	slot.add_child(portrait)


func note_text() -> String:
	return _note_label.text


func _draw() -> void:
	draw_rect(Rect2(NOTE_RECT.position + Vector2(4, 6), NOTE_RECT.size), SHADOW)
	draw_rect(NOTE_RECT, NOTE_COLOR)
	draw_rect(Rect2(NOTE_RECT.position, Vector2(NOTE_RECT.size.x, 5)), NOTE_EDGE)
	draw_circle(NOTE_RECT.position + Vector2(NOTE_RECT.size.x / 2.0, 1), 7.0, PIN_COLOR, true, -1.0, true)
	for order_index in _order_count:
		draw_order_paper(order_index)


func draw_order_paper(order_index: int) -> void:
	var paper := order_rect(order_index)
	draw_rect(Rect2(paper.position + Vector2(4, 6), paper.size), SHADOW)
	if _order_count > 1 and order_index == _current_order:
		draw_rect(paper.grow(4), GameTheme.GOLD)
	draw_rect(paper, ORDER_COLOR)
	for tooth in int(paper.size.x / TEETH):
		var corner := Vector2(paper.position.x + tooth * TEETH, paper.end.y)
		draw_colored_polygon(PackedVector2Array([corner, corner + Vector2(TEETH, 0), corner + Vector2(TEETH / 2.0, 6)]), ORDER_COLOR)
	if order_index < _delivered_orders:
		var center := paper.position + Vector2(paper.size.x - 16, 16)
		draw_circle(center, 13.0, DONE_COLOR, true, -1.0, true)
		draw_polyline(PackedVector2Array([center + Vector2(-6, 0), center + Vector2(-2, 5), center + Vector2(7, -5)]), GameTheme.CREAM, 3.0, true)
