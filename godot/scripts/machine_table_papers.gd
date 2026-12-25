extends Control
## Os dois papéis em cima da mesa de máquinas: o bilhete da Professora Emma, que muda conforme o que
## acontece na esteira, e o pedido do Diego, com a pizza que ele quer.

const GameTheme = preload("res://scripts/game_theme.gd")
const CharacterPortrait = preload("res://scripts/character_portrait.gd")
const TableSurface = preload("res://scripts/machine_table_surface.gd")
const NOTE_FONT = preload("res://fonts/kalam-400.woff2")
const NOTE_RECT := Rect2(0, 7, 640, 124)
const ORDER_RECT := Rect2(660, 7, 494, 118)
const NOTE_COLOR := Color("fff3c9")
const NOTE_EDGE := Color("f3e2a4")
const NOTE_INK := Color("4a2a14")
const ORDER_COLOR := Color("fffaf0")
const PIN_COLOR := Color("c0392b")
const SHADOW := Color(0, 0, 0, 0.24)
const TEETH := 12.0
const ORDER_PIZZA_SCALE := 4.0

var _note_label: Label
var _mentor_slot: Control
var _host_slot: Control
var _number_label: Label
var _order_label: Label
var _order_pizza: TextureRect


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mentor_slot = add_portrait_slot(NOTE_RECT.position + Vector2(18, 20), Vector2(104, 104))
	_note_label = add_paper_label(Rect2(NOTE_RECT.position + Vector2(140, 12), Vector2(NOTE_RECT.size.x - 156, 106)), 21, NOTE_INK)
	_note_label.add_theme_font_override("font", NOTE_FONT)
	_note_label.add_theme_constant_override("line_spacing", -4)
	_host_slot = add_portrait_slot(ORDER_RECT.position + Vector2(12, 12), Vector2(90, 90))
	_number_label = add_paper_label(Rect2(ORDER_RECT.position + Vector2(112, 8), Vector2(250, 24)), 18, GameTheme.HEADING_COLOR)
	_order_label = add_paper_label(Rect2(ORDER_RECT.position + Vector2(112, 30), Vector2(260, 80)), 19, GameTheme.INK)
	_order_label.add_theme_constant_override("line_spacing", -4)
	_order_pizza = TextureRect.new()
	_order_pizza.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_order_pizza.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_order_pizza.position = ORDER_RECT.position + Vector2(386, 25)
	add_child(_order_pizza)


func add_portrait_slot(at: Vector2, slot_size: Vector2) -> Control:
	var slot := Control.new()
	slot.position = at
	slot.size = slot_size
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(slot)
	return slot


func add_paper_label(place: Rect2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = place.position
	label.custom_minimum_size = place.size
	label.size = place.size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label


func show_note(note: String, expression: String) -> void:
	_note_label.text = note
	fill_portrait(_mentor_slot, str(SchoolCore.school_state.get("mentorCharacterId", "professora_emma")), expression)


func show_order(order: Dictionary, state: Dictionary) -> void:
	_number_label.text = order["number"]
	_order_label.text = order["text"]
	fill_portrait(_host_slot, str(state.get("pizzeria", {}).get("hostId", "diego")), "")
	_order_pizza.texture = TableSurface.pizza_picture(order["pizza"])
	_order_pizza.size = _order_pizza.texture.get_size() * ORDER_PIZZA_SCALE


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
	draw_rect(Rect2(ORDER_RECT.position + Vector2(4, 6), ORDER_RECT.size), SHADOW)
	draw_rect(ORDER_RECT, ORDER_COLOR)
	for tooth in int(ORDER_RECT.size.x / TEETH):
		var corner := Vector2(ORDER_RECT.position.x + tooth * TEETH, ORDER_RECT.end.y)
		draw_colored_polygon(PackedVector2Array([corner, corner + Vector2(TEETH, 0), corner + Vector2(TEETH / 2.0, 6)]), ORDER_COLOR)
