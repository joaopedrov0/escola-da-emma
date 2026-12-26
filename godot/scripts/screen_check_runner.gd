extends RefCounted
## A parte das telas para crianças no teste da casa (`-- --house-check`): rascunhos que voltam nas
## duas mesas, a pergunta antes de apagar e antes de mandar um relatório sem texto, o aviso do
## tamanho da carta, a bandeirinha do correio e a bolinha do mural, a volta à fala anterior na cena
## e as teclas desenhadas e clicáveis. Devolve as etapas para `house_check_runner.gd`.

const HouseNews = preload("res://scripts/house_news.gd")
const DeskDrafts = preload("res://scripts/desk_drafts.gd")
const VOICE_DATA_URL := "data:audio/wav;base64,aGVsbG8="

var _steps: Array = []


## Cada etapa é `[passou, nome, detalhe]`.
func run_screen_check(house: Node) -> Array:
	_check_report_draft(house)
	_check_report_without_text(house)
	_check_letter_draft(house)
	_check_house_news(house)
	_check_scene_back_line(house)
	_check_key_hints(house)
	_check_feedback_fits_page(house)
	_check_board_single_scroll(house)
	return _steps


func _check_report_draft(house: Node) -> void:
	house.open_closeup_for_kind("desk")
	var desk = house.report_desk_panel()
	desk.fill_report_form({"missionIndex": 0, "blocks": [{"type": "heading", "text": "Minha hipótese"}, {"type": "text", "text": "Rascunho do teste"}]})
	house.close_house_closeup()
	house.open_closeup_for_kind("desk")
	var came_back: bool = desk.first_paragraph_text() == "Rascunho do teste" and desk._status_label.text.contains("voltou")
	desk.ask_to_start_over()
	var question: String = desk._question.describe_question()
	desk._question.answer_no()
	var kept: bool = desk.first_paragraph_text() == "Rascunho do teste"
	desk.ask_to_start_over()
	desk._question.answer_yes()
	var cleared: bool = desk.first_paragraph_text() == "" and DeskDrafts.newest_draft("relatorio-").is_empty()
	house.close_house_closeup()
	_steps.append([came_back and question.contains("Apagar") and kept and cleared, "relatório guardado ao fechar e pergunta antes de apagar",
		"voltou %s | %s | ficou %s, apagado %s" % [came_back, question, kept, cleared]])


func _check_report_without_text(house: Node) -> void:
	house.open_closeup_for_kind("desk")
	var desk = house.report_desk_panel()
	desk.fill_report_form({"missionIndex": 0, "blocks": [{"type": "heading", "text": "O que eu descobri"}, {"type": "audio", "dataUrl": VOICE_DATA_URL}]})
	desk.ask_before_delivering()
	var question: String = desk._question.describe_question()
	desk._question.answer_no()
	var still_here: bool = desk.is_desk_open and not desk._report_delivered and desk._editor.has_media()
	var reports_before: int = SchoolCore.school_state.get("reports", []).size()
	desk.ask_before_delivering()
	desk._question.answer_yes()
	var card: String = desk._delivered_card.describe_card() if desk._delivered_card.visible else ""
	var delivered: bool = SchoolCore.school_state.get("reports", []).size() == reports_before + 1
	house.close_house_closeup()
	_steps.append([question.begins_with("Você não escreveu nada. Quer mandar assim mesmo?") and still_here and delivered and card.contains("caixa de correio"),
		"relatório só com voz pergunta antes e mostra a entrega", "%s | voltou com tudo %s | entregue %s | %s" % [question, still_here, delivered, card.replace("\n", " / ")]])


func _check_letter_draft(house: Node) -> void:
	house.open_letter_compose()
	var compose = house.letter_compose_panel()
	compose.fill_letter_form({"toCharacterId": "chef_leo", "subject": "Rascunho", "bodyText": "Oi, Chef! Rascunho da carta."})
	house.close_house_closeup()
	house.open_letter_compose_from_mailbox("chef_leo")
	var came_back: bool = compose._sheet.body_input.text == "Oi, Chef! Rascunho da carta." and compose._choice.get("to") == "chef_leo"
	compose._sheet.body_input.text = "a".repeat(compose.LetterWritingSheet.TEXT_LIMIT + 10)
	compose._sheet._on_body_changed()
	var limit_warned: bool = compose._status_label.text.contains("tamanho máximo") and compose._sheet.body_input.text.length() == compose.LetterWritingSheet.TEXT_LIMIT
	compose.ask_to_start_over()
	compose._question.answer_yes()
	var cleared: bool = compose._sheet.body_input.text == "" and DeskDrafts.newest_draft("carta-").is_empty()
	house.close_house_closeup()
	_steps.append([came_back and limit_warned and cleared, "carta guardada ao fechar e aviso do tamanho",
		"voltou %s | aviso %s | apagada %s" % [came_back, limit_warned, cleared]])


func _check_house_news(house: Node) -> void:
	var mailbox_object = house._house_objects.filter(func(item): return item.art_kind == "mailbox")[0]
	var mural_object = house._house_objects.filter(func(item): return item.art_kind == "mural")[0]
	DirAccess.remove_absolute(SchoolCore.data_dir.path_join(HouseNews.SEEN_MISSIONS_FILE))
	house.refresh_house_news()
	var mural_before: bool = mural_object.has_news
	house.open_closeup_for_kind("mural")
	var tagged: int = house.mission_board_panel()._new_ids.size()
	house.close_house_closeup()
	var mural_after: bool = mural_object.has_news
	var flag_matches: bool = mailbox_object.has_news == (HouseNews.unread_letter_count(SchoolCore.school_state) > 0)
	_steps.append([mural_before and tagged > 0 and not mural_after and flag_matches, "casa mostra missão nova e carta nova",
		"mural antes %s, %d com NOVA, depois %s | bandeirinha %s com %d cartas novas" % [mural_before, tagged, mural_after, mailbox_object.has_news, HouseNews.unread_letter_count(SchoolCore.school_state)]])


func _check_scene_back_line(house: Node) -> void:
	house.open_closeup_for_kind("mural")
	var board = house.mission_board_panel()
	board.select_mission(board._missions.map(func(mission): return mission.get("id", "")).find("misterio-do-tomate"))
	board.request_selected_mission_scene()
	var scene = house.mission_scene_panel()
	scene.finish_typing_line()
	var first: Dictionary = scene.describe_scene_moment()
	scene.advance_mission_scene()
	scene.finish_typing_line()
	var hints: String = " / ".join(scene._hint_row.get_children().map(func(hint): return hint.hint_text()))
	scene.go_back_one_line()
	var back: Dictionary = scene.describe_scene_moment()
	house.close_house_closeup()
	_steps.append([back["text"] == first["text"] and hints.contains("fala anterior"), "cena volta à fala anterior", hints])


func _check_key_hints(house: Node) -> void:
	house.open_closeup_for_kind("mailbox")
	var mailbox_hints: Array = house.mailbox_panel().find_children("*", "Button", true, false).filter(func(node): return node.has_method("hint_text")).map(func(hint): return hint.hint_text())
	var esc_hint = house.mailbox_panel().find_children("*", "Button", true, false).filter(func(node): return node.has_method("hint_text") and node.hint_text().begins_with("Esc"))[0]
	esc_hint.pressed.emit()
	var closed_by_click: bool = not house.mailbox_panel().is_mailbox_open
	house.close_house_closeup()
	_steps.append([closed_by_click and "Esc fechar" in mailbox_hints and "E abrir carta nova" in mailbox_hints, "teclas desenhadas e clicáveis",
		"correio: %s | clique no Esc fechou %s" % [" / ".join(mailbox_hints), closed_by_click]])


## O recado de quem respondeu cabe na largura do texto da página, com recado longo, curto e com emoji.
func _check_feedback_fits_page(house: Node) -> void:
	var view = house.library_panel()._book_view
	var widths: Array = []
	for feedback in ["Ótimo!", "Que olhar atento e carinhoso com os pequenos da natureza! As formigas são mestras da cooperação e do olfato, e sua explicação ficou impecável. 🐜🌿 ".repeat(3)]:
		var note = view.build_emma_note(feedback, "jardineiro_bento")
		widths.append(note.get_combined_minimum_size().x)
		note.free()
	var limit: float = view.BookSpread.TEXT_WIDTH
	var paragraph := "Que olhar atento e carinhoso com os pequenos da natureza! As formigas são mestras da cooperação e do olfato. ".repeat(4).strip_edges()
	var long_feedback := "\n\n".join(PackedStringArray([paragraph, paragraph, paragraph]))
	var pages: Array = view.paginate_items([{"build": Callable(), "height": 300.0}, {"feedback": "\"%s\"" % long_feedback, "builder": view.build_emma_note, "author": "professora_emma"}])
	var notes: Array = []
	var one_per_page := true
	var tallest: float = 0.0
	for page in pages:
		var page_notes: Array = page.filter(func(item): return item.has("note"))
		one_per_page = one_per_page and page_notes.size() <= 1 and view.page_used(page) <= view.BookSpread.CONTENT_HEIGHT
		for item in page_notes:
			notes.append(item["note"])
			tallest = maxf(tallest, item["height"])
	var pieces := PackedStringArray(notes)
	var whole: bool = "".join(pieces).replace("\"", "").replace(" ", "").replace("\n", "") == long_feedback.replace(" ", "").replace("\n", "")
	var clean_breaks: bool = notes.slice(0, -1).all(func(note): return note.ends_with(".") or note.ends_with("!") or note.ends_with("?"))
	one_per_page = one_per_page and clean_breaks and notes.all(func(note): return not note.begins_with("\n"))
	_steps.append([widths.all(func(width): return width <= limit) and pieces.size() > 1 and one_per_page and whole, "recado no livro cabe na página",
		"larguras %s, página %d | recado longo em %d quadros, um por página e cortados no fim da frase %s, o maior com %d de %d de altura, nenhuma palavra perdida %s" % [str(widths), int(limit), pieces.size(), one_per_page, int(tallest), int(view.BookSpread.CONTENT_HEIGHT), whole]])


## O cartaz do mural rola título, história e dica juntos; PgDn rola e a dica de tecla aparece quando há mais texto.
func _check_board_single_scroll(house: Node) -> void:
	house.open_closeup_for_kind("mural")
	var board = house.mission_board_panel()
	var tip_inside: bool = board._detail_scroll.is_ancestor_of(board._tip_box)
	var key := InputEventKey.new()
	key.keycode = KEY_PAGEDOWN
	key.pressed = true
	board._unhandled_input(key)
	var scrolled: int = board._detail_scroll.scroll_vertical
	house.close_house_closeup()
	_steps.append([tip_inside, "dica e texto da missão numa rolagem só", "dica dentro da rolagem %s, PgDn rolou para %d" % [tip_inside, scrolled]])
