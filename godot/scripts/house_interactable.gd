extends Node2D
## Algo da casa com que a Emma interage (correio, mural, estante, mesa de escrita).
## Mostra a tecla E quando ela chega perto; a cena principal abre o painel de perto.

const PROMPT_TEXT_COLOR := Color("3b2a1d")
const MAILBOX_COLOR := Color("d1495b")
const WOOD_DARK_COLOR := Color("6b4226")
const WOOD_LIGHT_COLOR := Color("a0703f")
const CORK_COLOR := Color("c8955b")
const NOTE_COLORS := [Color("ffe066"), Color("ffadad"), Color("b9fbc0"), Color("a0c4ff")]
const BOOK_COLORS := [Color("e76f51"), Color("2a9d8f"), Color("e9c46a"), Color("264653"), Color("f4a261"), Color("8ab17d")]

var object_title := ""
var prompt_verb := ""
var closeup_text := ""
## "mailbox", "mural", "shelf" ou "desk".
var art_kind := ""
## Retângulo do desenho, relativo à posição do objeto.
var art_rect := Rect2(-24, -24, 48, 48)
## Área em que a Emma precisa estar para a tecla E aparecer.
var reach_rect := Rect2(-64, -64, 128, 128)
## Onde a tecla E aparece, relativo à posição do objeto.
var prompt_position := Vector2(0, -80)
var blocks_walking := true

var _prompt_holder: Control


func _ready() -> void:
	if blocks_walking:
		add_interactable_collision()
	_prompt_holder = build_interact_prompt()
	add_child(_prompt_holder)
	show_interact_prompt(false)


func is_within_reach(point: Vector2) -> bool:
	return Rect2(global_position + reach_rect.position, reach_rect.size).has_point(point)


func show_interact_prompt(prompt_shown: bool) -> void:
	_prompt_holder.visible = prompt_shown


func add_interactable_collision() -> void:
	var solid_body := StaticBody2D.new()
	var solid_shape := CollisionShape2D.new()
	var solid_rect := RectangleShape2D.new()
	solid_rect.size = art_rect.size
	solid_shape.shape = solid_rect
	solid_shape.position = art_rect.get_center()
	solid_body.add_child(solid_shape)
	add_child(solid_body)


func build_interact_prompt() -> Control:
	var prompt_holder := Control.new()
	prompt_holder.z_index = 20
	prompt_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_holder.position = prompt_position
	prompt_holder.add_child(build_prompt_key_label())
	prompt_holder.add_child(build_prompt_verb_label())
	return prompt_holder


func build_prompt_key_label() -> Label:
	var key_label := Label.new()
	key_label.text = "E"
	key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	key_label.custom_minimum_size = Vector2(36, 36)
	key_label.position = Vector2(-18, 0)
	key_label.add_theme_font_size_override("font_size", 22)
	key_label.add_theme_color_override("font_color", PROMPT_TEXT_COLOR)
	var key_style := StyleBoxFlat.new()
	key_style.bg_color = Color.WHITE
	key_style.set_corner_radius_all(8)
	key_style.set_border_width_all(2)
	key_style.border_color = PROMPT_TEXT_COLOR
	key_label.add_theme_stylebox_override("normal", key_style)
	return key_label


func build_prompt_verb_label() -> Label:
	var verb_label := Label.new()
	verb_label.text = prompt_verb
	verb_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	verb_label.custom_minimum_size = Vector2(220, 0)
	verb_label.position = Vector2(-110, 38)
	verb_label.add_theme_font_size_override("font_size", 18)
	verb_label.add_theme_color_override("font_color", Color.WHITE)
	verb_label.add_theme_color_override("font_outline_color", PROMPT_TEXT_COLOR)
	verb_label.add_theme_constant_override("outline_size", 6)
	return verb_label


func _draw() -> void:
	match art_kind:
		"mailbox":
			draw_mailbox_art()
		"mural":
			draw_mural_art()
		"shelf":
			draw_bookshelf_art()
		"desk":
			draw_writing_desk_art()


func draw_mailbox_art() -> void:
	var post_rect := Rect2(-4, 0, 8, art_rect.end.y)
	var box_rect := Rect2(art_rect.position, Vector2(art_rect.size.x, art_rect.size.y * 0.55))
	draw_rect(post_rect, WOOD_DARK_COLOR)
	draw_rect(box_rect, MAILBOX_COLOR)
	draw_rect(Rect2(box_rect.position + Vector2(6, 8), Vector2(box_rect.size.x - 12, 4)), PROMPT_TEXT_COLOR)
	draw_rect(Rect2(box_rect.end.x, box_rect.position.y, 6, 12), Color("ffd166"))


func draw_mural_art() -> void:
	draw_rect(art_rect, WOOD_DARK_COLOR)
	draw_rect(art_rect.grow(-6), CORK_COLOR)
	for note_index in NOTE_COLORS.size():
		var note_position: Vector2 = art_rect.position + Vector2(22 + note_index * 50, 12 + (note_index % 2) * 4)
		draw_rect(Rect2(note_position, Vector2(26, 26)), NOTE_COLORS[note_index])


func draw_bookshelf_art() -> void:
	draw_rect(art_rect, WOOD_DARK_COLOR)
	var shelf_height := art_rect.size.y / 2.0
	for shelf_index in 2:
		var shelf_top: float = art_rect.position.y + shelf_index * shelf_height
		var book_left := art_rect.position.x + 8
		var book_index := 0
		while book_left < art_rect.end.x - 16:
			var book_height := shelf_height - 6 - (book_index % 3) * 3
			var book_rect := Rect2(book_left, shelf_top + shelf_height - book_height - 2, 10, book_height)
			draw_rect(book_rect, BOOK_COLORS[(book_index + shelf_index * 2) % BOOK_COLORS.size()])
			book_left += 13
			book_index += 1


func draw_writing_desk_art() -> void:
	draw_rect(Rect2(art_rect.position + Vector2(4, 6), art_rect.size), Color(0, 0, 0, 0.18))
	draw_rect(art_rect, WOOD_LIGHT_COLOR)
	var paper_rect := Rect2(art_rect.get_center() - Vector2(26, 18), Vector2(40, 34))
	draw_rect(paper_rect, Color("fdf6e3"))
	for line_index in 3:
		var line_y: float = paper_rect.position.y + 9 + line_index * 8
		draw_line(Vector2(paper_rect.position.x + 5, line_y), Vector2(paper_rect.end.x - 5, line_y), Color("b0a090"), 1.0)
	draw_line(art_rect.get_center() + Vector2(22, -14), art_rect.get_center() + Vector2(40, 8), Color("f4a261"), 4.0)
