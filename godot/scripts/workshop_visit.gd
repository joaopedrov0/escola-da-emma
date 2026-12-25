extends Node2D
## A oficina de montar na casa: a sala à direita da entrada, aberta desde o começo, e a bancada, onde ela
## monta (`workshop_panel.gd`). `-- --teste-oficina` abre uma escola de teste já com a bancada aberta.

const HouseLayout = preload("res://scripts/house_layout.gd")
const WorkshopDecor = preload("res://scripts/workshop_decor.gd")
const WorkshopPanel = preload("res://scripts/workshop_panel.gd")
const WORKBENCH := {
	"kind": "workbench", "tile": Vector2(20, 12.4), "title": "Oficina de montar", "verb": "Montar",
	"art": Rect2(-120, -69, 240, 138), "reach": Rect2(-200, -120, 400, 230), "prompt": Vector2(0, -150), "solid": true,
	"texture": preload("res://art/oficina/bancada.png"),
}
## Onde ela fica quando o teste abre direto na oficina: na frente da bancada.
const TRIAL_ARRIVAL_TILE := Vector2(20, 14.6)

var _house: Node
var _panel: WorkshopPanel


## Chamada antes de a menina entrar na cena, para ela ficar na frente dos móveis.
func build_workshop(house: Node) -> void:
	_house = house
	house.add_child(self)
	add_child(WorkshopDecor.new())
	house.add_house_object(WORKBENCH)
	_panel = WorkshopPanel.new()
	add_child(_panel)
	_panel.workshop_closed.connect(house._on_object_closeup_closed)
	if SchoolCore.WORKSHOP_TRIAL_ARG in OS.get_cmdline_user_args():
		start_trial.call_deferred()


func start_trial() -> void:
	DisplayServer.window_set_title("Escola da Emma (teste da oficina)")
	_house._emma.position = TRIAL_ARRIVAL_TILE * HouseLayout.TILE
	_house._emma.view = "up"
	open_workshop()


func workshop_panel():
	return _panel


func is_workshop_open() -> bool:
	return _panel.is_workshop_open


## Usa a bancada. Devolve falso quando o objeto é da casa.
func use_workshop_object(art_kind: String) -> bool:
	if art_kind != WORKBENCH["kind"]:
		return false
	open_workshop()
	return true


func open_workshop() -> void:
	_house._emma.can_walk = false
	GameSound.play_sound("book_place")
	_panel.open_workshop()
