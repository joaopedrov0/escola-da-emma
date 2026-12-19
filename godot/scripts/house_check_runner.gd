extends RefCounted
## Teste automático do marco 3 (`-- --house-check`): a casa mostra os dados reais do banco do jogo.
## O autoload `SchoolCore` abre um banco novo (só com o seed). O teste confere o mural, a estante e o
## correio contra o estado do núcleo, grava uma pergunta e vê o mural mudar, e confere as regras de
## apresentação com um estado de exemplo. Imprime uma linha "HOUSE CHECK" por etapa.

const HouseCloseupEntries = preload("res://scripts/house_closeup_entries.gd")
const HOUSE_WAIT_FRAMES := 120
const NEW_QUESTION_TEXT := "Por que a lua muda de forma? (teste da casa)"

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
	var write_error: String = SchoolCore.core.create_question(NEW_QUESTION_TEXT)
	house.open_closeup_for_kind("mural")
	var labels: PackedStringArray = house.list_closeup_labels()
	house.close_house_closeup()
	_report_step(write_error == "" and _labels_contain(labels, NEW_QUESTION_TEXT), "pergunta nova aparece no mural", write_error if write_error != "" else "lida de novo do banco ao abrir")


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
