extends RefCounted
## Quem é um personagem para a casa: nome, cor e retrato. Pacotes importados (vindos pela
## sincronização, `SchoolCore.character_packs`) trazem nome, cor e as imagens das expressões; os
## embutidos usam o perfil de carta do catálogo (assinatura e cor do selo) e um retrato em pixel art:
## desenhado à mão (`hand_drawn_characters.gd`) ou, sem desenho ainda, da folha de personagens da Kenney.

const LetterCatalog = preload("res://scripts/letter_catalog.gd")
const PixelSheet = preload("res://scripts/pixel_sheet.gd")
const HandDrawnCharacters = preload("res://scripts/hand_drawn_characters.gd")
const FALLBACK_COLOR := Color("6b4a2e")
## Retrato de cada personagem embutido na folha de personagens.
const BUILTIN_SPRITE_CELLS := {
	"chef_leo": Vector2i(0, 6),
	"astro_robo": Vector2i(1, 11),
	"jardineiro_bento": Vector2i(1, 6),
}

static var _texture_cache := {}


## `{name, color}` do personagem: o pacote vale mais que o perfil de carta.
static func describe_character(character_id: String, state: Dictionary) -> Dictionary:
	var pack := LetterCatalog.find_character_pack(character_id)
	var profile := LetterCatalog.character_letter_profile(character_id, state)
	var color_text: String = pack.get("color", profile.get("sealColor", ""))
	return {
		"name": pack.get("name", profile.get("signature", character_id)),
		"color": Color.from_string(color_text, FALLBACK_COLOR),
	}


## Arquivo da expressão no pacote: a própria, o apelido dela ou a expressão padrão.
static func resolve_expression_file(pack: Dictionary, expression: String) -> String:
	var expressions: Dictionary = pack.get("expressions", {})
	var key := expression if expressions.has(expression) else str(pack.get("aliases", {}).get(expression, pack.get("defaultExpression", "")))
	return str(expressions.get(key, expressions.get(pack.get("defaultExpression", ""), "")))


static func load_expression_texture(character_id: String, expression: String) -> Texture2D:
	var pack := LetterCatalog.find_character_pack(character_id)
	var file_name := resolve_expression_file(pack, expression)
	if file_name == "":
		return null
	var image_path := str(pack.get("imageDir", "")).path_join(file_name)
	if not _texture_cache.has(image_path):
		var image := Image.load_from_file(image_path)
		_texture_cache[image_path] = ImageTexture.create_from_image(image) if image != null else null
	return _texture_cache[image_path]


## Retrato pronto para a cena: a imagem do pacote, o pixel art de um embutido ou, sem nenhum dos dois,
## um círculo na cor do personagem com a inicial.
static func build_portrait(character_id: String, expression: String, state: Dictionary, portrait_size: Vector2) -> Control:
	var texture := load_expression_texture(character_id, expression)
	if texture != null:
		var picture := TextureRect.new()
		picture.texture = texture
		picture.custom_minimum_size = portrait_size
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		return picture
	if HandDrawnCharacters.has_drawing(character_id, "portrait"):
		var drawing := TextureRect.new()
		drawing.texture = HandDrawnCharacters.drawing_texture(character_id, "portrait")
		drawing.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		drawing.custom_minimum_size = portrait_size
		drawing.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		drawing.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		return drawing
	if BUILTIN_SPRITE_CELLS.has(character_id):
		return PixelSheet.build_sprite_rect(PixelSheet.CHARACTERS, BUILTIN_SPRITE_CELLS[character_id], portrait_size)
	return build_initial_badge(describe_character(character_id, state), portrait_size)


static func build_initial_badge(character: Dictionary, portrait_size: Vector2) -> Control:
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2.ONE * minf(portrait_size.x, portrait_size.y) * 0.8
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = character["color"]
	badge_style.set_corner_radius_all(int(badge.custom_minimum_size.x / 2.0))
	badge.add_theme_stylebox_override("panel", badge_style)
	var initial := Label.new()
	initial.text = str(character["name"]).substr(0, 1).to_upper()
	initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	initial.add_theme_font_size_override("font_size", int(badge.custom_minimum_size.x * 0.5))
	initial.add_theme_color_override("font_color", Color.WHITE)
	badge.add_child(initial)
	return badge
