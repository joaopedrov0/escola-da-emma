extends RefCounted
## Tela cheia ou janela. A escolha fica neste computador (`user://tela.cfg`), fora do banco da escola,
## e vale de novo na próxima vez que o jogo abre. A tela continua 1280×720 por dentro e só aumenta,
## com faixas pretas nas bordas quando o monitor não é 16:9, então os painéis não mudam de lugar.

const SETTINGS_PATH := "user://tela.cfg"
const SECTION := "tela"


## Sem escolha guardada (a primeira vez), o jogo abre em tela cheia: as letras ficam maiores.
static func saved_fullscreen(path := SETTINGS_PATH) -> bool:
	var config := ConfigFile.new()
	return config.load(path) != OK or bool(config.get_value(SECTION, "tela_cheia", true))


## Liga ou desliga a tela cheia e guarda a escolha.
static func set_fullscreen(on: bool, path := SETTINGS_PATH) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	var config := ConfigFile.new()
	config.load(path)
	config.set_value(SECTION, "tela_cheia", on)
	config.save(path)


## Ao abrir o jogo: tela cheia, a não ser que ela tenha escolhido janela.
static func apply_saved_choice() -> void:
	if saved_fullscreen():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
