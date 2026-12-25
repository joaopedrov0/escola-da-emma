extends RefCounted
## Teste automático da casa (`-- --house-check`), marcos 3 a 7. O autoload `SchoolCore` abre um banco
## novo (só com o seed). O teste confere o mural, a estante e o correio contra o estado do núcleo,
## prega uma pergunta pelo campo do mural, entrega um relatório completo pela mesa (com desenho e
## voz) e vê título, medalhas, estante e mural mudarem, abre os ajustes dos pais e mostra o
## código de pareamento, abre cartas no correio (com a carta da Emma sobre o relatório), escreve e envia
## uma carta pela mesa, assiste a uma cena de missão (escolha, hipótese e mesa já preenchida), confere as
## regras de apresentação com um estado de exemplo, confere as telas para crianças (`screen_check_runner.gd`) e passa pela pizzaria (`pizzeria_check_runner.gd`) e pela oficina (`workshop_check_runner.gd`). Imprime uma linha "HOUSE CHECK" por etapa.

const HouseCloseupEntries = preload("res://scripts/house_closeup_entries.gd")
const ReportMediaCapture = preload("res://scripts/report_media_capture.gd")
const MailConversations = preload("res://scripts/mail_conversations.gd")
const LetterCatalog = preload("res://scripts/letter_catalog.gd")
const LibraryBookView = preload("res://scripts/library_book_view.gd")
const PizzeriaCheckRunner = preload("res://scripts/pizzeria_check_runner.gd")
const ScreenCheckRunner = preload("res://scripts/screen_check_runner.gd")
const WorkshopCheckRunner = preload("res://scripts/workshop_check_runner.gd")
const HOUSE_WAIT_FRAMES := 120
const NEW_QUESTION_TEXT := "Por que a lua muda de forma? (teste da casa)"
const SCENE_MISSION_ID := "misterio-do-tomate"
const SCENE_MAX_STEPS := 40

var _failures := 0


func run_house_check(tree: SceneTree) -> bool:
	_report_step(SchoolCore.is_core_open(), "banco do jogo aberto", SchoolCore.open_error if SchoolCore.open_error != "" else "seed carregado")
	if not SchoolCore.is_core_open():
		return false
	var house := await _wait_for_house(tree)
	_report_step(house != null, "casa carregada", "cena principal com os objetos")
	if house == null:
		return false
	_check_object_shows(house, "mural", _mission_titles(), "missões do banco")
	_check_object_shows(house, "shelf", _report_titles(), "descobertas do banco")
	_check_mailbox_with_received_letter(house)
	_check_new_question_reaches_mural(house)
	_check_report_desk_delivery(house)
	_check_parent_settings(house)
	_check_letter_compose(house)
	_check_mission_scene(house)
	_check_sample_state_entries(house)
	_check_mirror_look(house)
	_check_pause_menu(house)
	_check_game_update_swap(house)
	_check_removed_characters()
	for screen_step in ScreenCheckRunner.new().run_screen_check(house):
		_report_step(screen_step[0], screen_step[1], screen_step[2])
	for pizzeria_step in PizzeriaCheckRunner.new().run_pizzeria_check(house):
		_report_step(pizzeria_step[0], pizzeria_step[1], pizzeria_step[2])
	for workshop_step in WorkshopCheckRunner.new().run_workshop_check(house):
		_report_step(workshop_step[0], workshop_step[1], workshop_step[2])
	return _failures == 0


## Atualização do jogo sem rede: a troca de arquivos (com o .exe virando .old), a volta atrás quando
## um arquivo não pode ser trocado e a recusa de endereços de fora do release.
func _check_game_update_swap(house: Node) -> void:
	var updater = house.game_update()
	var root := ProjectSettings.globalize_path("user://teste-atualizacao")
	_remove_update_test_files(root)
	for folder in ["novo", "jogo"]:
		DirAccess.make_dir_recursive_absolute(root.path_join(folder))
	for pair in [["novo/a.bin", "novo a"], ["novo/b.bin", "novo b"], ["jogo/a.bin", "velho a"], ["jogo/b.bin", "velho b"]]:
		FileAccess.open(root.path_join(pair[0]), FileAccess.WRITE).store_string(pair[1])
	DirAccess.make_dir_recursive_absolute(root.path_join("jogo/b.bin.old/preso"))
	var blocked: bool = updater.replace_install_files(root.path_join("novo"), root.path_join("jogo"))
	var rolled_back := FileAccess.get_file_as_string(root.path_join("jogo/a.bin")) == "velho a"
	DirAccess.remove_absolute(root.path_join("jogo/b.bin.old/preso"))
	DirAccess.remove_absolute(root.path_join("jogo/b.bin.old"))
	var swapped: bool = updater.replace_install_files(root.path_join("novo"), root.path_join("jogo"))
	var new_files := FileAccess.get_file_as_string(root.path_join("jogo/b.bin")) == "novo b" and FileAccess.file_exists(root.path_join("jogo/a.bin.old"))
	_remove_update_test_files(root)
	updater.available = {}
	var outsider: bool = updater.is_valid_update_info({"version": "99.0.0", "url": "https://exemplo.com/jogo.zip", "signature": "x"})
	var older: bool = updater.is_valid_update_info({"version": "0.0.1", "url": updater.DOWNLOAD_PREFIX + "v0.0.1/jogo.zip", "signature": "x"})
	_report_step(not blocked and rolled_back and swapped and new_files and not outsider and not older and not updater.can_self_update(),
		"atualização troca arquivos e volta atrás", "troca, volta atrás, recusa endereço de fora e versão velha, desligada no teste")


## Personagem que saiu da escola: some da lista "Para", a conversa antiga continua para ela reler (sem
## escrever), e a cena de uma missão antiga ainda abre com ele; sem `esquerda`, a cena usa a mentora,
## que é fixa. O Diego, fixo e novo, já aparece para ela escrever. O nome que os pais deram a um
## embutido no app aparece no lugar do dele.
func _check_removed_characters() -> void:
	var LetterCatalog = load("res://scripts/letter_catalog.gd")
	var MailConversations = load("res://scripts/mail_conversations.gd")
	var MissionScene = load("res://scripts/mission_scene_panel.gd")
	var CharacterPortrait = load("res://scripts/character_portrait.gd")
	var state: Dictionary = SchoolCore.school_state.duplicate()
	state["characterProfiles"] = [{"id": "chef_leo", "letter": {}, "identity": {"name": "Chef Leonardo", "role": "Cozinheiro", "color": "#ea580c"}}]
	var renamed: String = CharacterPortrait.describe_character("chef_leo", state)["name"]
	state["removedCharacterIds"] = ["astro_robo"]
	state["letters"] = [{"id": "c1", "toCharacterId": "astro_robo", "bodyText": "oi", "createdAt": "2026-12-20T10:00:00Z"}]
	var recipients: Array = LetterCatalog.list_letter_recipients(state).map(func(item): return item["id"])
	var conversations: Array = MailConversations.build_conversations(state, {})
	var astro: Array = conversations.filter(func(item): return item["id"] == "astro_robo")
	var saved_state: Dictionary = SchoolCore.school_state
	SchoolCore.school_state = state
	var old_left: String = MissionScene.scene_mentor_id({"personagens": {"esquerda": "chef_leo"}})
	var new_left: String = MissionScene.scene_mentor_id({})
	SchoolCore.school_state = saved_state
	var ok: bool = not "astro_robo" in recipients and "diego" in recipients and "professora_emma" in recipients and astro.size() == 1 and astro[0].get("removed", false)
	_report_step(ok and old_left == "chef_leo" and new_left == "professora_emma" and renamed == "Chef Leonardo", "personagens removidos, fixos e renomeados", "Para %s, conversa antiga do Astro guardada, cena nova com %s, Chef Léo virou %s" % [str(recipients), new_left, renamed])


## "Tela cheia" na pausa liga a tela cheia, guarda a escolha e o botão passa a oferecer sair dela.
func _check_fullscreen_choice(pause) -> void:
	var ScreenSettings = load("res://scripts/screen_settings.gd")
	pause.screen_settings_path = SchoolCore.data_dir.path_join("tela.cfg")
	var first_time: bool = ScreenSettings.saved_fullscreen(pause.screen_settings_path)
	pause.toggle_fullscreen()
	var off_text: String = pause._fullscreen_button.text
	var saved_off: bool = not ScreenSettings.saved_fullscreen(pause.screen_settings_path)
	pause.toggle_fullscreen()
	var on_text: String = pause._fullscreen_button.text
	var saved_on: bool = ScreenSettings.saved_fullscreen(pause.screen_settings_path)
	var sound: Array = [GameSound.next_sound_level(pause.screen_settings_path), GameSound.next_sound_level(pause.screen_settings_path), GameSound.next_sound_level(pause.screen_settings_path)]
	_report_step(first_time and saved_on and saved_off and on_text == "Sair da tela cheia" and off_text == "Tela cheia" and sound == ["baixo", "desligado", "alto"],
		"tela cheia na primeira vez e som na pausa", "primeira vez %s; desligada: \"%s\"; ligada: \"%s\"; som %s" % [first_time, off_text, on_text, str(sound)])


## Carta antiga dela e resposta antiga ficam com a saudação e a despedida de antes; resposta com a
## saudação e a despedida que os pais escreveram mostra essas.
func _check_letter_frames(state: Dictionary) -> void:
	var old_letter := {"id": "a", "toCharacterId": "chef_leo", "bodyText": "Oi Chef", "status": "respondida", "replyText": "Oi!"}
	var old_sent: Dictionary = MailConversations.letter_writing({"kind": "sent", "letter": old_letter}, state)
	var old_reply: Dictionary = MailConversations.letter_writing({"kind": "reply", "letter": old_letter, "at": ""}, state)
	var framed := old_letter.merged({"greetingText": "Oi, cientista!", "closingText": "Abraço,\nLéo", "replyText": "Linha 1\n\nLinha 2"}, true)
	var new_reply: Dictionary = MailConversations.letter_writing({"kind": "reply", "letter": framed, "at": ""}, state)
	var ok: bool = old_sent["greeting"] != "" and old_sent["signature"].begins_with("Com carinho") and old_reply["signature"].contains("Chef Léo")
	ok = ok and new_reply["greeting"] == "Oi, cientista!" and new_reply["signature"] == "Abraço,\nLéo" and new_reply["body"] == "Linha 1\n\nLinha 2"
	_report_step(ok, "saudação e despedida das cartas", "antiga: %s / %s / %s; resposta editada: %s / %s / %s" % [old_sent["greeting"], old_sent["signature"], old_reply["signature"].replace("\n", " "), new_reply["greeting"], new_reply["signature"].replace("\n", " "), new_reply["body"].c_escape()])


## Apaga a pasta de teste da atualização, inclusive sobras de uma rodada que parou no meio.
func _remove_update_test_files(root: String) -> void:
	for leftover in ["jogo/b.bin.old/preso", "novo/a.bin", "novo/b.bin", "jogo/a.bin", "jogo/b.bin", "jogo/a.bin.old", "jogo/b.bin.old", "novo", "jogo", ""]:
		DirAccess.remove_absolute(root.path_join(leftover))


## O espelho veste outra aparência: ela fica no perfil (núcleo) e na menina da casa.
func _check_mirror_look(house: Node) -> void:
	house.open_closeup_for_kind("mirror")
	var picker = house.look_picker_panel()
	picker.highlight_look(picker._looks.find("cientista"))
	var save_error: String = picker.wear_highlighted_look()
	house.close_house_closeup()
	var saved_look: String = str(SchoolCore.school_state.get("student", {}).get("playerLook", ""))
	_report_step(save_error == "" and saved_look == "cientista" and house._emma.look == "cientista",
		"espelho troca a aparência", "perfil: %s, casa: %s %s" % [saved_look, house._emma.look, save_error])


func _wait_for_house(tree: SceneTree) -> Node:
	for frame in HOUSE_WAIT_FRAMES:
		var scene := tree.current_scene
		if scene != null and scene.has_method("open_closeup_for_kind") and scene.is_node_ready():
			return scene
		await tree.process_frame
	return null


func _check_object_shows(house: Node, art_kind: String, expected_texts: Array, what: String) -> void:
	house.open_closeup_for_kind(art_kind)
	var labels: PackedStringArray = house.list_closeup_labels()
	house.close_house_closeup()
	var missing := expected_texts.filter(func(text): return not _labels_contain(labels, text))
	var detail := "%d de %d na tela" % [expected_texts.size() - missing.size(), expected_texts.size()]
	_report_step(not expected_texts.is_empty() and missing.is_empty(), "%s mostra %s" % [art_kind, what], detail + (" | faltam: %s" % str(missing) if not missing.is_empty() else ""))


## A missão com relatório sai do mural (o relatório fica na estante, conferido antes).
func _check_mission_left_board(house: Node, mission_title: String) -> void:
	house.open_closeup_for_kind("mural")
	var labels: PackedStringArray = house.list_closeup_labels()
	house.close_house_closeup()
	_report_step(mission_title != "" and not _labels_contain(labels, mission_title), "missão concluída sai do mural", "%d missões ainda no mural" % labels.size())


func _check_new_question_reaches_mural(house: Node) -> void:
	house.open_closeup_for_kind("mural")
	var mural_panel = house.mission_board_panel()
	mural_panel._question_input.text = NEW_QUESTION_TEXT
	mural_panel.pin_question_from_input()
	var labels: PackedStringArray = house.list_closeup_labels()
	house.close_house_closeup()
	_report_step(_labels_contain(labels, NEW_QUESTION_TEXT), "pergunta pregada pelo mural", "gravada no banco e já na lista aberta")


func _check_report_desk_delivery(house: Node) -> void:
	var title_before: String = SchoolCore.school_state.get("student", {}).get("title", "")
	var reports_before: int = SchoolCore.school_state.get("reports", []).size()
	## A terceira missão: a do tomate fica no mural para o teste da cena, e o livro de Céu já tem o relatório de exemplo.
	var mission: Dictionary = SchoolCore.school_state.get("missions", [{}, {}, {}])[2]
	house.open_closeup_for_kind("desk")
	var desk = house.report_desk_panel()
	desk.fill_report_form({"missionIndex": 3, "blocks": [{"type": "heading", "text": "Minha hipótese"}, {"type": "text", "text": ""}]})
	var refused: Dictionary = desk.submit_report_form()
	_report_step(desk.is_desk_open and refused.has("error"), "mesa recusa relatório sem texto", str(refused.get("error", "")))
	desk.fill_report_form(_build_full_report_fields())
	var response: Dictionary = desk.submit_report_form()
	house.close_house_closeup()
	var report: Dictionary = response.get("report", {})
	var block_types: Array = report.get("blocks", []).map(func(block): return block.get("type", ""))
	var method_ok: bool = block_types == ["heading", "text", "heading", "text", "result", "image", "audio", "text"] and report.get("hypothesisResult") == "em_parte"
	var media_ok: bool = str(report.get("imageUrl", "")).begins_with("/uploads/") and str(report.get("audioUrl", "")).ends_with(".wav")
	_report_step(not response.has("error") and method_ok and media_ok and report.get("missionId") == mission.get("id"), "mesa entrega relatório em blocos, sem o título que ficou vazio", str(response.get("error", str(block_types))))
	var badge_ids: Array = response.get("newlyUnlockedBadges", []).map(func(badge): return badge.get("id", ""))
	_report_step("ilustradora_cientifica" in badge_ids and "cientista_voz" in badge_ids, "medalhas novas", str(badge_ids))
	var title_after: String = SchoolCore.school_state.get("student", {}).get("title", "")
	var reports_after: int = SchoolCore.school_state.get("reports", []).size()
	_report_step(reports_after == reports_before + 1 and title_after != title_before, "título da aluna sobe", "%s → %s" % [title_before, title_after])
	_check_object_shows(house, "shelf", [mission.get("titulo", ""), "Medalhas ("], "o relatório novo e as medalhas")
	_check_mission_left_board(house, mission.get("titulo", ""))
	_check_book_opens_report(house, mission.get("titulo", ""))
	var linked_letters: Array = SchoolCore.school_state.get("letters", []).filter(func(letter): return letter.get("reportId", "") == report.get("id", "?"))
	_report_step(linked_letters.is_empty() and str(report.get("emmaFeedback", "")) == "", "entregar não cria carta nem parecer sozinhos", "%d cartas do relatório" % linked_letters.size())


## Na estante, o livro do relatório novo abre com o desenho na página da direita.
func _check_book_opens_report(house: Node, mission_title: String) -> void:
	house.open_closeup_for_kind("shelf")
	var library = house.library_panel()
	var book_index: int = library._books.find_custom(func(book): return book.get("reports", []).any(func(report): return report.get("missionTitle", "") == mission_title))
	library.select_book(book_index)
	library.open_selected_book()
	var texts: PackedStringArray = library._book_view.visible_texts()
	var pictures: Array = library._book_view.find_children("*", "TextureRect", true, false).filter(func(node): return node.texture is ImageTexture)
	house.close_house_closeup()
	_report_step(mission_title in texts and not pictures.is_empty(), "livro aberto com o desenho", "%d desenho(s) na página" % pictures.size())


## Abre o correio, acha a conversa com a carta do assunto e abre a carta nova dela.
## O banco novo não traz carta: uma resposta escrita pelos pais (só na memória do teste) chega fechada
## no correio e abre como qualquer outra.
func _check_mailbox_with_received_letter(house: Node) -> void:
	var seeded_letters: int = SchoolCore.school_state.get("letters", []).size()
	_report_step(seeded_letters == 0, "banco novo sem cartas automáticas", "%d cartas" % seeded_letters)
	var parents_letter := {"id": "carta-teste-pais", "direction": "recebida", "fromCharacterId": "professora_emma",
		"toCharacterId": "professora_emma", "subject": "Uma carta dos pais", "replyText": "Os meteoros brilham com o atrito do ar.",
		"status": "respondida", "createdAt": "2026-12-02T10:00:00Z", "repliedAt": "2026-12-02T10:00:00Z"}
	_check_mailbox_opens_letter(house, "Uma carta dos pais", "meteoros", "carta escrita pelos pais aberta e desdobrada", [parents_letter])
	SchoolCore.reload_school_state()


## `test_letters` entram só na memória, depois que a casa recarregou o estado ao abrir o correio.
func _check_mailbox_opens_letter(house: Node, subject: String, body_part: String, what: String, test_letters: Array) -> void:
	house.open_closeup_for_kind("mailbox")
	var mailbox = house.mailbox_panel()
	SchoolCore.school_state["letters"] = test_letters + SchoolCore.school_state.get("letters", [])
	mailbox.open_mailbox()
	var conversation_index: int = mailbox._conversations.find_custom(func(conversation): return conversation["items"].any(func(item): return item["unread"] and str(item["letter"].get("subject", "")) == subject))
	if conversation_index >= 0:
		mailbox.show_conversation(conversation_index)
	var opened: bool = conversation_index >= 0 and mailbox.open_next_sealed_letter()
	mailbox.finish_envelope_opening()
	var texts := " | ".join(mailbox.conversation_texts())
	var one_selected := _moves_to_one_selected_contact(mailbox)
	house.close_house_closeup()
	var letter_id: String = ""
	for letter in SchoolCore.school_state.get("letters", []):
		if str(letter.get("subject", "")) == subject:
			letter_id = letter.get("id", "")
	var marked: bool = mailbox.load_read_letter_ids().has(letter_id)
	_report_step(opened and texts.contains(body_part) and marked, "correio: %s" % what, "envelope aberto na conversa, texto na carta, marcada como lida")
	_report_step(one_selected, "correio: um personagem marcado por vez", "depois de abrir a carta e trocar de conversa pelas setas, sem texto repetido na lista")


## Troca de conversa duas vezes, como as setas fazem, e conta quantos contatos ficaram marcados.
func _moves_to_one_selected_contact(mailbox) -> bool:
	var ok := true
	for _step in 2:
		mailbox.show_conversation(wrapi(mailbox._selected + 1, 0, mailbox._conversations.size()))
		var pressed: Array = mailbox._contact_list.get_children().filter(func(contact): return contact.button_pressed and not contact.is_queued_for_deletion())
		ok = ok and pressed.size() == 1 and pressed[0].get_index() == mailbox._selected
	## Depois de abrir uma carta, a linha do personagem é refeita: ela não pode ficar com duas linhas de texto.
	return ok and mailbox._contact_list.get_children().all(func(contact): return contact.get_child_count() == 1)


func _check_letter_compose(house: Node) -> void:
	house.open_closeup_for_kind("desk")
	house.report_desk_panel()._on_letter_button_pressed()
	var compose = house.letter_compose_panel()
	var refused: Dictionary = compose.send_composed_letter()
	compose.fill_letter_form({"toCharacterId": "chef_leo", "subject": "Receita de bolo", "bodyText": "Querido Chef,\n\nPor que o bolo cresce no forno?\n\nBeijos,\nEmma", "stickers": ["estrela", "coracao"]})
	var response: Dictionary = compose.send_composed_letter()
	compose.finish_send_animation()
	var sent_ok: bool = compose.is_compose_open and refused.has("error") and response.get("letter", {}).get("toCharacterId") == "chef_leo"
	var sent_stickers: Array = response.get("letter", {}).get("stickers", []).map(func(sticker): return sticker.get("id", ""))
	house.close_house_closeup()
	house.open_closeup_for_kind("mailbox")
	var mailbox = house.mailbox_panel()
	mailbox.show_conversation(mailbox._conversations.find_custom(func(conversation): return conversation["id"] == "chef_leo"))
	var texts := " | ".join(mailbox.conversation_texts())
	var shown_stickers: int = mailbox.last_letter_sticker_count()
	house.close_house_closeup()
	var whole_letter: bool = texts.contains("Querido Chef,\n\nPor que o bolo cresce no forno?\n\nBeijos,\nEmma") and not texts.contains("Com carinho")
	_report_step(sent_ok and texts.contains("Receita de bolo") and whole_letter and texts.contains("esperando resposta"), "carta escrita na mesa",
		"vazia recusada, enviada ao Chef Léo como ela escreveu (saudação, linhas em branco e despedida dela) e esperando na conversa")
	_report_step(sent_stickers == ["estrela", "coracao"] and shown_stickers == 2, "adesivos na carta", "guardados %s, na conversa %d" % [sent_stickers, shown_stickers])


## Esc na casa abre a pausa com o nome, o título e a roupa; dela se chega aos ajustes dos pais.
func _check_pause_menu(house: Node) -> void:
	house.open_pause_menu()
	var pause = house.pause_panel()
	var texts := " | ".join(pause.pause_texts())
	_check_fullscreen_choice(pause)
	var student: Dictionary = SchoolCore.school_state.get("student", {})
	pause.open_parent_settings()
	var settings_open: bool = house.parent_settings_panel().is_settings_open and not pause.is_pause_open
	house.parent_settings_panel().close_parent_settings()
	var guide: String = house.controls_guide().guide_text()
	_report_step(texts.contains(student.get("name", "?")) and texts.contains(student.get("title", "?")) and texts.contains("Cientista") and texts.contains("Sair do jogo") and settings_open,
		"pausa com nome, ajustes e sair do jogo", texts)
	house.open_closeup_for_kind("shelf")
	house._process(0.0)
	var hidden_in_panel: bool = not house.controls_guide().visible
	house.close_house_closeup()
	house._process(0.0)
	var back_after: bool = house.controls_guide().visible
	_report_step(guide.contains("Esc") and not guide.contains("E para usar") and house._emma.can_walk and hidden_in_panel and back_after,
		"guia de teclas no canto", "%s · some com a estante aberta %s, volta depois %s" % [guide, hidden_in_panel, back_after])


## Mural → cena da missão do seed com escolhas → escolhe a primeira → fim → mesa com a hipótese escolhida.
func _check_mission_scene(house: Node) -> void:
	house.open_closeup_for_kind("mural")
	var mural_panel = house.mission_board_panel()
	mural_panel.select_mission(mural_panel._missions.map(func(mission): return mission.get("id", "")).find(SCENE_MISSION_ID))
	mural_panel.request_selected_mission_scene()
	var scene = house.mission_scene_panel()
	var first: Dictionary = scene.describe_scene_moment()
	_report_step(scene.is_scene_open and not mural_panel.is_board_open and first["speaker"] == "Chef Léo", "mural abre a cena da missão", "%s: %s" % [first["speaker"], first["text"].left(40)])
	var moment := _advance_scene_until(scene, func(now): return not now["choices"].is_empty())
	var choice_count: int = moment["choices"].size()
	scene._choices_box.get_child(0).pressed.emit()
	moment = _advance_scene_until(scene, func(now): return now["ended"])
	var hypothesis: String = moment["hypothesis"]
	_report_step(choice_count == 3 and moment["ended"] and hypothesis.begins_with("Eu acho que o tomate é uma fruta"), "cena tem escolhas e chega ao fim", "%d escolhas | hipótese: %s" % [choice_count, hypothesis.left(40)])
	scene._end_row.get_child(1).pressed.emit()
	var desk = house.report_desk_panel()
	var picked: String = desk._mission_picker.get_item_text(desk._mission_picker.selected)
	_report_step(desk.is_desk_open and not scene.is_scene_open and desk.first_paragraph_text() == hypothesis and picked.begins_with("Tomate"), "fim da cena abre a mesa preenchida", picked)
	house.close_house_closeup()


func _advance_scene_until(scene, is_done: Callable) -> Dictionary:
	var moment: Dictionary = scene.describe_scene_moment()
	for _step in SCENE_MAX_STEPS:
		if is_done.call(moment):
			break
		scene.advance_mission_scene()
		moment = scene.describe_scene_moment()
	return moment


func _check_parent_settings(house: Node) -> void:
	house.open_parent_settings()
	var settings = house.parent_settings_panel()
	_report_step(settings._settings_box.visible and not settings._open_message.visible, "ajustes dos pais abrem sem PIN", "pareamento e sincronização à vista")
	settings._on_pairing_button_pressed()
	var code := str(settings.read_sync_overview().get("pairing", {}).get("code", ""))
	var shown: bool = settings._pairing_label.text.contains(code)
	settings._device_name_input.text = "Computador da Emma"
	settings.rename_this_device()
	var renamed: bool = settings.read_sync_overview().get("deviceName", "") == "Computador da Emma"
	settings._confirming_peer_id = "pc-teste"
	var question_row = settings.build_peer_row({"deviceId": "pc-teste", "deviceName": "Notebook"})
	var plain_row = settings.build_peer_row({"deviceId": "outro", "deviceName": "Outro"})
	var asks: bool = question_row.get_child(0).text.begins_with("Esquecer Notebook?") and question_row.get_child_count() == 3 and plain_row.get_child_count() == 2
	settings.cancel_forget_peer()
	question_row.free()
	plain_row.free()
	_report_step(asks and settings._confirming_peer_id == "", "esquecer pede confirmação", "pergunta com Sim e Cancelar, só na linha escolhida")
	settings.close_parent_settings()
	var closed: bool = not (settings.read_sync_overview().get("pairing") is Dictionary)
	_report_step(code.length() == 6 and shown and renamed and closed, "código de pareamento e nome", "código %s na tela, fechado ao sair, nome trocado" % code)


func _build_full_report_fields() -> Dictionary:
	var drawing := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	drawing.fill(Color.ORANGE)
	var voice := AudioStreamWAV.new()
	voice.format = AudioStreamWAV.FORMAT_16_BITS
	voice.mix_rate = 8000
	var samples := PackedByteArray()
	samples.resize(8000)
	voice.data = samples
	return {"missionIndex": 3, "blocks": [
		{"type": "heading", "text": "Minha hipótese"}, {"type": "text", "text": "É legume."},
		{"type": "heading", "text": "Como eu testei"}, {"type": "text", "text": "Cortei ao meio."},
		{"type": "result", "value": "em_parte"},
		{"type": "image", "dataUrl": ReportMediaCapture.build_media_data_url("image/png", drawing.save_png_to_buffer())["data_url"]},
		{"type": "audio", "dataUrl": ReportMediaCapture.voice_recording_as_data_url(voice).get("data_url", "")},
		{"type": "text", "text": "Tem sementes, então é fruto!"},
		## Título sugerido que ela não usou: não pode ir para o relatório.
		{"type": "heading", "text": "O que eu descobri"}, {"type": "text", "text": ""},
	]}


func _check_sample_state_entries(house: Node) -> void:
	var sample := _build_sample_state()
	var books := HouseCloseupEntries.group_reports_into_books(sample["reports"], sample["categories"])
	var book_names := books.map(func(book): return book["name"])
	_report_step(book_names == ["Cozinha Científica", "Robôs da Exploradora"], "livros por categoria", str(book_names))
	sample["lettersCatalog"] = SchoolCore.school_state.get("lettersCatalog", {})
	var conversations := MailConversations.build_conversations(sample, {})
	var summary: Array = conversations.slice(0, 2).map(func(conversation): return "%s:%s" % [conversation["id"], ",".join(PackedStringArray(conversation["items"].map(func(item): return item["kind"])))])
	_report_step(summary == ["chef_leo:received", "professora_emma:sent,reply"], "conversas do correio", str(summary))
	var cleaned := LetterCatalog.clean_letter_text("Querida Professora Emma,\nAs estrelas caem?\nCom carinho e curiosidade,\nExploradora")
	_report_step(cleaned == "As estrelas caem?", "saudação e assinatura antigas saem do texto", cleaned)
	_check_letter_frames(sample)
	var book_view = LibraryBookView.new()
	house.add_child(book_view)
	book_view.show_report_spread(sample["reports"][0], 0, Color.BLACK)
	var page := " | ".join(book_view.visible_texts())
	_report_step(page.contains("Incrível (Mamãe)") and page.contains("Entregue em 05/12/2026"), "página do livro", page)
	book_view.show_medal_spread([{"title": "Primeira", "description": "A primeira descoberta", "unlocked": true}, {"title": "Outra", "description": "segredo", "unlocked": false}], Color.BLACK)
	var medals := book_view.visible_texts()
	_report_step("Medalhas (1 de 2)" in medals and "A primeira descoberta" in medals and not "segredo" in medals, "livro de medalhas", "só as conquistadas com a descrição")
	book_view.queue_free()


func _build_sample_state() -> Dictionary:
	return {
		"categories": [{"id": "robos", "name": "Robôs da Exploradora"}],
		"reports": [
			{"missionTitle": "Robô que anda", "category": "robos", "hypothesis": "h", "discoveryText": "d", "createdAt": "2026-12-05T10:00:00Z",
				"stamps": [{"author": "Mamãe", "stampLabel": "Incrível", "comment": ""}]},
			{"missionTitle": "Bolo que cresce", "category": "cozinha", "categoryNome": "Cozinha Científica", "hypothesis": "h", "discoveryText": "d", "createdAt": "2026-12-01T10:00:00Z", "stamps": []},
		],
		"letters": [
			{"subject": "Uma receita para você", "direction": "recebida", "fromCharacterId": "chef_leo", "replyText": "Oi!", "repliedAt": "2026-12-03T10:00:00Z"},
			{"subject": "Estrelas cadentes", "toCharacterId": "professora_emma", "bodyText": "São pedras?", "status": "respondida", "replyText": "Sim!", "createdAt": "2026-12-02T10:00:00Z"},
		],
		"characterProfiles": [{"id": "professora_emma", "letter": {"addressName": "Profª Emma"}}],
	}


func _mission_titles() -> Array:
	return preload("res://scripts/mission_board_panel.gd").open_missions(SchoolCore.school_state).map(func(mission): return mission.get("titulo", ""))


func _report_titles() -> Array:
	return SchoolCore.school_state.get("reports", []).map(func(report): return report.get("missionTitle", ""))


func _labels_contain(labels: PackedStringArray, text: String) -> bool:
	for label in labels:
		if label.contains(text):
			return true
	return false


func _report_step(passed: bool, step: String, detail: String) -> void:
	if not passed:
		_failures += 1
	print("HOUSE CHECK %s | %s | %s" % ["ok  " if passed else "FALHOU", step, detail])
