extends Node2D
## Algo da casa com que a Emma interage (correio, mural, estante, mesa de escrita), em pixel art.
## Mostra a tecla E quando ela chega perto; a cena principal abre o painel de perto.

const PixelSheet = preload("res://scripts/pixel_sheet.gd")
const TILE := PixelSheet.CELL * PixelSheet.PIXEL
const ControlsGuide = preload("res://scripts/controls_guide.gd")
const ThoughtBalloon = preload("res://scripts/thought_balloon.gd")
const PROMPT_TEXT_COLOR := Color("3b2a1d")
const MAILBOX_COLOR := Color("c0392b")
const MAILBOX_DARK := Color("7f1d1d")
const FLAG_COLOR := Color("f4d35e")
const WOOD_DARK_COLOR := Color("5e3a1c")
const WOOD_FRAME_COLOR := Color("8b5a2b")
const CORK_COLOR := Color("c8955b")
const CORK_SPECK_COLOR := Color("a9773f")
const NOTE_COLORS := [Color("ffe066"), Color("ffadad"), Color("b9fbc0"), Color("a0c4ff")]
const PIN_COLOR := Color("d1495b")
## Bolinha de novidade (carta não aberta, missão que ela ainda não viu) no canto do objeto.
const NEWS_COLOR := Color("e63946")
const NEWS_MARK_COLOR := Color("fdf6e3")
const PAPER_COLOR := Color("fdf6e3")
const PAPER_LINE_COLOR := Color("b0a090")
const PENCIL_COLOR := Color("f4a261")
const MIRROR_GLASS := Color("bfe3f0")
const MIRROR_SHINE := Color("eef9fc")
## Estantes da Kenney (prateleiras com potes e livros), alternadas ao longo da parede.
const SHELF_CELLS := [Vector2i(19, 17), Vector2i(20, 17), Vector2i(21, 17)]
## Mesa comprida e a cadeira de costas, da Kenney.
const DESK_CELLS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
const DESK_CHAIR_CELL := Vector2i(1, 2)

var object_title := ""
var prompt_verb := ""
## "mailbox", "mural", "shelf", "desk", "mirror", "front_door" ou um dos objetos da pizzaria.
var art_kind := ""
## Desenho pronto (os objetos da pizzaria), no lugar do desenho por código.
var art_texture: Texture2D = null
## Com um pensamento, o objeto não pode ser usado: em vez da tecla E aparece um balão com o texto.
var thought_text := "":
	set(new_text):
		if new_text == thought_text:
			return
		thought_text = new_text
		if is_node_ready():
			rebuild_interact_prompt()
## Retângulo do desenho, relativo à posição do objeto.
var art_rect := Rect2(-24, -24, 48, 48)
## Área em que a Emma precisa estar para a tecla E aparecer.
var reach_rect := Rect2(-64, -64, 128, 128)
## Onde a tecla E aparece, relativo à posição do objeto.
var prompt_position := Vector2(0, -80)
var blocks_walking := true
## Tem novidade: a bandeirinha do correio sobe e aparece a bolinha com "!" no canto.
var has_news := false:
	set(news):
		has_news = news
		queue_redraw()

var _prompt_holder: Control


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if blocks_walking:
		add_interactable_collision()
	rebuild_interact_prompt()


## Refaz a tecla E (ou o balão do pensamento) com o texto de agora, escondida até ela chegar perto.
func rebuild_interact_prompt() -> void:
	if _prompt_holder != null:
		_prompt_holder.queue_free()
	_prompt_holder = build_interact_prompt() if thought_text == "" else ThoughtBalloon.build_thought_balloon(thought_text, prompt_position)
	add_child(_prompt_holder)
	show_interact_prompt(false)


func is_usable() -> bool:
	return thought_text == ""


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
	key_style.bg_color = ControlsGuide.KEY_FACE
	key_style.set_corner_radius_all(8)
	key_style.border_width_bottom = int(ControlsGuide.KEY_DEPTH)
	key_style.border_color = ControlsGuide.KEY_SIDE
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
	if art_texture != null:
		draw_texture_rect(art_texture, art_rect, false)
		return
	match art_kind:
		"mailbox":
			draw_mailbox_art()
		"mural":
			draw_mural_art()
		"shelf":
			draw_bookshelf_art()
		"desk":
			draw_writing_desk_art()
		"mirror":
			draw_mirror_art()
	if has_news:
		draw_news_badge()


func draw_news_badge() -> void:
	var center := art_rect.position + Vector2(art_rect.size.x, 0)
	draw_circle(center, 13.0, NEWS_MARK_COLOR)
	draw_circle(center, 10.0, NEWS_COLOR)
	draw_rect(Rect2(center + Vector2(-1.5, -6), Vector2(3, 7)), NEWS_MARK_COLOR)
	draw_rect(Rect2(center + Vector2(-1.5, 3), Vector2(3, 3)), NEWS_MARK_COLOR)


## Retângulo em pixels da arte (3 px cada), a partir do canto de cima do desenho.
func draw_art_pixels(art_rect_in_pixels: Rect2i, color: Color) -> void:
	var pixel_rect := Rect2(art_rect.position + Vector2(art_rect_in_pixels.position) * PixelSheet.PIXEL, Vector2(art_rect_in_pixels.size) * PixelSheet.PIXEL)
	draw_rect(pixel_rect, color)


## Caixa de correio vermelha num poste. A bandeirinha só fica levantada com carta nova; sem carta
## nova, fica deitada ao lado da caixa.
func draw_mailbox_art() -> void:
	draw_art_pixels(Rect2i(4, 7, 3, 8), WOOD_DARK_COLOR)
	draw_art_pixels(Rect2i(0, 0, 11, 8), MAILBOX_DARK)
	draw_art_pixels(Rect2i(1, 1, 9, 6), MAILBOX_COLOR)
	draw_art_pixels(Rect2i(2, 3, 7, 1), MAILBOX_DARK)
	if has_news:
		draw_art_pixels(Rect2i(10, 0, 1, 4), WOOD_DARK_COLOR)
		draw_art_pixels(Rect2i(10, 0, 2, 2), FLAG_COLOR)
	else:
		draw_art_pixels(Rect2i(10, 5, 3, 1), WOOD_DARK_COLOR)
		draw_art_pixels(Rect2i(12, 5, 2, 2), FLAG_COLOR)


## Quadro de cortiça com moldura e bilhetes presos por alfinetes.
func draw_mural_art() -> void:
	var size_in_pixels := Vector2i(art_rect.size / PixelSheet.PIXEL)
	draw_art_pixels(Rect2i(Vector2i.ZERO, size_in_pixels), WOOD_FRAME_COLOR)
	draw_art_pixels(Rect2i(Vector2i(2, 2), size_in_pixels - Vector2i(4, 4)), CORK_COLOR)
	for speck_index in 18:
		var speck := Vector2i(3 + (speck_index * 11) % (size_in_pixels.x - 6), 3 + (speck_index * 5) % (size_in_pixels.y - 6))
		draw_art_pixels(Rect2i(speck, Vector2i.ONE), CORK_SPECK_COLOR)
	for note_index in NOTE_COLORS.size():
		var note_corner := Vector2i(7 + note_index * 17, 3 + (note_index % 2))
		draw_art_pixels(Rect2i(note_corner, Vector2i(9, 9)), NOTE_COLORS[note_index])
		draw_art_pixels(Rect2i(note_corner + Vector2i(2, 4), Vector2i(5, 1)), PAPER_LINE_COLOR)
		draw_art_pixels(Rect2i(note_corner + Vector2i(4, 0), Vector2i(1, 1)), PIN_COLOR)


func draw_bookshelf_art() -> void:
	var shelf_count := int(art_rect.size.x / TILE)
	for shelf_index in shelf_count:
		var shelf_rect := Rect2(art_rect.position + Vector2(shelf_index * TILE, 0), Vector2(TILE, TILE))
		PixelSheet.draw_cell(self, PixelSheet.INDOORS, SHELF_CELLS[shelf_index % SHELF_CELLS.size()], shelf_rect)


## Mesa da Kenney com a cadeira na frente, uma folha pautada e um lápis.
func draw_writing_desk_art() -> void:
	PixelSheet.draw_cell_row(self, PixelSheet.INDOORS, DESK_CELLS, art_rect.position, TILE)
	var chair_rect := Rect2(Vector2(-TILE / 2.0, art_rect.end.y - TILE / 3.0), Vector2(TILE, TILE))
	PixelSheet.draw_cell(self, PixelSheet.INDOORS, DESK_CHAIR_CELL, chair_rect)
	draw_art_pixels(Rect2i(18, 3, 10, 8), PAPER_COLOR)
	for line_index in 3:
		draw_art_pixels(Rect2i(19, 5 + line_index * 2, 8, 1), PAPER_LINE_COLOR)
	for step_index in 4:
		draw_art_pixels(Rect2i(29 + step_index, 3 + step_index, 1, 1), PENCIL_COLOR)


## Espelho de pé com moldura de madeira, vidro azulado e dois riscos de brilho.
func draw_mirror_art() -> void:
	draw_art_pixels(Rect2i(0, 0, 10, 15), WOOD_FRAME_COLOR)
	draw_art_pixels(Rect2i(1, 1, 8, 13), MIRROR_GLASS)
	for shine_index in 3:
		draw_art_pixels(Rect2i(2 + shine_index, 5 - shine_index, 1, 2), MIRROR_SHINE)
	draw_art_pixels(Rect2i(6, 9, 1, 2), MIRROR_SHINE)
	draw_art_pixels(Rect2i(1, 15, 2, 2), WOOD_DARK_COLOR)
	draw_art_pixels(Rect2i(7, 15, 2, 2), WOOD_DARK_COLOR)
