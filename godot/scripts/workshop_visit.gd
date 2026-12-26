extends Node2D
## A oficina de montar na casa: a sala à direita da entrada, a porta trancada que a esconde
## (`workshop_door.gd`) e a bancada, onde ela monta (`workshop_panel.gd`). `-- --teste-oficina` abre uma
## escola de teste com a porta destrancada e a bancada já aberta.

const HouseLayout = preload("res://scripts/house_layout.gd")
const WorkshopDecor = preload("res://scripts/workshop_decor.gd")
const WorkshopPanel = preload("res://scripts/workshop_panel.gd")
const WorkshopDoor = preload("res://scripts/workshop_door.gd")
const RoomCover = preload("res://scripts/workshop_room_cover.gd")
const DOOR := {
	"kind": "workshop_door", "node": WorkshopDoor, "tile": Vector2(15.5, 14), "title": "Porta trancada", "verb": "Tentar abrir",
	"art": Rect2(-24, -48, 48, 102), "reach": Rect2(-110, -70, 86, 140), "prompt": Vector2(-40, -125), "solid": true,
	"texture": WorkshopDoor.LOCKED_PICTURE,
}
const WORKBENCH := {
	"kind": "workbench", "tile": Vector2(20, 12.4), "title": "Oficina de montar", "verb": "Montar",
	"art": Rect2(-120, -69, 240, 138), "reach": Rect2(-200, -120, 400, 230), "prompt": Vector2(0, -150), "solid": true,
	"texture": preload("res://art/oficina/bancada.png"),
}
## Onde ela fica quando o teste abre direto na oficina: na frente da bancada.
const TRIAL_ARRIVAL_TILE := Vector2(20, 14.6)
## A sala e o vão da porta, em tiles.
const ROOM_TILES := Rect2(15, 8, 9, 8)

var _house: Node
var _panel: WorkshopPanel
var _door: WorkshopDoor
var _cover: RoomCover


## Chamada antes de a menina entrar na cena, para ela ficar na frente dos móveis.
func build_workshop(house: Node) -> void:
	_house = house
	house.add_child(self)
	add_child(WorkshopDecor.new())
	house.add_house_object(WORKBENCH)
	_cover = RoomCover.new()
	house.add_child(_cover)
	_door = house.add_house_object(DOOR)
	_panel = WorkshopPanel.new()
	add_child(_panel)
	_panel.workshop_closed.connect(house._on_object_closeup_closed)
	SchoolCore.school_state_changed.connect(refresh_door)
	refresh_door()
	if SchoolCore.WORKSHOP_TRIAL_ARG in OS.get_cmdline_user_args():
		start_trial.call_deferred()


## Tranca ou abre conforme a regra. Com ela dentro da sala (os pais recomeçaram a escola de outro
## computador), a porta não fecha: tranca na próxima vez que o estado mudar ou o jogo abrir.
func refresh_door() -> void:
	var is_locked := not WorkshopDoor.is_unlocked(SchoolCore.school_state)
	if is_locked and _house._emma != null and ROOM_TILES.has_point(_house._emma.position / HouseLayout.TILE) and not _door.is_locked:
		return
	_door.set_locked(is_locked)
	_cover.visible = is_locked


func door():
	return _door


func start_trial() -> void:
	DisplayServer.window_set_title("Escola da Emma (teste da oficina)")
	_house._emma.position = TRIAL_ARRIVAL_TILE * HouseLayout.TILE
	_house._emma.view = "up"
	open_workshop()


func workshop_panel():
	return _panel


func is_workshop_open() -> bool:
	return _panel.is_workshop_open


## Usa a bancada ou a porta. Devolve falso quando o objeto é da casa.
func use_workshop_object(art_kind: String) -> bool:
	match art_kind:
		"workbench":
			open_workshop()
		"workshop_door":
			_door.try_to_open()
		_:
			return false
	return true


func open_workshop() -> void:
	_house._emma.can_walk = false
	GameSound.play_sound("book_place")
	_panel.open_workshop()
