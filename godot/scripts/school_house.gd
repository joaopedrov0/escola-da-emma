extends Node2D
## Cena principal: monta a casa em T, a Emma, os quatro objetos e o painel de perto.
## Mural, estante e correio mostram os dados reais do banco do jogo (autoload `SchoolCore`).

const GameTheme = preload("res://scripts/game_theme.gd")
const HouseLayout = preload("res://scripts/house_layout.gd")
const HouseDecor = preload("res://scripts/house_decor.gd")
const EmmaPlayer = preload("res://scripts/emma_player.gd")
const HouseInteractable = preload("res://scripts/house_interactable.gd")
const MissionBoardPanel = preload("res://scripts/mission_board_panel.gd")
const ReportDeskPanel = preload("res://scripts/report_desk_panel.gd")
const MissionScenePanel = preload("res://scripts/mission_scene_panel.gd")
const ParentSettingsPanel = preload("res://scripts/parent_settings_panel.gd")
const MailboxPanel = preload("res://scripts/mailbox_panel.gd")
const LetterComposePanel = preload("res://scripts/letter_compose_panel.gd")
const LibraryPanel = preload("res://scripts/library_panel.gd")
const LookPickerPanel = preload("res://scripts/look_picker_panel.gd")
const PausePanel = preload("res://scripts/pause_panel.gd")
const ControlsGuide = preload("res://scripts/controls_guide.gd")
const GameUpdate = preload("res://scripts/game_update.gd")
const UpdateNotice = preload("res://scripts/update_notice.gd")
const PizzeriaVisit = preload("res://scripts/pizzeria_visit.gd")
const WorkshopVisit = preload("res://scripts/workshop_visit.gd")
const HouseNews = preload("res://scripts/house_news.gd")
const TILE := HouseLayout.TILE
const CAMERA_ZOOM := Vector2(1.3, 1.3)

## Os objetos da casa, com posição em tiles: cada um abre o painel dele (`open_house_object_closeup`).
const HOUSE_OBJECTS := [
	{
		"kind": "mailbox", "tile": Vector2(10.6, 14.2), "title": "Correio", "verb": "Ler as cartas",
		"art": Rect2(-18, -27, 36, 45), "reach": Rect2(-60, -60, 120, 120), "prompt": Vector2(0, -100),
		"solid": true,
	},
	{
		"kind": "mural", "tile": Vector2(12.5, 0.75), "title": "Mural de Missões", "verb": "Ver as missões",
		"art": Rect2(-108, -27, 216, 51), "reach": Rect2(-120, 0, 240, 110), "prompt": Vector2(0, -22),
		"solid": false,
	},
	{
		"kind": "shelf", "tile": Vector2(4.5, 1.0), "title": "Biblioteca", "verb": "Abrir a estante",
		"art": Rect2(-120, -12, 240, 48), "reach": Rect2(-140, 0, 280, 120), "prompt": Vector2(0, -30),
		"solid": true,
	},
	{
		"kind": "desk", "tile": Vector2(20.5, 3.5), "title": "Sala de Escrita", "verb": "Escrever",
		"art": Rect2(-72, -24, 144, 48), "reach": Rect2(-100, -70, 200, 140), "prompt": Vector2(0, -100),
		"solid": true,
	},
	{
		"kind": "mirror", "tile": Vector2(14.45, 11.6), "title": "Espelho", "verb": "Trocar de roupa",
		"art": Rect2(-15, -36, 30, 51), "reach": Rect2(-80, -60, 100, 120), "prompt": Vector2(-20, -100),
		"solid": true,
	},
]

var _emma
var _mission_board
var _report_desk
var _mission_scene
var _parent_settings
var _mailbox
var _letter_compose
var _library
var _look_picker
var _pause
var _controls_guide
var _game_update
var _update_notice
var _pizzeria
var _workshop
## Personagem da conversa de onde ela foi escrever; ao fechar a carta, o correio volta nele.
var _compose_from_mailbox := ""
var _house_objects: Array = []
var _nearest_object = null
var _open_object = null


func _ready() -> void:
	GameTheme.apply_to_default_theme()
	register_house_controls()
	add_child(HouseLayout.new())
	add_child(HouseDecor.new())
	for object_config in HOUSE_OBJECTS:
		add_house_object(object_config)
	_pizzeria = PizzeriaVisit.new()
	_pizzeria.build_pizzeria(self)
	_workshop = WorkshopVisit.new()
	_workshop.build_workshop(self)
	add_emma_with_camera()
	SchoolCore.school_state_changed.connect(wear_saved_look)
	wear_saved_look()
	_mission_board = MissionBoardPanel.new()
	add_child(_mission_board)
	_mission_board.board_closed.connect(_on_object_closeup_closed)
	_mission_board.question_pinned.connect(_on_question_pinned)
	_report_desk = ReportDeskPanel.new()
	add_child(_report_desk)
	_report_desk.desk_closed.connect(_on_object_closeup_closed)
	_parent_settings = ParentSettingsPanel.new()
	add_child(_parent_settings)
	_parent_settings.settings_closed.connect(_on_object_closeup_closed)
	_mailbox = MailboxPanel.new()
	add_child(_mailbox)
	_mailbox.mailbox_closed.connect(_on_object_closeup_closed)
	_mailbox.mailbox_closed.connect(_pizzeria.refresh_pizzeria_signs)
	_mailbox.compose_requested.connect(open_letter_compose_from_mailbox)
	_letter_compose = LetterComposePanel.new()
	add_child(_letter_compose)
	_letter_compose.compose_closed.connect(_on_letter_compose_closed)
	_library = LibraryPanel.new()
	add_child(_library)
	_library.library_closed.connect(_on_object_closeup_closed)
	_report_desk.letter_requested.connect(open_letter_compose)
	add_look_picker()
	_mission_scene = MissionScenePanel.new()
	add_child(_mission_scene)
	_mission_scene.scene_closed.connect(_on_object_closeup_closed)
	_mission_scene.report_requested.connect(open_desk_after_mission_scene)
	_mission_board.mission_scene_requested.connect(open_mission_scene)
	_mission_board.report_requested.connect(func(mission_id): open_desk_after_mission_scene(mission_id, ""))
	SchoolCore.school_state_changed.connect(_on_school_state_changed)
	add_pause_and_guide()
	refresh_house_news()


func register_house_controls() -> void:
	register_action_keys("move_left", [KEY_A, KEY_LEFT])
	register_action_keys("move_right", [KEY_D, KEY_RIGHT])
	register_action_keys("move_up", [KEY_W, KEY_UP])
	register_action_keys("move_down", [KEY_S, KEY_DOWN])
	register_action_keys("interact", [KEY_E])


func register_action_keys(action_name: String, physical_keys: Array) -> void:
	if InputMap.has_action(action_name):
		return
	InputMap.add_action(action_name)
	for physical_key in physical_keys:
		var key_event := InputEventKey.new()
		key_event.physical_keycode = physical_key
		InputMap.action_add_event(action_name, key_event)


func add_house_object(object_config: Dictionary):
	var house_object = object_config.get("node", HouseInteractable).new()
	house_object.art_kind = object_config["kind"]
	house_object.art_texture = object_config.get("texture")
	house_object.object_title = object_config["title"]
	house_object.prompt_verb = object_config["verb"]
	house_object.art_rect = object_config["art"]
	house_object.reach_rect = object_config["reach"]
	house_object.prompt_position = object_config["prompt"]
	house_object.blocks_walking = object_config["solid"]
	house_object.position = object_config["tile"] * TILE
	add_child(house_object)
	_house_objects.append(house_object)
	return house_object


## O espelho da entrada: ao vestir uma aparência, a menina da casa troca na hora.
func add_look_picker() -> void:
	_look_picker = LookPickerPanel.new()
	add_child(_look_picker)
	_look_picker.picker_closed.connect(_on_object_closeup_closed)
	_look_picker.look_chosen.connect(func(look): _emma.look = look)


## A aparência guardada no perfil (escolhida no espelho, aqui ou no outro computador).
func wear_saved_look() -> void:
	_emma.look = str(SchoolCore.school_state.get("student", {}).get("playerLook", _emma.look))


func add_emma_with_camera() -> void:
	_emma = EmmaPlayer.new()
	_emma.position = Vector2(12.5, 14.5) * TILE
	add_child(_emma)
	var follow_camera := Camera2D.new()
	follow_camera.zoom = CAMERA_ZOOM
	follow_camera.position_smoothing_enabled = true
	var house_size: Vector2 = HouseLayout.house_size_in_pixels()
	follow_camera.limit_left = 0
	follow_camera.limit_top = 0
	follow_camera.limit_right = int(house_size.x)
	follow_camera.limit_bottom = int(house_size.y)
	_emma.add_child(follow_camera)
	follow_camera.make_current()
	follow_camera.reset_smoothing()


## O guia de teclas no canto de baixo e a pausa (Esc), que mostra o nome dela e os ajustes dos pais.
func add_pause_and_guide() -> void:
	var guide_layer := CanvasLayer.new()
	_controls_guide = ControlsGuide.new()
	guide_layer.add_child(_controls_guide)
	add_child(guide_layer)
	_pause = PausePanel.new()
	add_child(_pause)
	_pause.pause_closed.connect(_on_object_closeup_closed)
	_pause.parent_settings_requested.connect(open_parent_settings)
	add_game_update()


## Busca de versão nova do jogo ao abrir (sem internet, nada aparece) e o bilhete com o botão.
func add_game_update() -> void:
	_game_update = GameUpdate.new()
	add_child(_game_update)
	_update_notice = UpdateNotice.new()
	add_child(_update_notice)
	_update_notice.watch_updater(_game_update)
	_update_notice.notice_closed.connect(_on_object_closeup_closed)
	_pause.update_requested.connect(open_update_dialog)
	_game_update.check_for_update()


func open_update_dialog() -> void:
	_emma.can_walk = false
	_update_notice.open_update_dialog()


func _process(_delta: float) -> void:
	# O guia de teclas é para andar: some enquanto um painel está aberto, para não ficar embaixo das dicas dele.
	_controls_guide.visible = not is_any_panel_open()
	_nearest_object = find_nearest_reachable_object()
	for house_object in _house_objects:
		house_object.show_interact_prompt(house_object == _nearest_object)


func find_nearest_reachable_object():
	if is_any_panel_open():
		return null
	var nearest_object = null
	var nearest_distance := INF
	for house_object in _house_objects:
		if not house_object.is_within_reach(_emma.global_position):
			continue
		var object_distance: float = house_object.global_position.distance_to(_emma.global_position)
		if object_distance < nearest_distance:
			nearest_object = house_object
			nearest_distance = object_distance
	return nearest_object


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not is_any_panel_open():
		open_pause_menu()
		get_viewport().set_input_as_handled()
		return
	if not event.is_action_pressed("interact") or _nearest_object == null:
		return
	if is_any_panel_open() or not _nearest_object.is_usable():
		return
	open_house_object_closeup(_nearest_object)
	get_viewport().set_input_as_handled()


func is_any_panel_open() -> bool:
	return (_mission_board.is_board_open or _report_desk.is_desk_open or _parent_settings.is_settings_open
		or _mailbox.is_mailbox_open or _letter_compose.is_compose_open or _mission_scene.is_scene_open or _library.is_library_open
		or _look_picker.is_picker_open or _pause.is_pause_open or _update_notice.is_dialog_open or _pizzeria.is_table_open()
		or _workshop.is_workshop_open())


func open_pause_menu() -> void:
	_emma.can_walk = false
	_pause.open_pause(SchoolCore.school_state, _update_notice.available_version())


## A pausa e o guia de teclas (para o teste da casa).
func pause_panel():
	return _pause


func controls_guide():
	return _controls_guide


func game_update():
	return _game_update


func update_notice():
	return _update_notice


func open_parent_settings() -> void:
	_emma.can_walk = false
	_parent_settings.open_parent_settings()


## O espelho (para o teste da casa trocar a aparência).
func look_picker_panel():
	return _look_picker


## Os ajustes dos pais (para o teste da casa conferir o pareamento e o "Esquecer").
func parent_settings_panel():
	return _parent_settings


## Abre o painel do objeto: mesa (relatório), correio, estante ou mural. Sem o banco aberto, nada abre
## e um aviso vai para o log.
func open_house_object_closeup(house_object) -> void:
	if not SchoolCore.is_core_open():
		push_warning("banco do jogo fechado: " + SchoolCore.open_error)
		return
	SchoolCore.reload_school_state()
	if _pizzeria.use_pizzeria_object(house_object.art_kind) or _workshop.use_workshop_object(house_object.art_kind):
		return
	_open_object = house_object
	_emma.can_walk = false
	GameSound.play_sound({"desk": "book_place", "mailbox": "paper_focus", "shelf": "book_open", "mural": "paper_focus", "mirror": "paper_focus"}.get(house_object.art_kind, ""))
	match house_object.art_kind:
		"desk":
			_report_desk.open_report_desk(SchoolCore.school_state.get("missions", []))
		"mailbox":
			_mailbox.open_mailbox()
		"shelf":
			_library.open_library()
		"mural":
			_mission_board.open_mission_board(SchoolCore.school_state)
		"mirror":
			_look_picker.open_look_picker(_emma.look)


## Abre o painel de um objeto pelo tipo (`mural`, `shelf`, `mailbox`, `desk`, `mirror`); usado pelo teste da casa.
func open_closeup_for_kind(art_kind: String) -> bool:
	for house_object in _house_objects:
		if house_object.art_kind == art_kind:
			open_house_object_closeup(house_object)
			return true
	return false


func list_closeup_labels() -> PackedStringArray:
	return _library.list_visible_labels() if _library.is_library_open else _mission_board.list_visible_labels()


func close_house_closeup() -> void:
	if _mission_board.is_board_open:
		_mission_board.close_mission_board()
	if _report_desk.is_desk_open:
		_report_desk.close_report_desk()
	if _mailbox.is_mailbox_open:
		_mailbox.close_mailbox()
	if _letter_compose.is_compose_open:
		_letter_compose.close_letter_compose()
	if _mission_scene.is_scene_open:
		_mission_scene.close_mission_scene()
	if _library.is_library_open:
		_library.close_library()
	if _look_picker.is_picker_open:
		_look_picker.close_look_picker()


## Do mural para a cena da missão escolhida (o painel do mural fecha; Esc na cena volta a andar).
func open_mission_scene(mission_id: String) -> void:
	for mission in SchoolCore.school_state.get("missions", []):
		if mission.get("id", "") == mission_id:
			_mission_board.close_mission_board()
			_emma.can_walk = false
			_mission_scene.open_mission_scene(mission)
			return


## Fim da cena: a mesa de escrita abre na missão, com a hipótese escolhida na conversa.
func open_desk_after_mission_scene(mission_id: String, hypothesis: String) -> void:
	_mission_scene.close_mission_scene()
	_emma.can_walk = false
	_report_desk.open_report_desk_for_mission(SchoolCore.school_state.get("missions", []), mission_id, hypothesis)


## A cena da missão (para o teste da casa conferir a conversa e as escolhas).
func mission_scene_panel():
	return _mission_scene


## Do correio para a carta já endereçada ao personagem da conversa.
func open_letter_compose_from_mailbox(character_id: String) -> void:
	_compose_from_mailbox = character_id
	_mailbox.close_mailbox()
	_emma.can_walk = false
	_letter_compose.open_letter_compose(character_id)


func _on_letter_compose_closed() -> void:
	if _compose_from_mailbox == "":
		_on_object_closeup_closed()
		return
	var character_id := _compose_from_mailbox
	_compose_from_mailbox = ""
	_emma.can_walk = false
	_mailbox.open_mailbox(character_id)


## Troca o caderno de relatório pela carta, na mesma mesa.
func open_letter_compose() -> void:
	_emma.can_walk = false
	_letter_compose.open_letter_compose()


## A estante (para o teste da casa e as fotos de tela).
func library_panel():
	return _library


## A pizzaria do Diego (para o teste da casa e as fotos de tela).
func pizzeria_visit():
	return _pizzeria


## A oficina de montar (para o teste da casa e as fotos de tela).
func workshop_visit():
	return _workshop


func mailbox_panel():
	return _mailbox


func letter_compose_panel():
	return _letter_compose


## O caderno da mesa (para o teste da casa preencher e entregar um relatório).
func report_desk_panel():
	return _report_desk


## O mural (para o teste da casa pregar uma pergunta e abrir uma cena).
func mission_board_panel():
	return _mission_board


func _on_question_pinned(question_text: String) -> void:
	if not SchoolCore.is_core_open():
		return
	GameSound.play_sound("paper_rub")
	var write_error: String = SchoolCore.core.create_question(question_text)
	if write_error != "":
		push_warning("pergunta não gravada: " + write_error)
	SchoolCore.reload_school_state()


## A bandeirinha do correio e a bolinha do mural: carta não aberta e missão ainda não vista.
func refresh_house_news() -> void:
	var state: Dictionary = SchoolCore.school_state
	for house_object in _house_objects:
		match house_object.art_kind:
			"mailbox":
				house_object.has_news = HouseNews.unread_letter_count(state) > 0
			"mural":
				house_object.has_news = not HouseNews.unseen_mission_ids(MissionBoardPanel.open_missions(state)).is_empty()


func _on_school_state_changed() -> void:
	refresh_house_news()
	if _mission_board.is_board_open:
		_mission_board.refresh_mission_board(SchoolCore.school_state)


func _on_object_closeup_closed() -> void:
	refresh_house_news()
	if _open_object != null and _open_object.art_kind == "shelf":
		GameSound.play_sound("book_close")
	_open_object = null
	_emma.can_walk = true
