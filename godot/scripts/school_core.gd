extends Node
## Autoload `SchoolCore`: o núcleo em Rust da casa inteira. Abre o banco do jogo uma vez, guarda o
## estado da escola (o mesmo JSON que o app dos pais lê) e avisa quando a sincronização traz dados.

signal school_state_changed

const ScreenSettings = preload("res://scripts/screen_settings.gd")
const GAME_DATA_DIR := "user://"
const HOUSE_CHECK_DATA_DIR := "user://house-check/%d"
## `-- --teste-pizzaria`: uma escola de teste, separada da dela, já com três relatórios e o convite.
const PIZZERIA_TRIAL_ARG := "--teste-pizzaria"
const PIZZERIA_TRIAL_DATA_DIR := "user://teste-pizzaria"
const PIZZERIA_TRIAL_REPORTS := 3
## `-- --teste-oficina`: outra escola de teste, que abre direto na oficina de montar (protótipo).
const WORKSHOP_TRIAL_ARG := "--teste-oficina"
const WORKSHOP_TRIAL_DATA_DIR := "user://teste-oficina"

var core: Node = null
var school_state: Dictionary = {}
## Pacotes de personagem desta máquina (`EscolaCore.character_packs_json`), cada um com `imageDir`.
var character_packs: Array = []
var open_error := ""
## Pasta do banco do jogo (`user://` ou a do teste da casa); guarda também o que fica só nesta máquina.
var data_dir := ""


func _ready() -> void:
	var user_args := OS.get_cmdline_user_args()
	if "--core-check" in user_args:
		return
	if not "--house-check" in user_args:
		ScreenSettings.apply_saved_choice()
	var startup_dir := HOUSE_CHECK_DATA_DIR % Time.get_ticks_usec() if "--house-check" in user_args else GAME_DATA_DIR
	if WORKSHOP_TRIAL_ARG in user_args:
		startup_dir = WORKSHOP_TRIAL_DATA_DIR
	if PIZZERIA_TRIAL_ARG in user_args:
		startup_dir = PIZZERIA_TRIAL_DATA_DIR
	open_game_core(startup_dir)
	if PIZZERIA_TRIAL_ARG in user_args and is_core_open():
		prepare_pizzeria_trial()


func open_game_core(game_data_dir: String) -> void:
	data_dir = game_data_dir
	if not ClassDB.class_exists("EscolaCore"):
		open_error = "a biblioteca Rust não carregou (veja godot/README.md)"
		return
	core = ClassDB.instantiate("EscolaCore")
	add_child(core)
	open_error = core.open_store(game_data_dir)
	if open_error != "":
		return
	core.school_data_changed.connect(reload_school_state)
	reload_school_state()


## Entrega os relatórios que faltam para o convite do Diego chegar (só na escola de teste).
func prepare_pizzeria_trial() -> void:
	DisplayServer.window_set_title("Escola da Emma (teste da pizzaria)")
	if school_state.get("pizzeria", {}).get("invited", false):
		return
	for report_number in PIZZERIA_TRIAL_REPORTS:
		core.create_report(JSON.stringify({"discoveryText": "Relatório de teste %d" % (report_number + 1), "missionTitle": "Teste %d" % (report_number + 1)}))
	reload_school_state()


func is_core_open() -> bool:
	return core != null and open_error == "" and core.is_store_open()


func reload_school_state() -> void:
	if not is_core_open():
		return
	var parsed = JSON.parse_string(core.school_state_json())
	if parsed is Dictionary and not parsed.has("error"):
		school_state = parsed
	var packs = JSON.parse_string(core.character_packs_json())
	character_packs = packs if packs is Array else []
	school_state_changed.emit()
