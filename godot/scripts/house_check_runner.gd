extends RefCounted
## Teste automático da casa (`-- --house-check`), marcos 3 a 5. O autoload `SchoolCore` abre um banco
## novo (só com o seed). O teste confere o mural, a estante e o correio contra o estado do núcleo,
## prega uma pergunta pelo campo do mural, entrega um relatório completo pela mesa (com desenho e
## voz) e vê título, medalhas, estante e mural mudarem, abre os ajustes dos pais com o PIN e mostra o
## código de pareamento, e confere as regras de apresentação com um estado de exemplo. Imprime uma linha "HOUSE CHECK" por etapa.

const HouseCloseupEntries = preload("res://scripts/house_closeup_entries.gd")
const ReportMediaCapture = preload("res://scripts/report_media_capture.gd")
const HOUSE_WAIT_FRAMES := 120
const NEW_QUESTION_TEXT := "Por que a lua muda de forma? (teste da casa)"
const SEED_PARENT_PIN := "1234"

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
	_check_object_shows(house, "mailbox", _letter_subjects(), "cartas do banco")
	_check_new_question_reaches_mural(house)
	_check_report_desk_delivery(house)
	_check_parent_settings(house)
	_check_sample_state_entries()
	return _failures == 0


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


func _check_new_question_reaches_mural(house: Node) -> void:
	house.open_closeup_for_kind("mural")
	var mural_panel = house.object_closeup_panel()
	mural_panel._question_input.text = NEW_QUESTION_TEXT
	mural_panel.pin_question_from_input()
	var labels: PackedStringArray = house.list_closeup_labels()
	house.close_house_closeup()
	_report_step(_labels_contain(labels, NEW_QUESTION_TEXT), "pergunta pregada pelo mural", "gravada no banco e já na lista aberta")


func _check_report_desk_delivery(house: Node) -> void:
	var title_before: String = SchoolCore.school_state.get("student", {}).get("title", "")
	var reports_before: int = SchoolCore.school_state.get("reports", []).size()
	var mission: Dictionary = SchoolCore.school_state.get("missions", [{}])[0]
	house.open_closeup_for_kind("desk")
	var desk = house.report_desk_panel()
	desk.fill_report_form({"missionIndex": 1, "hypothesis": "É legume."})
	var refused: Dictionary = desk.submit_report_form()
	_report_step(desk.is_desk_open and refused.has("error"), "mesa recusa relatório sem descoberta", str(refused.get("error", "")))
	desk.fill_report_form(_build_full_report_fields())
	var response: Dictionary = desk.submit_report_form()
	house.close_house_closeup()
	var report: Dictionary = response.get("report", {})
	var method_ok: bool = report.get("howTested", "") == "Cortei ao meio." and report.get("hypothesisResult") == "em_parte"
	var media_ok: bool = str(report.get("imageUrl", "")).begins_with("/uploads/") and str(report.get("audioUrl", "")).ends_with(".wav")
	_report_step(not response.has("error") and method_ok and media_ok and report.get("missionId") == mission.get("id"), "mesa entrega relatório completo", str(response.get("error", "com desenho, voz, como testei e resultado")))
	var badge_ids: Array = response.get("newlyUnlockedBadges", []).map(func(badge): return badge.get("id", ""))
	_report_step("ilustradora_cientifica" in badge_ids and "cientista_voz" in badge_ids, "medalhas novas", str(badge_ids))
	var title_after: String = SchoolCore.school_state.get("student", {}).get("title", "")
	var reports_after: int = SchoolCore.school_state.get("reports", []).size()
	_report_step(reports_after == reports_before + 1 and title_after != title_before, "título da aluna sobe", "%s → %s" % [title_before, title_after])
	_check_object_shows(house, "shelf", [mission.get("titulo", ""), "Medalhas ("], "o relatório novo e as medalhas")
	_check_object_shows(house, "mural", ["%s  (concluída)" % mission.get("titulo", "")], "a missão concluída")


func _check_parent_settings(house: Node) -> void:
	house.open_parent_settings()
	var settings = house.parent_settings_panel()
	var refused: bool = not settings.submit_parent_pin("0000") and settings._pin_box.visible
	var accepted: bool = settings.submit_parent_pin(SEED_PARENT_PIN) and settings._settings_box.visible
	_report_step(refused and accepted, "ajustes dos pais pedem o PIN", "PIN errado recusado, PIN da conta dos pais aceito")
	settings._on_pairing_button_pressed()
	var code := str(settings.read_sync_overview().get("pairing", {}).get("code", ""))
	var shown: bool = settings._pairing_label.text.contains(code)
	settings._device_name_input.text = "Computador da Emma"
	settings.rename_this_device()
	var renamed: bool = settings.read_sync_overview().get("deviceName", "") == "Computador da Emma"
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
	return {
		"missionIndex": 1, "hypothesis": "É legume.", "howTested": "Cortei ao meio.", "hypothesisResult": "em_parte",
		"discoveryText": "Tem sementes, então é fruto!",
		"imageDataUrl": ReportMediaCapture.build_media_data_url("image/png", drawing.save_png_to_buffer())["data_url"],
		"audioDataUrl": ReportMediaCapture.voice_recording_as_data_url(voice).get("data_url", ""),
	}


func _check_sample_state_entries() -> void:
	var sample := _build_sample_state()
	var books := HouseCloseupEntries.group_reports_into_books(sample["reports"], sample["categories"])
	var book_names := books.map(func(book): return book["name"])
	_report_step(book_names == ["Cozinha Científica", "Robôs da Exploradora"], "livros por categoria", str(book_names))
	var mailbox_labels := HouseCloseupEntries.build_mailbox_entries(sample).map(func(entry): return entry["label"])
	var expected_mailbox := ["Cartas (2)", "De Chef Leo: Uma receita para você", "Estrelas cadentes (respondida)"]
	_report_step(mailbox_labels == expected_mailbox, "cartas recebidas e respondidas", str(mailbox_labels))
	var page := HouseCloseupEntries.build_report_page_text(sample["reports"][0])
	_report_step(page.contains("Carimbo de Mamãe: Incrível") and page.contains("Entregue em 05/12/2026."), "página do livro", "carimbo e data")
	var empty_mural := HouseCloseupEntries.build_mural_entries({}).map(func(entry): return entry["label"])
	_report_step(empty_mural.size() == 4, "mural vazio", str(empty_mural))
	var medals := HouseCloseupEntries.build_medal_entries([{"title": "Primeira", "unlocked": true, "unlockedAt": "2026-12-05T10:00:00Z"}, {"title": "Outra", "unlocked": false}])
	_report_step(medals.map(func(entry): return entry["label"]) == ["Medalhas (1 de 2)", "Primeira"], "estojo de medalhas", "só as conquistadas na lista")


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
	return SchoolCore.school_state.get("missions", []).map(func(mission): return mission.get("titulo", ""))


func _report_titles() -> Array:
	return SchoolCore.school_state.get("reports", []).map(func(report): return report.get("missionTitle", ""))


func _letter_subjects() -> Array:
	return SchoolCore.school_state.get("letters", []).map(func(letter): return letter.get("subject", ""))


func _labels_contain(labels: PackedStringArray, text: String) -> bool:
	for label in labels:
		if label.contains(text):
			return true
	return false


func _report_step(passed: bool, step: String, detail: String) -> void:
	if not passed:
		_failures += 1
	print("HOUSE CHECK %s | %s | %s" % ["ok  " if passed else "FALHOU", step, detail])
