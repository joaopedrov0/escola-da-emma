extends RefCounted
## Quem é um personagem para a casa: nome, cor e retrato. O retrato é a imagem que os pais mandaram
## (pacote vindo pela sincronização, `SchoolCore.character_packs`), mostrada como veio; sem imagem, os
## embutidos usam o desenho do app dos pais (`art/personagens`, copiado por
## `tests/character-svgs.test.js`; o Diego tem uma imagem pronta, `neutro.png`, a mesma para toda
## expressão), e um personagem novo sem imagem vira um círculo com a inicial.

const LetterCatalog = preload("res://scripts/letter_catalog.gd")
const FALLBACK_COLOR := Color("6b4a2e")
const BUILTIN_ART_DIR := "res://art/personagens"
## Expressão padrão de cada personagem embutido (a mesma do app dos pais).
const BUILTIN_DEFAULT_EXPRESSIONS := {
	"professora_emma": "neutra",
	"chef_leo": "animado",
	"astro_robo": "neutro",
	"jardineiro_bento": "sorrindo",
	"diego": "neutro",
}

static var _texture_cache := {}


## `{name, color}` do personagem: o pacote, o nome e a cor que os pais salvaram (`identity`) ou o
## perfil de carta.
static func describe_character(character_id: String, state: Dictionary) -> Dictionary:
	var pack := LetterCatalog.find_character_pack(character_id)
	var profile := LetterCatalog.character_letter_profile(character_id, state)
	var identity := find_saved_identity(character_id, state)
	var color_text: String = pack.get("color", identity.get("color", profile.get("sealColor", "")))
	return {
		"name": pack.get("name", identity.get("name", profile.get("signature", character_id))),
		"color": Color.from_string(color_text, FALLBACK_COLOR),
	}


## Nome, papel e cor que os pais deram a um embutido na tela Editar do app, ou {}.
static func find_saved_identity(character_id: String, state: Dictionary) -> Dictionary:
	for saved in state.get("characterProfiles", []):
		if saved.get("id", "") == character_id:
			return saved.get("identity", {})
	return {}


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
		if image != null:
			image.generate_mipmaps()
		_texture_cache[image_path] = ImageTexture.create_from_image(image) if image != null else null
	return _texture_cache[image_path]


## Desenho de um embutido na expressão pedida (ou na padrão, se ele não tiver essa).
static func load_builtin_texture(character_id: String, expression: String) -> Texture2D:
	if not BUILTIN_DEFAULT_EXPRESSIONS.has(character_id):
		return null
	var art_path := "%s/%s/%s.svg" % [BUILTIN_ART_DIR, character_id, expression]
	if expression == "" or not ResourceLoader.exists(art_path):
		art_path = "%s/%s/%s.svg" % [BUILTIN_ART_DIR, character_id, BUILTIN_DEFAULT_EXPRESSIONS[character_id]]
	if not ResourceLoader.exists(art_path):
		art_path = art_path.get_basename() + ".png"
	return load(art_path)


## Retrato pronto para a cena: a imagem que os pais mandaram, o desenho de um embutido ou, sem
## nenhum dos dois, um círculo na cor do personagem com a inicial.
static func build_portrait(character_id: String, expression: String, state: Dictionary, portrait_size: Vector2) -> Control:
	var texture := load_expression_texture(character_id, expression)
	if texture == null:
		texture = load_builtin_texture(character_id, expression)
	if texture == null:
		return build_initial_badge(describe_character(character_id, state), portrait_size)
	var picture := TextureRect.new()
	picture.texture = texture
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.custom_minimum_size = portrait_size
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return picture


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
