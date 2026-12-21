extends RefCounted
## O relatório em blocos (o mesmo formato que o núcleo grava em `blocks`): título, parágrafo,
## desenho, gravação e "minha hipótese estava certa?". Daqui saem as seções sugeridas da mesa, a
## conversão dos relatórios antigos (em campos) e os blocos prontos para ler no livro da estante.

const GameTheme = preload("res://scripts/game_theme.gd")
const HANDWRITING_FONT: Font = preload("res://fonts/patrick-hand-400.woff2")
const NOTEBOOK_INK := Color("1f3f8f")
const HEADING_COLOR := Color("7a3b12")
const RESULT_LABELS := {"sim": "Sim, acertei!", "em_parte": "Em parte", "nao": "Não, descobri outra coisa"}
const RESULT_QUESTION := "Minha hipótese estava certa?"
## Seções sugeridas no relatório novo: título e a dica que aparece no parágrafo vazio.
const SUGGESTED_SECTIONS := [
	["Minha hipótese", "Eu achava que..."],
	["Como eu testei", "Para descobrir, eu..."],
	[RESULT_QUESTION, ""],
	["O que eu descobri", "Eu descobri que..."],
]
const IMAGE_HEIGHT := 220.0
const TEXT_FONT_SIZE := 22
const HEADING_FONT_SIZE := 22


## Blocos de um relatório; os antigos, sem `blocks`, viram blocos a partir dos campos.
static func report_blocks(report: Dictionary) -> Array:
	if report.get("blocks") is Array and not report["blocks"].is_empty():
		return report["blocks"]
	var blocks: Array = []
	for pair in [["Minha hipótese", "hypothesis"], ["Como eu testei", "howTested"], ["O que eu descobri", "discoveryText"]]:
		if str(report.get(pair[1], "")).strip_edges() != "":
			blocks.append({"type": "heading", "text": pair[0]})
			blocks.append({"type": "text", "text": str(report[pair[1]])})
	if RESULT_LABELS.has(report.get("hypothesisResult")):
		blocks.append({"type": "result", "value": report["hypothesisResult"]})
	for media in [["image", "imageUrl"], ["audio", "audioUrl"]]:
		if report.get(media[1]) != null:
			blocks.append({"type": media[0], "url": str(report[media[1]])})
	return blocks


## Os blocos sugeridos de um relatório novo (`hypothesis` vem da cena da missão, se houver).
static func suggested_blocks(hypothesis: String) -> Array:
	var blocks: Array = []
	for section in SUGGESTED_SECTIONS:
		if section[0] == RESULT_QUESTION:
			blocks.append({"type": "result", "value": ""})
			continue
		blocks.append({"type": "heading", "text": section[0]})
		blocks.append({"type": "text", "text": hypothesis if section[0] == "Minha hipótese" else "", "hint": section[1]})
	return blocks


static func upload_path(url: String) -> String:
	return SchoolCore.data_dir.path_join("uploads").path_join(url.get_file())


## Textura de um bloco de imagem: do arquivo gravado (`url`) ou do data URL ainda não entregue.
static func block_texture(block: Dictionary) -> Texture2D:
	var image := Image.new()
	var data_url: String = block.get("dataUrl", "")
	if data_url != "":
		var bytes := Marshalls.base64_to_raw(data_url.get_slice(",", 1))
		var load_error := image.load_png_from_buffer(bytes) if data_url.begins_with("data:image/png") else image.load_jpg_from_buffer(bytes) if data_url.begins_with("data:image/jp") else image.load_webp_from_buffer(bytes)
		return ImageTexture.create_from_image(image) if load_error == OK else null
	image = Image.load_from_file(upload_path(str(block.get("url", ""))))
	return ImageTexture.create_from_image(image) if image != null else null


static func block_audio(block: Dictionary) -> AudioStream:
	var data_url: String = block.get("dataUrl", "")
	if data_url != "":
		return AudioStreamWAV.load_from_buffer(Marshalls.base64_to_raw(data_url.get_slice(",", 1)))
	var path := upload_path(str(block.get("url", "")))
	if path.ends_with(".wav"):
		return AudioStreamWAV.load_from_file(path)
	return AudioStreamOggVorbis.load_from_file(path) if path.ends_with(".ogg") else null


static func styled_label(text: String, font_size: int, color: Color, width: float, handwritten: bool) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(width, 0)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if handwritten:
		label.add_theme_font_override("font", HANDWRITING_FONT)
	return label


static func picture_frame(texture: Texture2D, width: float) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.custom_minimum_size = Vector2(width, IMAGE_HEIGHT)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return picture


## Botão que toca a gravação de um bloco num tocador do próprio botão.
static func voice_button(block: Dictionary) -> Button:
	var play_button := Button.new()
	play_button.text = "Ouvir a gravação"
	play_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var player := AudioStreamPlayer.new()
	play_button.add_child(player)
	play_button.pressed.connect(func():
		if player.stream == null:
			player.stream = block_audio(block)
		player.play())
	return play_button


## Bloco pronto para ler no livro.
static func build_read_block(block: Dictionary, width: float) -> Control:
	match block.get("type", ""):
		"heading":
			return styled_label(str(block.get("text", "")), HEADING_FONT_SIZE, HEADING_COLOR, width, false)
		"text":
			return styled_label(str(block.get("text", "")), TEXT_FONT_SIZE, NOTEBOOK_INK, width, true)
		"result":
			return styled_label("%s  %s" % [RESULT_QUESTION, RESULT_LABELS.get(block.get("value"), "")], 18, HEADING_COLOR, width, false)
		"image":
			var texture := block_texture(block)
			return picture_frame(texture, width) if texture != null else styled_label("(desenho não encontrado)", 16, HEADING_COLOR, width, false)
	return voice_button(block)


## Altura aproximada de um bloco lido, para dividir o relatório em páginas.
static func estimate_read_height(block: Dictionary, width: float) -> float:
	match block.get("type", ""):
		"heading", "result":
			return 34.0
		"text":
			var chars_per_line := maxf(1.0, width / 10.0)
			var lines := 0
			for paragraph in str(block.get("text", "")).split("\n"):
				lines += ceili(maxf(1.0, paragraph.length()) / chars_per_line)
			return lines * 34.0 + 6.0
		"image":
			return IMAGE_HEIGHT + 8.0
	return 44.0
