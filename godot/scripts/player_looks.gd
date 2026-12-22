extends RefCounted
## As opções de aparência da menina que anda pela casa, desenhadas à mão, ponto a ponto, de frente.
## Cada desenho é uma lista de linhas; cada letra é uma cor da paleta dele e "." é transparente.
## Os personagens da história não ficam aqui: eles aparecem com a imagem que os pais mandaram.

const DEFAULT_LOOK := "chapeu"
const LOOKS := {
	## Exploradora de chapéu: tranças, chapéu de explorar, blusa verde e mochila.
	"chapeu": {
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
			"c": Color("8a6a3f"),
			"B": Color("5a3a1e"),
			"R": Color("c0392b"),
		},
		"lines": [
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
	},
	## Cientista: cabelo crespo com faixa amarela, óculos, jaleco e blusa roxa.
	"cientista": {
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
		"lines": [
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
	},
	## Aventureira: rabo de cavalo ruivo, sardas, capa de chuva amarela, jardineira e lupa.
	"aventureira": {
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
			"G": Color("8a8f99"),
			"g": Color("cfd6df"),
		},
		"lines": [
			"......KKKKK......",
			"....KKHHHHHKK....",
			"...KHHhHHHHHHK...",
			"..KHHHHHHHHhHKK..",
			"..KHSSSSSSSSHKhK.",
			"..KHSESSSSESHKhK.",
			"..KHSfSSSSfSHKHK.",
			"...KSSSssSSSK.KhK",
			"....KKSSSSKK..KK.",
			"...KYYYJJYYYK....",
			"..KYYyYJJYyYYK...",
			"..KYKYyJJyYKYK...",
			"..KSKYYJJYYKSKGK.",
			"..KSKyYJJYyKSGgGK",
			"...KKYYYYYYKKKGK.",
			"....KJJJJJJK.K...",
			"....KJJKKJJK.....",
			"....KJJK.KJJK....",
			"....KSSK.KSSK....",
			"....KSSK.KSSK....",
			"...KRRRK.KRRRK...",
			"...KKKKK.KKKKK...",
		],
	},
}

static var _texture_cache := {}


## A textura da aparência, montada ponto a ponto uma vez e guardada.
static func look_texture(look: String) -> Texture2D:
	if not _texture_cache.has(look):
		var drawing: Dictionary = LOOKS.get(look, LOOKS[DEFAULT_LOOK])
		var lines: Array = drawing["lines"]
		var image := Image.create(lines[0].length(), lines.size(), false, Image.FORMAT_RGBA8)
		for y in lines.size():
			for x in lines[y].length():
				var color_key: String = lines[y][x]
				if drawing["palette"].has(color_key):
					image.set_pixel(x, y, drawing["palette"][color_key])
		_texture_cache[look] = ImageTexture.create_from_image(image)
	return _texture_cache[look]
