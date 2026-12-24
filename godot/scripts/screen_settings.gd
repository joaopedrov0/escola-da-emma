extends RefCounted
## Tela cheia ou janela. A escolha fica neste computador (`user://tela.cfg`), fora do banco da escola,
## e vale de novo na próxima vez que o jogo abre. A tela continua 1280×720 por dentro e só aumenta,
## com faixas pretas nas bordas quando o monitor não é 16:9, então os painéis não mudam de lugar.

const SETTINGS_PATH := "user://tela.cfg"
const SECTION := "tela"


static func is_fullscreen() -> bool:
	var mode := DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


static func saved_fullscreen(path := SETTINGS_PATH) -> bool:
	var config := ConfigFile.new()
	return config.load(path) == OK and bool(config.get_value(SECTION, "tela_cheia", false))


## Liga ou desliga a tela cheia e guarda a escolha.
static func set_fullscreen(on: bool, path := SETTINGS_PATH) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	var config := ConfigFile.new()
	config.load(path)
	config.set_value(SECTION, "tela_cheia", on)
	config.save(path)


## Ao abrir o jogo: volta para a tela cheia se foi assim que ela deixou.
static func apply_saved_choice() -> void:
	if saved_fullscreen():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
