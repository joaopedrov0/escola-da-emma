extends RefCounted
## Personagens desenhados à mão, pixel por pixel, a partir dos desenhos do autor (não é a imagem
## reduzida: cada ponto foi escolhido). Cada desenho é uma lista de linhas; cada letra é uma cor da
## paleta e "." é transparente. `portrait` é o busto das cartas e das cenas; `body` é o corpo inteiro,
## de frente, na escala da casa.

const PALETTE := {
	"K": Color("1a1420"),  ## contorno
	"H": Color("2b2335"),  ## cabelo
	"h": Color("40334f"),  ## cabelo, brilho
	"P": Color("6e4596"),  ## mecha roxa
	"p": Color("9a6cc6"),  ## mecha roxa clara
	"S": Color("f2e0dc"),  ## pele
	"s": Color("d6bcc0"),  ## pele, sombra
	"E": Color("8e44d4"),  ## olho violeta
	"e": Color("c9a0f5"),  ## brilho do olho
	"L": Color("5b3648"),  ## lábios
	"A": Color("3b3a45"),  ## armadura
	"a": Color("56555f"),  ## armadura, luz
	"G": Color("8b8a97"),  ## borda da armadura
	"g": Color("b7b6c2"),  ## brilho da borda
	"C": Color("26242c"),  ## casaco
	"B": Color("1d1b21"),  ## calça e botas
}
const EMMA_PORTRAIT := [
	"...........KKKKKKKKKK...........",
	".........KKHHHHHHHHHHKK.........",
	"........KHHHHhhHHHHHHHHK........",
	".......KHHHhhHHHHHHHHPHHK.......",
	"......KHHHhHHHHHHHHHHHPHHK......",
	"......KHHhHHHHHHHHHHHHHPHK......",
	".....KHHhHHHKKKHHHHHHHHPHHK.....",
	".....KHHHHHKSSSKKHHHHHHHPHK.....",
	"....KHHhHHKSSSSSSKHHHHHHHHHK....",
	"....KHHhHKSSSSSSSSKKHHHHPHHK....",
	"....KHPHKSSSSSSSSSSSKHHHHPHK....",
	"....KHPHKShhhSSSShhhKHHHPHK.....",
	"...KHHPHKSKKKSSSSKKKKHHHHPHHK...",
	"...KHHPHKSPEeSSSSPEeHHHHHPHHK...",
	"...KHHpHKSSEESSSSSEEHHHHHPHHK...",
	"...KHHPHKSSSSSSSSSSKHHHHHHPHK...",
	"...KHHPHKsSSSSSsSSSKHHHHHHPHK...",
	"...KHPHHKKsSSSSSSSSKHHHHHHPHHK..",
	"...KHPHHHKsSSLLLSSsKHHHHHHHPHK..",
	"..KHHPHHHKKsSSSSSSKKHHHHHHHPHHK.",
	"..KHHPHHHHKKssSSsKKHHHHHHHHHPHK.",
	"..KHPHHHHHHKKKssKKKHHHHHHHHHPHK.",
	"..KHPHHHHHKAAAssAAAKHHHHHHHHPHK.",
	"..KHPHHHKKAGAAAAAAGAKKHHHHHHHPHK",
	".KHHPHKKgggGAGAAGAGgggKKHHHHPHHK",
	".KHHPKgGGGAaAGAAGAaAGGGgKHHHHPHK",
	".KHPKgGaaaGAaAGGAaAGaaaGgKHHHPHK",
	".KHPKGaAAAGAAaAAaAAGAAAaGKHHPHHK",
	"KHHKGaAAAAaGAAAAAAGaAAAAaGKHHPHK",
	"KHPKGaAAAAAaGAAAAGaAAAAAaGKHHPHK",
	"KHPKGaAAAAAAaGAAGaAAAAAAaGKHPHHK",
	"KHPKGaAAAAAAAaGGaAAAAAAAaGKHPHHK",
]

const EMMA_BODY := [
	"......KKKKKK......",
	".....KHHHHHHK.....",
	"....KHHHhHHHPK....",
	"....KHhSSSSHPK....",
	"....KHSSSSSSHK....",
	"...KHHSEeSEeHPK...",
	"...KHPSSSSSSHPK...",
	"...KHPKSSLSSKHPK..",
	"..KHHPKKsssKKHPK..",
	"..KHPKAAAssAAKPHK.",
	".KHHKgGGAAAAGGgKHK",
	".KHKgGaGAGGAGaGgKK",
	".KHKGaAaGAAGaAaGK.",
	".KKaaKAAaGGaAAKaaK",
	"..KaaKAAAaaAAAKaaK",
	"..KGGKGGgGGgGGKGGK",
	"..KSSKAGAAAAGAKSSK",
	"...KKCCGAAAAGCCKK.",
	"....KCCAKBBKACCK..",
	"....KCCKBBBBKCCK..",
	"....KCCKBBBBKCCK..",
	"...KCCCKBKKBKCCCK.",
	"...KCCCKBKKBKCCCK.",
	"...KKKKKBKKBKKKKK.",
	".......KaKKaK.....",
	".......KBKKBK.....",
	"......KBBKKBBK....",
	"......KKKK.KKKK...",
]

const DRAWINGS := {
	"professora_emma": {"portrait": EMMA_PORTRAIT, "body": EMMA_BODY},
}

static var _texture_cache := {}


static func has_drawing(character_id: String, kind: String) -> bool:
	return DRAWINGS.get(character_id, {}).has(kind)


## A textura do desenho (`portrait` ou `body`), montada ponto a ponto uma vez e guardada.
static func drawing_texture(character_id: String, kind: String) -> Texture2D:
	var key := character_id + "/" + kind
	if not _texture_cache.has(key):
		var lines: Array = DRAWINGS[character_id][kind]
		var image := Image.create(lines[0].length(), lines.size(), false, Image.FORMAT_RGBA8)
		for y in lines.size():
			for x in lines[y].length():
				var color_key: String = lines[y][x]
				if PALETTE.has(color_key):
					image.set_pixel(x, y, PALETTE[color_key])
		_texture_cache[key] = ImageTexture.create_from_image(image)
	return _texture_cache[key]
