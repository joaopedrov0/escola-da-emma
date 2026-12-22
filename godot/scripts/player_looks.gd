extends RefCounted
## As aparências da menina que anda pela casa, desenhadas à mão, ponto a ponto. Cada aparência tem
## a vista de frente (`down`), de costas (`up`) e de lado (`side`, virada para a direita; para a
## esquerda o desenho é espelhado), mais as pernas de lado no meio do passo (`side_step`, as quatro
## últimas linhas). Os quadros de andar de frente e de costas saem do próprio desenho: uma perna de
## cada vez sobe um ponto. Cada letra é uma cor da paleta e "." é transparente. Ela escolhe a
## aparência no espelho da entrada; a escolha fica no perfil dela (`playerLook`).

const DEFAULT_LOOK := "chapeu"
## Quadros de cada passo, em ordem: 0 é parada; 1 e 2 são os pés alternados.
const WALK_CYCLES := {"down": [1, 0, 2, 0], "up": [1, 0, 2, 0], "side": [1, 0]}
const LEG_ROWS := 4
const LOOKS := {
	## Tranças, chapéu de explorar, blusa verde e mochila.
	"chapeu": {
		"name": "Exploradora",
		"palette": {
			"K": Color("2a1d14"),
			"Y": Color("d9b26f"),
			"y": Color("8a5a2b"),
			"H": Color("6b3e1f"),
			"h": Color("8c5530"),
			"S": Color("f1c9a5"),
			"E": Color("2a1d14"),
			"G": Color("4f8f4a"),
			"g": Color("6fae5f"),
			"b": Color("7a4a24"),
			"n": Color("9a6a3a"),
			"c": Color("8a6a3f"),
			"B": Color("5a3a1e"),
			"R": Color("c0392b"),
		},
		"down": [
			".....KKKKKK.....",
			"....KYYYYYYK....",
			"...KYyyyyyyYK...",
			"..KYYYYYYYYYYK..",
			".KKKKKKKKKKKKKK.",
			"..KHHhHHHHhHHK..",
			"..KHSSSSSSSSHK..",
			".KHHSESSSSESHHK.",
			".KHHSSSSSSSSHHK.",
			".KHHKSSRRSSKHHK.",
			".KhKHKKSSKKHKhK.",
			".KHKKbGGGGbKKHK.",
			"..KSKgbGGbgKSK..",
			"..KSKGGbbGGKSK..",
			"..KSKGGGGGGKSK..",
			"...KKbbbbbbKK...",
			"....KccccccK....",
			"....KccKKccK....",
			"....KSSK.KSSK...",
			"....KSSK.KSSK...",
			"...KBBBK.KBBBK..",
			"...KKKKK.KKKKK..",
		],
		"up": [
			".....KKKKKK.....",
			"....KYYYYYYK....",
			"...KYyyyyyyYK...",
			"..KYYYYYYYYYYK..",
			".KKKKKKKKKKKKKK.",
			"..KHHHHHHHHHHK..",
			"..KHHhHHHHhHHK..",
			".KHHHHHHHHHHHHK.",
			".KHHHHHHHHHHHHK.",
			".KHHKHHHHHHKHHK.",
			".KhKHKKHHKKHKhK.",
			".KHKKbbbbbbKKHK.",
			"..KSKbnnnnbKSK..",
			"..KSKbnBBnbKSK..",
			"..KSKbbbbbbKSK..",
			"...KKGGGGGGKK...",
			"....KccccccK....",
			"....KccKKccK....",
			"....KSSK.KSSK...",
			"....KSSK.KSSK...",
			"...KBBBK.KBBBK..",
			"...KKKKK.KKKKK..",
		],
		"side": [
			".....KKKKKK.....",
			"....KYYYYYYK....",
			"...KYyyyyyyYK...",
			"..KYYYYYYYYYYYK.",
			".KKKKKKKKKKKKKKK",
			"...KHHHHHSSSK...",
			"..KHHHhHSSSSK...",
			"..KHHHHHSSESK...",
			"..KHHHHHSSSSK...",
			".KHKHHHKSSRK....",
			".KhKKKKKSSK.....",
			".KHKKbbGGGK.....",
			"..KKbnnbGGK.....",
			"...KbnnbSSK.....",
			"...KbbbbGGK.....",
			"....KKbbbbK.....",
			"....KccccK......",
			"....KccccK......",
			"....KSSSK.......",
			"....KSSSK.......",
			"....KBBBBK......",
			"....KKKKKK......",
		],
		"side_step": [
			"...KSSKSSK......",
			"..KSSK.KSSK.....",
			"..KBBK.KBBBK....",
			"..KKKK.KKKKK....",
		],
	},
	## Cabelo crespo com faixa amarela, óculos, jaleco e blusa roxa.
	"cientista": {
		"name": "Cientista",
		"palette": {
			"K": Color("1c1410"),
			"H": Color("2b1d14"),
			"h": Color("4a3226"),
			"Y": Color("f2c230"),
			"S": Color("8d5a3b"),
			"E": Color("1c1410"),
			"O": Color("d8e0e8"),
			"W": Color("f7f7f2"),
			"w": Color("d9dbe0"),
			"P": Color("7d4fb3"),
			"p": Color("9a6cd0"),
			"L": Color("5a3a6e"),
			"B": Color("3a3f4a"),
			"b": Color("e8e8e8"),
			"R": Color("b0413e"),
		},
		"down": [
			"....KKKKKKKK....",
			"...KHHhHHHhHK...",
			"..KHHHHhHHHHHK..",
			".KHhHHHHHHHhHHK.",
			".KHYYYYYYYYYYHK.",
			".KHHSSSSSSSSHHK.",
			"..KHSOOSSOOSHK..",
			"..KHSOEOSOEOHK..",
			"..KHSSOSSSOSHK..",
			"...KSSSRRSSSK...",
			"...KKKSSSSKKK...",
			"..KWWwKPPKwWWK..",
			".KWWWwPppPwWWWK.",
			".KSKWwPPPPwWKSK.",
			".KSKWwPPPPwWKSK.",
			"..KKWwLLLLwWKK..",
			"...KWwLLLLwWK...",
			"...KWWLKKLWWK...",
			"....KSSK.KSSK...",
			"....KSSK.KSSK...",
			"...KbbBK.KbbBK..",
			"...KKKKK.KKKKK..",
		],
		"up": [
			"....KKKKKKKK....",
			"...KHHhHHHhHK...",
			"..KHHHHhHHHHHK..",
			".KHhHHHHHHHhHHK.",
			".KHYYYYYYYYYYHK.",
			".KHHHHhHHHhHHHK.",
			"..KHHHHHHHHHHK..",
			"..KHHhHHHHhHHK..",
			"..KHHHHHHHHHHK..",
			"...KHHHHHHHHK...",
			"...KKKSSSSKKK...",
			"..KWWWWWWWWWWK..",
			".KWWWWWWWWWWWWK.",
			".KSKWWWWWWWWKSK.",
			".KSKWWWWWWWWKSK.",
			"..KKWWWwwWWWKK..",
			"...KWWWwwWWWK...",
			"...KWWLKKLWWK...",
			"....KSSK.KSSK...",
			"....KSSK.KSSK...",
			"...KbbBK.KbbBK..",
			"...KKKKK.KKKKK..",
		],
		"side": [
			"....KKKKKKK.....",
			"...KHHhHHHHK....",
			"..KHHHHhHHHHK...",
			".KHhHHHHHHHHHK..",
			".KHHYYYYYYYYK...",
			".KHHHHHSSSSSK...",
			"..KHHHHSOOSOK...",
			"..KHhHHSOEOSK...",
			"..KHHHHSSOSSK...",
			"...KHHKSSSRK....",
			"....KKKSSKK.....",
			"....KWWWwPK.....",
			"...KWWWWwPPK....",
			"...KWWWSSPPK....",
			"...KWWWSSwWK....",
			"....KWWwLLK.....",
			"....KWWwLLK.....",
			"....KWWLLK......",
			"....KSSSK.......",
			"....KSSSK.......",
			"....KbbBBK......",
			"....KKKKKK......",
		],
		"side_step": [
			"...KSSKSSK......",
			"..KSSK.KSSK.....",
			"..KbBK.KbbBK....",
			"..KKKK.KKKKK....",
		],
	},
	## Rabo de cavalo ruivo, sardas, capa de chuva amarela, jardineira e lupa.
	"aventureira": {
		"name": "Aventureira",
		"palette": {
			"K": Color("2a1a14"),
			"H": Color("c2562a"),
			"h": Color("e07a3e"),
			"S": Color("fbe0cf"),
			"s": Color("eab9a0"),
			"f": Color("d98d6a"),
			"E": Color("2a1a14"),
			"Y": Color("f2c94c"),
			"y": Color("d9a830"),
			"J": Color("3b6fb6"),
			"R": Color("c0392b"),
			"l": Color("a8dcf5"),
			"W": Color("ffffff"),
			"n": Color("7a4a24"),
		},
		"down": [
			"......KKKKK.......",
			"....KKHHHHHKK.....",
			"...KHHhHHHHHHK....",
			"..KHHHHHHHHhHKK...",
			"..KHSSSSSSSSHKhK..",
			"..KHSESSSSESHKhK..",
			"..KHSfSSSSfSHKHK..",
			"...KSSSssSSSK.KhK.",
			"....KKSSSSKK..KK..",
			"...KYYYJJYYYK.KKK.",
			"..KYYyYJJYyYYKlllK",
			"..KYKYyJJyYKYKlWlK",
			"..KSKYYJJYYKSKlllK",
			"..KSKyYJJYyKSnKKK.",
			"...KKYYYYYYKKn....",
			"....KJJJJJJK......",
			"....KJJKKJJK......",
			"....KJJK.KJJK.....",
			"....KSSK.KSSK.....",
			"....KSSK.KSSK.....",
			"...KRRRK.KRRRK....",
			"...KKKKK.KKKKK....",
		],
		"up": [
			"......KKKKK.......",
			"....KKHHHHHKK.....",
			"...KHHhHHHHHHK....",
			"..KHHHHHHHHhHK....",
			"..KHHHHHHHHHHK....",
			"..KHHhHHHHHHHK....",
			"..KHHHHHHHHHHK....",
			"...KHHHhHHHHK.....",
			"....KKHHHHKK......",
			"...KYYYKKYYYK.....",
			"..KYYYYYYYYYYK....",
			"..KYKYYYYYYKYK....",
			"..KSKYYYYYYKSK....",
			"..KSKYyyyyYKSK....",
			"...KKYYYYYYKK.....",
			"....KJJJJJJK......",
			"....KJJKKJJK......",
			"....KJJK.KJJK.....",
			"....KSSK.KSSK.....",
			"....KSSK.KSSK.....",
			"...KRRRK.KRRRK....",
			"...KKKKK.KKKKK....",
		],
		"side": [
			".....KKKKK........",
			"...KKHHHHHKK......",
			"..KHHHhHHHHHK.....",
			".KHHHHHHHHHHK.....",
			"KhKHHHHHSSSSK.....",
			"KhKHHHHSSSESK.....",
			"KHKHHHHSSfSSK.....",
			".KhKHHHSSSSsK.....",
			"..KK.KKKSSKK......",
			"....KYYYYJJK......",
			"....KYYYyJJYKKKK..",
			"....KYYYSSSKlllK..",
			"....KYYyYJKnlWlK..",
			"....KYYYYJnKlllK..",
			".....KYYYYK.KKK...",
			".....KJJJJK.......",
			".....KJJJJK.......",
			".....KJJJK........",
			".....KSSSK........",
			".....KSSSK........",
			".....KRRRRK.......",
			".....KKKKKK.......",
		],
		"side_step": [
			"....KSSKSSK.......",
			"...KSSK.KSSK......",
			"...KRRK.KRRRK.....",
			"...KKKK.KKKKK.....",
		],
	},
}

static var _texture_cache := {}


static func is_known_look(look: String) -> bool:
	return LOOKS.has(look)


## Quadro `frame` (0 parada, 1 e 2 no passo) da vista `view` (`down`, `up` ou `side`).
static func frame_texture(look: String, view: String, frame: int) -> Texture2D:
	var key := "%s/%s/%d" % [look, view, frame]
	if not _texture_cache.has(key):
		var drawing: Dictionary = LOOKS.get(look, LOOKS[DEFAULT_LOOK])
		_texture_cache[key] = paint_lines(frame_lines(drawing, view, frame), drawing["palette"])
	return _texture_cache[key]


static func frame_lines(drawing: Dictionary, view: String, frame: int) -> Array:
	var lines: Array = drawing[view]
	if frame == 0:
		return lines
	if view == "side":
		return lines.slice(0, lines.size() - LEG_ROWS) + drawing["side_step"]
	var legs := leg_spans(lines[lines.size() - 2])
	return lift_leg(lines, legs[mini(frame - 1, legs.size() - 1)])


## Começo e fim (exclusivo) de cada perna numa linha das pernas.
static func leg_spans(line: String) -> Array:
	var spans: Array = []
	var start := -1
	for x in line.length() + 1:
		var filled := x < line.length() and line[x] != "."
		if filled and start < 0:
			start = x
		elif not filled and start >= 0:
			spans.append(Vector2i(start, x))
			start = -1
	return spans


## A perna sobe um ponto: nas últimas linhas, cada ponto da perna pega o de baixo.
static func lift_leg(lines: Array, span: Vector2i) -> Array:
	var lifted: Array = lines.duplicate()
	for y in range(lines.size() - LEG_ROWS, lines.size()):
		var row: String = lifted[y]
		for x in range(span.x, span.y):
			row[x] = lines[y + 1][x] if y + 1 < lines.size() else "."
		lifted[y] = row
	return lifted


static func paint_lines(lines: Array, palette: Dictionary) -> ImageTexture:
	var image := Image.create(lines[0].length(), lines.size(), false, Image.FORMAT_RGBA8)
	for y in lines.size():
		for x in lines[y].length():
			var color_key: String = lines[y][x]
			if palette.has(color_key):
				image.set_pixel(x, y, palette[color_key])
	return ImageTexture.create_from_image(image)
