extends Node2D
## A pizzaria do Diego na casa: decide se a porta da frente já abre, leva a menina para a sala e de
## volta, e cuida dos objetos de lá (a campainha do balcão, a mesa de máquinas e a porta de casa). A
## sala fica longe da casa, na mesma cena, com câmera própria. A porta foi feita para abrir um mapa da
## escola no futuro: hoje ela leva direto ao único lugar que existe.

const HouseLayout = preload("res://scripts/house_layout.gd")
const PizzeriaRoom = preload("res://scripts/pizzeria_room.gd")
const PizzeriaDecor = preload("res://scripts/pizzeria_decor.gd")
const DeskDrafts = preload("res://scripts/desk_drafts.gd")
const PizzeriaLevels = preload("res://scripts/pizzeria_levels.gd")
const MachineTablePanel = preload("res://scripts/machine_table_panel.gd")
const ThoughtBalloon = preload("res://scripts/thought_balloon.gd")
const TILE := HouseLayout.TILE
const CAMERA_ZOOM := Vector2(1.3, 1.3)
## Canto da sala, em tiles da casa: bem longe, para uma nunca aparecer na câmera da outra.
const ROOM_CORNER := Vector2(0, 60)
const ARRIVAL_TILE := ROOM_CORNER + Vector2(8.5, 8.9)
const HOME_ARRIVAL_TILE := Vector2(12.5, 14.6)
const THOUGHT_NOT_INVITED := "Ainda não tenho\naonde ir..."
const THOUGHT_LETTER_WAITING := "Chegou uma carta\npara mim!"
const FADE_SECONDS := 0.35
const FRONT_DOOR := {
	"kind": "front_door", "tile": Vector2(12.5, 16.0), "title": "Porta da frente", "verb": "Ir à pizzaria",
	"art": Rect2(-24, 0, 48, 48), "reach": Rect2(-42, -42, 84, 42), "prompt": Vector2(0, -172), "solid": false,
}
const ROOM_OBJECTS := [
	{
		"kind": "pizzeria_bell", "tile": ROOM_CORNER + Vector2(2.94, 4.87), "title": "Balcão do Diego", "verb": "Falar com o Diego",
		"art": Rect2(-13.5, -12, 27, 24), "reach": Rect2(-90, -110, 190, 220), "prompt": Vector2(0, -122), "solid": false,
		"texture": preload("res://art/pizzaria/campainha.png"),
	},
	{
		"kind": "machine_table", "tile": ROOM_CORNER + Vector2(10.82, 3.98), "title": "Mesa de máquinas", "verb": "Montar as máquinas",
		"art": Rect2(-126, -54, 252, 108), "reach": Rect2(-140, -110, 280, 220), "prompt": Vector2(-40, -122), "solid": true,
		"texture": preload("res://art/pizzaria/mesa-de-maquinas.png"),
	},
	{
		"kind": "pizzeria_exit", "tile": ROOM_CORNER + Vector2(8.5, 10.0), "title": "Porta de casa", "verb": "Voltar para casa",
		"art": Rect2(-24, 0, 48, 48), "reach": Rect2(-42, -42, 84, 42), "prompt": Vector2(0, -172), "solid": false,
	},
]

var is_visiting := false

var _house: Node
var _front_door
var _bell
var _table: MachineTablePanel
var _room_camera: Camera2D
var _house_camera: Camera2D
var _fade: ColorRect
var _fade_tween: Tween
## O capítulo de que o Diego já falou nesta visita: o sinal de novidade some da campainha.
var _announced_level_id := ""


## Monta a porta, a sala e os objetos. Chamada antes de a menina entrar na cena, para ela ficar na frente.
func build_pizzeria(house: Node) -> void:
	_house = house
	house.add_child(self)
	_front_door = house.add_house_object(FRONT_DOOR)
	for room_part in [PizzeriaRoom.new(), PizzeriaDecor.new()]:
		room_part.position = ROOM_CORNER * TILE
		add_child(room_part)
	for object_config in ROOM_OBJECTS:
		var room_object = house.add_house_object(object_config)
		if object_config["kind"] == "pizzeria_bell":
			_bell = room_object
	_bell.add_child(build_news_mark())
	_room_camera = Camera2D.new()
	_room_camera.zoom = CAMERA_ZOOM
	_room_camera.position = ROOM_CORNER * TILE + PizzeriaRoom.room_size_in_pixels() / 2.0
	add_child(_room_camera)
	_table = MachineTablePanel.new()
	add_child(_table)
	_table.table_closed.connect(house._on_object_closeup_closed)
	_table.chapter_finished.connect(talk_after_chapter)
	add_fade_layer()
	SchoolCore.school_state_changed.connect(refresh_pizzeria_signs)
	refresh_pizzeria_signs.call_deferred()


## Balãozinho com "!" em cima da campainha quando o Diego tem algo novo para dizer.
func build_news_mark() -> Control:
	var news_mark := ThoughtBalloon.build_thought_balloon("!", Vector2(0, -80))
	news_mark.name = "Novidade"
	news_mark.z_index = 1
	return news_mark


func add_fade_layer() -> void:
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 9
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	fade_layer.add_child(_fade)
	add_child(fade_layer)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func pizzeria_state() -> Dictionary:
	return SchoolCore.school_state.get("pizzeria", {})


func completed_levels() -> Array:
	return pizzeria_state().get("completedLevels", [])


## Os pais recomeçaram a escola: o convite vai chegar de novo, então ele deixa de estar lido e nenhum
## capítulo fica parado no meio.
func forget_old_visits() -> void:
	_house.mailbox_panel().forget_letter_read(pizzeria_state().get("invitationLetterId", ""))
	for level in PizzeriaLevels.LEVELS:
		DeskDrafts.delete_draft(PizzeriaLevels.draft_key(level["id"]))


## A porta abre quando ela já leu o convite (ou já terminou uma fase, em outro computador).
func refresh_pizzeria_signs() -> void:
	if not pizzeria_state().get("invited", false) and completed_levels().is_empty():
		forget_old_visits()
	var invitation_read: bool = _house.mailbox_panel().load_read_letter_ids().has(pizzeria_state().get("invitationLetterId", ""))
	if invitation_read or not completed_levels().is_empty():
		_front_door.thought_text = ""
	else:
		_front_door.thought_text = THOUGHT_LETTER_WAITING if pizzeria_state().get("invited", false) else THOUGHT_NOT_INVITED
	var has_new_chapter := PizzeriaLevels.has_new_chapter(pizzeria_state())
	_bell.get_node("Novidade").visible = has_new_chapter and PizzeriaLevels.current_level(pizzeria_state())["id"] != _announced_level_id
	_front_door.has_news = has_new_chapter and _front_door.is_usable()


func is_table_open() -> bool:
	return _table.is_table_open


func machine_table():
	return _table


func front_door():
	return _front_door


## Usa um dos objetos daqui. Devolve falso quando o objeto é da casa.
func use_pizzeria_object(art_kind: String) -> bool:
	match art_kind:
		"front_door":
			enter_pizzeria()
		"pizzeria_exit":
			leave_pizzeria()
		"pizzeria_bell":
			talk_at_counter()
		"machine_table":
			open_machine_table()
		_:
			return false
	return true


func enter_pizzeria() -> void:
	is_visiting = true
	_house_camera = get_viewport().get_camera_2d()
	move_player_to(ARRIVAL_TILE, "up")
	_room_camera.make_current()


func leave_pizzeria() -> void:
	is_visiting = false
	move_player_to(HOME_ARRIVAL_TILE, "up")
	if _house_camera != null:
		_house_camera.make_current()
		_house_camera.reset_smoothing()


func move_player_to(tile: Vector2, view: String) -> void:
	GameSound.play_sound("book_close")
	_house._emma.position = tile * TILE
	_house._emma.view = view
	_house._emma.queue_redraw()
	_fade.modulate.a = 1.0
	if _fade_tween:
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade, "modulate:a", 0.0, FADE_SECONDS)


## A campainha: o Diego conta o pedido novo, ou diz quando chega o próximo.
func talk_at_counter() -> void:
	_announced_level_id = PizzeriaLevels.current_level(pizzeria_state())["id"]
	talk_with_host(PizzeriaLevels.talk_at_counter(pizzeria_state()), "Ir para a mesa")


## A pizza saiu e ela a levou para o balcão. Se já há outro pedido, dá para ir direto para ele.
func talk_after_chapter(level: Dictionary) -> void:
	talk_with_host(level["talk_after"], "Ver o próximo pedido" if PizzeriaLevels.has_new_chapter(pizzeria_state()) else "")


## Conversa no balcão, na mesma cena das missões. Sem texto para o botão, ela só fecha.
func talk_with_host(lines: Array, end_text: String) -> void:
	_house._emma.can_walk = false
	GameSound.play_sound("paper_focus")
	var talk := PizzeriaLevels.build_talk_script(lines, str(pizzeria_state().get("hostId", "diego")), str(SchoolCore.school_state.get("mentorCharacterId", "professora_emma")))
	_house.mission_scene_panel().open_conversation(talk, end_text, go_from_talk)
	refresh_pizzeria_signs()


## O botão no fim da conversa: depois de um capítulo, o Diego conta o pedido novo; senão, vai à mesa.
func go_from_talk() -> void:
	_house.mission_scene_panel().close_mission_scene()
	if PizzeriaLevels.has_new_chapter(pizzeria_state()) and PizzeriaLevels.current_level(pizzeria_state())["id"] != _announced_level_id:
		talk_at_counter()
	else:
		open_machine_table()


func open_machine_table() -> void:
	_house._emma.can_walk = false
	GameSound.play_sound("book_place")
	_table.open_machine_table()
