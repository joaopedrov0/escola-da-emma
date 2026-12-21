extends PanelContainer
## Livro aberto da estante, como no app antigo: capa na cor do livro e duas páginas de papel. Numa
## descoberta, a página da esquerda tem o título, a data e as caixas de hipótese, teste e descoberta;
## a da direita, o desenho, a voz, os carimbos da família e o recado da Professora Emma. O livro de
## medalhas mostra cada medalha com a descrição.

const GameTheme = preload("res://scripts/game_theme.gd")
const PixelSheet = preload("res://scripts/pixel_sheet.gd")
const CharacterPortrait = preload("res://scripts/character_portrait.gd")
const HouseCloseupEntries = preload("res://scripts/house_closeup_entries.gd")
const PAGE_SIZE := Vector2(520, 560)
const PAGE_COLOR := Color("f6ecd6")
const CAPTION_COLOR := Color("7a5534")
const HYPOTHESIS_TINT := Color("e8d6b5")
const TESTED_TINT := Color("dfe3cf")
const DISCOVERY_TINT := Color("d5e6c8")
const EMMA_TINT := Color("f0d9cf")
const HANDWRITING_FONT := "res://fonts/kalam-400.woff2"
const GOLD_MEDAL_CELL := Vector2i(33, 5)
const LOCKED_MEDAL_CELL := Vector2i(34, 1)

var _cover_style := StyleBoxFlat.new()
var _left_page: VBoxContainer
var _right_page: VBoxContainer
var _voice_player := AudioStreamPlayer.new()


func _init() -> void:
	_cover_style.set_corner_radius_all(12)
	_cover_style.set_content_margin_all(14)
	_cover_style.set_border_width_all(3)
	_cover_style.border_color = GameTheme.GOLD_SHADOW
	add_theme_stylebox_override("panel", _cover_style)
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 0)
	add_child(spread)
	_left_page = add_page(spread, [12, 0, 0, 12])
	_right_page = add_page(spread, [0, 12, 12, 0])
	add_child(_voice_player)


## Página de papel; `corners` é [cima-esq, cima-dir, baixo-dir, baixo-esq].
func add_page(spread: HBoxContainer, corners: Array) -> VBoxContainer:
	var page := PanelContainer.new()
	page.custom_minimum_size = PAGE_SIZE
	var page_style := GameTheme.flat_box(PAGE_COLOR, 0, 30, 24)
	page_style.corner_radius_top_left = corners[0]
	page_style.corner_radius_top_right = corners[1]
	page_style.corner_radius_bottom_right = corners[2]
	page_style.corner_radius_bottom_left = corners[3]
	page_style.shadow_color = Color(0, 0, 0, 0.2)
	page_style.shadow_size = 4
	page.add_theme_stylebox_override("panel", page_style)
	spread.add_child(page)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	page.add_child(column)
	return column


func clear_pages(cover_color: Color) -> void:
	_cover_style.bg_color = cover_color
	_voice_player.stop()
	for page in [_left_page, _right_page]:
		for child in page.get_children():
			child.queue_free()


static func page_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(PAGE_SIZE.x - 70, 0)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


## Caixa de anotação: legenda pequena e o texto (na letra de mão, se `handwritten`).
static func note_box(caption: String, text: String, tint: Color, handwritten: bool) -> PanelContainer:
	var box := PanelContainer.new()
	var box_style := GameTheme.flat_box(tint, 6, 14, 10)
	box_style.border_width_left = 4
	box_style.border_color = tint.darkened(0.3)
	box.add_theme_stylebox_override("panel", box_style)
	var column := VBoxContainer.new()
	box.add_child(column)
	column.add_child(page_label(caption.to_upper(), 14, CAPTION_COLOR))
	var body := page_label(text, 20 if handwritten else 18, GameTheme.INK)
	body.custom_minimum_size.x -= 30
	if handwritten:
		body.add_theme_font_override("font", load(HANDWRITING_FONT))
	column.add_child(body)
	return box


func show_report_spread(report: Dictionary, page_number: int, cover_color: Color) -> void:
	clear_pages(cover_color)
	_left_page.add_child(page_label(report.get("missionTitle", "Descoberta"), 28, GameTheme.WOOD))
	_left_page.add_child(page_label("Entregue em %s" % HouseCloseupEntries.format_day(report.get("createdAt", "")), 15, CAPTION_COLOR))
	_left_page.add_child(note_box("Minha hipótese", "\"%s\"" % report.get("hypothesis", ""), HYPOTHESIS_TINT, true))
	if str(report.get("howTested", "")) != "":
		_left_page.add_child(note_box("Como eu testei", report["howTested"], TESTED_TINT, false))
	var result_label: String = HouseCloseupEntries.HYPOTHESIS_RESULT_LABELS.get(report.get("hypothesisResult"), "")
	if result_label != "":
		_left_page.add_child(page_label("Minha hipótese estava certa?  %s" % result_label, 17, CAPTION_COLOR))
	_left_page.add_child(note_box("O que eu descobri", report.get("discoveryText", ""), DISCOVERY_TINT, false))
	add_page_number(_left_page, page_number * 2 - 1)
	fill_report_right_page(report)
	add_page_number(_right_page, page_number * 2)


func fill_report_right_page(report: Dictionary) -> void:
	_right_page.add_child(build_drawing_frame(report.get("imageUrl")))
	if report.get("audioUrl") != null:
		var voice_button := Button.new()
		voice_button.text = "Ouvir a minha voz"
		voice_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		voice_button.pressed.connect(play_report_voice.bind(str(report["audioUrl"])))
		_right_page.add_child(voice_button)
	var stamps: Array = report.get("stamps", [])
	if not stamps.is_empty():
		_right_page.add_child(page_label("CARIMBOS DA FAMÍLIA", 14, CAPTION_COLOR))
		var stamp_line := PackedStringArray(stamps.map(func(stamp): return "%s (%s)" % [stamp.get("stampLabel", ""), stamp.get("author", "")]))
		_right_page.add_child(page_label("  ·  ".join(stamp_line), 17, Color("8c1f2a")))
	var feedback: String = report.get("emmaFeedback", "")
	if feedback != "":
		_right_page.add_child(build_emma_note(feedback))


static func upload_path(url: String) -> String:
	return SchoolCore.data_dir.path_join("uploads").path_join(url.get_file())


func build_drawing_frame(image_url) -> Control:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(PAGE_SIZE.x - 60, 230)
	var frame_style := GameTheme.flat_box(Color(0, 0, 0, 0.03), 6, 8, 8)
	frame_style.set_border_width_all(2)
	frame_style.border_color = Color(CAPTION_COLOR, 0.5)
	frame.add_theme_stylebox_override("panel", frame_style)
	var image := Image.load_from_file(upload_path(str(image_url))) if image_url != null else null
	if image == null:
		var empty_label := page_label("Sem desenho nesta descoberta", 17, Color(CAPTION_COLOR, 0.8))
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		frame.add_child(empty_label)
		return frame
	var picture := TextureRect.new()
	picture.texture = ImageTexture.create_from_image(image)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(picture)
	return frame


func play_report_voice(audio_url: String) -> void:
	var path := upload_path(audio_url)
	var stream: AudioStream = AudioStreamWAV.load_from_file(path) if path.ends_with(".wav") else AudioStreamOggVorbis.load_from_file(path) if path.ends_with(".ogg") else null
	if stream != null:
		_voice_player.stream = stream
		_voice_player.play()


func build_emma_note(feedback: String) -> PanelContainer:
	var note := PanelContainer.new()
	var note_style := GameTheme.flat_box(EMMA_TINT, 8, 12, 10)
	note.add_theme_stylebox_override("panel", note_style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	note.add_child(row)
	row.add_child(CharacterPortrait.build_portrait("professora_emma", "", SchoolCore.school_state, Vector2(64, 64)))
	var column := VBoxContainer.new()
	row.add_child(column)
	column.add_child(page_label("PROFESSORA EMMA DIZ", 14, Color("8c1f2a")))
	var words := page_label("\"%s\"" % feedback, 19, GameTheme.INK)
	words.custom_minimum_size.x = PAGE_SIZE.x - 160
	words.add_theme_font_override("font", load(HANDWRITING_FONT))
	column.add_child(words)
	return note


## Os textos das duas páginas abertas (para o teste da casa).
func visible_texts() -> PackedStringArray:
	var texts := PackedStringArray()
	for page in [_left_page, _right_page]:
		for label in page.find_children("*", "Label", true, false):
			if not label.is_queued_for_deletion() and not label.get_parent().is_queued_for_deletion():
				texts.append(label.text)
	return texts


func add_page_number(page: VBoxContainer, number: int) -> void:
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(spacer)
	var number_label := page_label(str(number), 15, CAPTION_COLOR)
	number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(number_label)


## As medalhas divididas pelas duas páginas, cada uma com o desenho dourado ou apagado.
func show_medal_spread(badges: Array, cover_color: Color) -> void:
	clear_pages(cover_color)
	var unlocked_count := badges.filter(func(badge): return badge.get("unlocked", false) == true).size()
	_left_page.add_child(page_label("Medalhas (%d de %d)" % [unlocked_count, badges.size()], 28, GameTheme.WOOD))
	var half := ceili((badges.size() + 1) / 2.0) - 1
	for badge_index in badges.size():
		(_left_page if badge_index < half else _right_page).add_child(build_medal_row(badges[badge_index]))


func build_medal_row(badge: Dictionary) -> HBoxContainer:
	var unlocked: bool = badge.get("unlocked", false) == true
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var medal := PixelSheet.build_sprite_rect(PixelSheet.CHARACTERS, GOLD_MEDAL_CELL if unlocked else LOCKED_MEDAL_CELL, Vector2(56, 56))
	row.add_child(medal)
	var column := VBoxContainer.new()
	row.add_child(column)
	var title := page_label(badge.get("title", "Medalha"), 19, GameTheme.WOOD if unlocked else Color(CAPTION_COLOR, 0.7))
	title.custom_minimum_size.x = PAGE_SIZE.x - 140
	column.add_child(title)
	var detail: String = badge.get("description", "") if unlocked else "Ainda não conquistada"
	var detail_label := page_label(detail, 15, CAPTION_COLOR)
	detail_label.custom_minimum_size.x = PAGE_SIZE.x - 140
	column.add_child(detail_label)
	return row
