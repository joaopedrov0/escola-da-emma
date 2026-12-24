extends RefCounted
## A arte das folhas de carta, a mesma do app dos pais (public/js/letters-art.js e letters-sheets.js):
## papel com textura (tools/gerar-texturas-de-papel.py), bordas rasgadas, selo de cera com emblema,
## brasão do papel timbrado e o raminho do papel botânico. Os emblemas são os mesmos SVG do app
## (o teste tests/letter-emblems.test.js confere que não se separaram) e viram textura pelo Godot.

const PAPER_TEXTURES := {"creme": "res://art/papel/creme.jpg", "caderno": "res://art/papel/caderno.jpg",
	"pergaminho": "res://art/papel/pergaminho.jpg", "noite": "res://art/papel/noite.jpg"}
## Qual textura cada papel usa, como em letters-paper.css (o botânico e o timbrado usam o creme).
const TEXTURE_OF_PAPER := {"caderno": "caderno", "pergaminho": "pergaminho", "estrelado": "noite", "botanico": "creme", "timbrado": "creme"}
const ENGRAVE_SHADE := "rgba(0,0,0,.38)"
const EMBLEMS := {
	"lupa": '<circle cx="20" cy="20" r="11" fill="none" stroke="currentColor" stroke-width="5"/><path d="M29 29l12 12" stroke="currentColor" stroke-width="6" stroke-linecap="round"/>',
	"carta": '<path d="M6 12h36v24H6z" fill="none" stroke="currentColor" stroke-width="3.6" stroke-linejoin="round"/><path d="M6 13l18 14 18-14" fill="none" stroke="currentColor" stroke-width="3.6" stroke-linejoin="round"/>',
	"estrela": '<path d="M24 4l5.8 12.4 13.6 1.6-10 9.2 2.8 13.4L24 33.6 11.8 40.6l2.8-13.4-10-9.2 13.6-1.6z" fill="currentColor"/>',
	"tomate": '<path d="M24 12c-12 0-18 9-18 17s7 14 18 14 18-6 18-14-6-17-18-17z" fill="currentColor"/><path d="M24 10l-3.4 5.4-6-1.4 3 5.2-4.6 3.4 6.4.8 2 5.2L24 24l2.6 4.6 2-5.2 6.4-.8-4.6-3.4 3-5.2-6 1.4z" fill="${ENGRAVE_SHADE}"/><path d="M24 10V4" stroke="currentColor" stroke-width="3.4" stroke-linecap="round"/>',
	"foguete": '<path d="M24 4c7 6 9 14 7 24H17c-2-10 0-18 7-24z" fill="currentColor"/><path d="M17 22l-7 8v6l8-4zM31 22l7 8v6l-8-4z" fill="currentColor"/><circle cx="24" cy="17" r="3.3" fill="${ENGRAVE_SHADE}"/><path d="M20 32h8l-4 11z" fill="currentColor"/>',
	"folha": '<path d="M8 40C8 20 20 8 41 7c1 21-10 33-31 33z" fill="currentColor"/><path d="M10 38C20 28 28 22 36 14" stroke="${ENGRAVE_SHADE}" stroke-width="2.6" fill="none" stroke-linecap="round"/>',
	"microscopio": '<path d="M20 5l9 4-3 8-9-4z" fill="currentColor"/><path d="M22 14l-4 10" stroke="currentColor" stroke-width="5"/><path d="M12 39h24" stroke="currentColor" stroke-width="5" stroke-linecap="round"/><path d="M14 31a11 11 0 0 0 18-3" fill="none" stroke="currentColor" stroke-width="4.5"/><path d="M24 31v8" stroke="currentColor" stroke-width="4.5"/>',
	"coroa": '<path d="M7 36L4 14l11 9 9-14 9 14 11-9-3 22z" fill="currentColor"/><rect x="7" y="38" width="34" height="5" rx="1.5" fill="currentColor"/>',
	"coruja": '<path d="M10 8l7 6h14l7-6v16c0 9-6 16-14 16S10 33 10 24z" fill="currentColor"/><circle cx="18" cy="24" r="6" fill="${ENGRAVE_SHADE}"/><circle cx="30" cy="24" r="6" fill="${ENGRAVE_SHADE}"/><circle cx="18" cy="24" r="2.4" fill="currentColor"/><circle cx="30" cy="24" r="2.4" fill="currentColor"/><path d="M21 30h6l-3 6z" fill="${ENGRAVE_SHADE}"/>',
	"atomo": '<g fill="none" stroke="currentColor" stroke-width="3"><ellipse cx="24" cy="24" rx="19" ry="7.5"/><ellipse cx="24" cy="24" rx="19" ry="7.5" transform="rotate(60 24 24)"/><ellipse cx="24" cy="24" rx="19" ry="7.5" transform="rotate(120 24 24)"/></g><circle cx="24" cy="24" r="4.2" fill="currentColor"/>',
	"pizza": '<path d="M7 13c10-7 24-7 34 0L24 44z" fill="currentColor"/><path d="M5 12c11-9 27-9 38 0" stroke="currentColor" stroke-width="5" fill="none" stroke-linecap="round"/><circle cx="19" cy="20" r="3.4" fill="${ENGRAVE_SHADE}"/><circle cx="29" cy="20" r="3.4" fill="${ENGRAVE_SHADE}"/><circle cx="24" cy="30" r="3.2" fill="${ENGRAVE_SHADE}"/>',
	"coracao": '<path d="M24 41C8 29 5 20 7 14c3-8 13-8 17-1 4-7 14-7 17 1 2 6-1 15-17 27z" fill="currentColor"/>',
	"cadeado": '<rect x="11" y="21" width="26" height="20" rx="4" fill="currentColor"/><path d="M16 21v-6a8 8 0 0 1 16 0v6" fill="none" stroke="currentColor" stroke-width="4"/>',
}
const BOTANIC_DECORATION := '<g fill="none" stroke="#4d7a4f" stroke-width="1.4" stroke-linecap="round"><path d="M4 96C10 60 30 32 62 14"/><path d="M14 78c10-2 16-8 20-16M22 62c9 0 15-5 19-12M32 48c8 0 13-4 17-10M10 90c-2-9 2-17 9-22"/></g><g fill="#6a9a62" opacity=".55"><path d="M34 62c8-1 14-6 16-13-8 0-14 5-16 13z"/><path d="M24 76c7-1 12-5 14-11-7 0-12 4-14 11z"/><path d="M44 46c7-1 12-5 14-11-7 0-12 4-14 11z"/></g>'

static var _texture_cache := {}


static func paper_texture(paper: String) -> Texture2D:
	return load(PAPER_TEXTURES[TEXTURE_OF_PAPER.get(paper, "creme")])


## Um sorteio que dá sempre o mesmo resultado para o mesmo texto (a mesma carta rasga igual).
static func seeded_random(seed_text: String) -> RandomNumberGenerator:
	var random := RandomNumberGenerator.new()
	random.seed = hash(seed_text)
	return random


## Contorno de papel rasgado nas bordas pedidas, como `buildTornPolygon` do app (passo e dente em %).
static func torn_outline(sheet_size: Vector2, seed_text: String, edges: Array, jag: float, step := 2.2) -> PackedVector2Array:
	var random := seeded_random(seed_text)
	var wobble := func(base: float, edge: String) -> float:
		return base + (random.randf() - 0.5) * 2.0 * jag if edge in edges else base
	var outline := PackedVector2Array()
	var steps := int(100.0 / step)
	for i in steps + 1:
		outline.append(Vector2(i * step, wobble.call(0.0, "top")))
	for i in steps + 1:
		outline.append(Vector2(wobble.call(100.0, "right"), i * step))
	for i in steps + 1:
		outline.append(Vector2(100.0 - i * step, wobble.call(100.0, "bottom")))
	for i in steps + 1:
		outline.append(Vector2(wobble.call(0.0, "left"), 100.0 - i * step))
	for i in outline.size():
		outline[i] = Vector2(clampf(outline[i].x, -1, 101), clampf(outline[i].y, -1, 101)) * sheet_size / 100.0
	return outline


static func mix_hex(hex: String, other: Color, amount: float) -> String:
	return "#" + Color(hex).lerp(other, amount).to_html(false)


static func emblem_svg(emblem: String) -> String:
	return str(EMBLEMS.get(emblem, EMBLEMS["lupa"])).replace("${ENGRAVE_SHADE}", ENGRAVE_SHADE)


static func wax_blob_path(random: RandomNumberGenerator) -> String:
	var points := []
	for i in 16:
		var angle := i / 16.0 * TAU
		var radius := 43.0 + random.randf() * 5.0 - (1.5 if i % 2 == 1 else 0.0)
		points.append(Vector2(50 + cos(angle) * radius, 50 + sin(angle) * radius))
	var middle := func(a: Vector2, b: Vector2) -> String:
		return "%.1f,%.1f" % [(a.x + b.x) / 2, (a.y + b.y) / 2]
	var path: String = "M" + middle.call(points[15], points[0])
	for i in 16:
		path += "Q%.1f,%.1f %s" % [points[i].x, points[i].y, middle.call(points[i], points[(i + 1) % 16])]
	return path + "Z"


## O selo de cera do app (`buildWaxSealSVG`): gota irregular com brilho, anel e o emblema gravado.
static func wax_seal_texture(emblem: String, wax_hex: String, seed_text: String, pixels: int) -> Texture2D:
	var key := "selo|%s|%s|%s|%d" % [emblem, wax_hex, seed_text, pixels]
	if not _texture_cache.has(key):
		var emblem_markup := emblem_svg(emblem)
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100" width="100" height="100"><defs><radialGradient id="cera" cx="36%%" cy="30%%" r="80%%"><stop offset="0" stop-color="%s"/><stop offset=".5" stop-color="%s"/><stop offset="1" stop-color="%s"/></radialGradient></defs>' % [mix_hex(wax_hex, Color.WHITE, 0.28), wax_hex, mix_hex(wax_hex, Color.BLACK, 0.45)]
		svg += '<path d="%s" fill="url(#cera)" stroke="rgba(0,0,0,.35)" stroke-width="1.2"/>' % wax_blob_path(seeded_random(seed_text))
		svg += '<circle cx="50" cy="50" r="31" fill="none" stroke="rgba(0,0,0,.28)" stroke-width="2.4"/><circle cx="50" cy="50" r="31" fill="none" stroke="rgba(255,255,255,.26)" stroke-width="1.2" transform="translate(.9 .9)"/>'
		svg += '<g transform="translate(50 50) scale(.8) translate(-24 -24)" color="rgba(255,255,255,.3)"><g transform="translate(-1.3 -1.3)">%s</g></g>' % emblem_markup
		svg += '<g transform="translate(50 50) scale(.8) translate(-24 -24)" color="%s">%s</g></svg>' % [mix_hex(wax_hex, Color.BLACK, 0.42), emblem_markup]
		_texture_cache[key] = texture_from_svg(svg, pixels / 100.0)
	return _texture_cache[key]


## O brasão do papel timbrado: o emblema do personagem na cor dele (ou apagado, na marca d'água).
static func crest_texture(emblem: String, color_hex: String, pixels: int) -> Texture2D:
	var key := "brasao|%s|%s|%d" % [emblem, color_hex, pixels]
	if not _texture_cache.has(key):
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48" width="48" height="48"><g color="%s">%s</g></svg>' % [color_hex, emblem_svg(emblem)]
		_texture_cache[key] = texture_from_svg(svg, pixels / 48.0)
	return _texture_cache[key]


static func botanic_texture(pixels: int) -> Texture2D:
	var key := "botanico|%d" % pixels
	if not _texture_cache.has(key):
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100" width="100" height="100">%s</svg>' % BOTANIC_DECORATION
		_texture_cache[key] = texture_from_svg(svg, pixels / 100.0)
	return _texture_cache[key]


static func texture_from_svg(svg: String, scale: float) -> Texture2D:
	var image := Image.new()
	if image.load_svg_from_string(svg, scale) != OK:
		return null
	return ImageTexture.create_from_image(image)
