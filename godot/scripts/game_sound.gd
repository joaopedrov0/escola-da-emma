extends Node
## Autoload `GameSound`: os efeitos sonoros CC0 da casa (`res://audio/`, ver `godot/CREDITS.md`). Cada
## som tem variações sorteadas e um pouco de variação de velocidade, para não soar repetido. Os testes
## automáticos (`--core-check`, `--house-check`) rodam sem som. Na pausa ela escolhe o volume (alto,
## baixo ou desligado); a escolha fica neste computador junto com a da tela cheia.

const SOUND_VARIANTS := {
	"paper_focus": ["paper-focus"], "paper_reveal": ["paper-reveal"], "paper_fold": ["paper-fold"], "paper_rub": ["paper-rub"],
	"ink": ["ink-1", "ink-2", "ink-3", "ink-4", "ink-5"], "wax_melt": ["wax-melt"],
	"book_slide": ["book-slide"], "book_place": ["book-place"], "book_open": ["book-open"], "book_close": ["book-close"],
	"book_flip": ["book-flip-1", "book-flip-2", "book-flip-3", "book-flip-4"],
	"step": ["step-1", "step-2", "step-3", "step-4"],
}
## Sons que tocam mais baixo (em dB), como os passos, que se repetem o tempo todo.
const SOUND_VOLUME_DB := {"step": -9.0}
const PITCH_SPREAD := 0.08
const PLAYER_COUNT := 4
## Volumes da pausa, em dB somados ao de cada som, na ordem em que o botão passa por eles.
const LEVELS := {"alto": 0.0, "baixo": -12.0, "desligado": -80.0}
const SETTINGS_PATH := "user://tela.cfg"

var is_muted := false
var sound_level := "alto"
var _players: Array[AudioStreamPlayer] = []
var _next_player := 0


func _ready() -> void:
	var user_args := OS.get_cmdline_user_args()
	is_muted = "--core-check" in user_args or "--house-check" in user_args
	for _index in PLAYER_COUNT:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	sound_level = saved_sound_level()


func saved_sound_level(path := SETTINGS_PATH) -> String:
	var config := ConfigFile.new()
	var level: String = str(config.get_value("som", "volume", "alto")) if config.load(path) == OK else "alto"
	return level if LEVELS.has(level) else "alto"


## Passa para o próximo volume (alto, baixo, desligado) e guarda a escolha.
func next_sound_level(path := SETTINGS_PATH) -> String:
	var levels: Array = LEVELS.keys()
	sound_level = levels[(levels.find(sound_level) + 1) % levels.size()]
	var config := ConfigFile.new()
	config.load(path)
	config.set_value("som", "volume", sound_level)
	config.save(path)
	return sound_level


## Toca um som pelo nome (`SOUND_VARIANTS`); um nome desconhecido não toca nada.
func play_sound(sound_name: String) -> void:
	if is_muted or sound_level == "desligado" or not SOUND_VARIANTS.has(sound_name):
		return
	var file_name: String = SOUND_VARIANTS[sound_name].pick_random()
	var player := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stream = load("res://audio/%s.ogg" % file_name)
	player.pitch_scale = randf_range(1.0 - PITCH_SPREAD, 1.0 + PITCH_SPREAD)
	player.volume_db = SOUND_VOLUME_DB.get(sound_name, 0.0) + LEVELS[sound_level]
	player.play()
