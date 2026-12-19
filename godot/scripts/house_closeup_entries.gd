extends RefCounted
## Transforma o estado da escola (JSON do núcleo, igual ao do app dos pais) no que cada objeto da
## casa mostra de perto. Só lê: nada aqui grava. Cada entrada é um Dictionary:
## `{"heading": true, "label": ...}` (título de seção) ou `{"label": ..., "text": ...}` (item).

const CONVERTED_QUESTION_STATUS := "transformada_em_missao"
const REPLIED_LETTER_STATUS := "respondida"
const RECEIVED_LETTER_DIRECTION := "recebida"
const MENTOR_CHARACTER_ID := "professora_emma"
const HYPOTHESIS_RESULT_LABELS := {"sim": "Sim, acertei!", "em_parte": "Em parte", "nao": "Não, descobri outra coisa"}


static func build_mural_entries(state: Dictionary) -> Array:
	var entries: Array = []
	var missions: Array = state.get("missions", [])
	entries.append(_heading("Missões (%d)" % missions.size()))
	for mission in missions:
		entries.append(_build_mission_entry(mission, state.get("reports", [])))
	if missions.is_empty():
		entries.append(_item("Nenhuma missão ainda", "Os pais criam missões no app deles. Elas aparecem aqui depois da sincronização."))
	var pinned: Array = state.get("questions", []).filter(func(question): return question.get("status", "") != CONVERTED_QUESTION_STATUS)
	entries.append(_heading("Perguntas no quadro (%d)" % pinned.size()))
	for question in pinned:
		var question_text: String = question.get("questionText", "")
		entries.append(_item(_shorten(question_text), "%s\n\nPregada em %s." % [question_text, format_day(question.get("createdAt", ""))]))
	if pinned.is_empty():
		entries.append(_item("Nenhuma pergunta pendente", "Toda pergunta pregada no quadro aparece aqui até virar missão."))
	return entries


static func _build_mission_entry(mission: Dictionary, reports: Array) -> Dictionary:
	var mission_id: String = mission.get("id", "")
	var report_count := reports.filter(func(report): return report.get("missionId", "") == mission_id).size()
	var status_line := "Concluída: %d relatório(s) entregue(s)." % report_count if report_count > 0 else "Nova: ainda sem relatório."
	var mission_text := "%s\n\n%s\n\nDica de investigação: %s\n\n%s" % [
		mission.get("categoriaNome", ""), mission.get("resumo", ""), mission.get("dicaInvestigacao", ""), status_line,
	]
	var mission_label: String = mission.get("titulo", "Missão sem título")
	return _item(mission_label + ("  (concluída)" if report_count > 0 else ""), mission_text)


static func build_library_entries(state: Dictionary) -> Array:
	var books := group_reports_into_books(state.get("reports", []), state.get("categories", []))
	var entries: Array = []
	for book in books:
		entries.append(_heading("%s (%d)" % [book["name"], book["reports"].size()]))
		for report in book["reports"]:
			entries.append(_item(report.get("missionTitle", "Descoberta"), build_report_page_text(report)))
	if books.is_empty():
		entries.append(_item("A estante ainda está vazia", "Cada mini-relatório entregue vira uma página no livro do assunto dele."))
	entries.append_array(build_medal_entries(state.get("badges", [])))
	return entries


## Estojo de medalhas: as conquistadas com a descrição; as outras só contam no título da seção.
static func build_medal_entries(badges: Array) -> Array:
	var unlocked: Array = badges.filter(func(badge): return badge.get("unlocked", false) == true)
	var entries: Array = [_heading("Medalhas (%d de %d)" % [unlocked.size(), badges.size()])]
	for badge in unlocked:
		entries.append(_item(badge.get("title", "Medalha"), "%s

Conquistada em %s." % [badge.get("description", ""), format_day(badge.get("unlockedAt", ""))]))
	if unlocked.is_empty():
		entries.append(_item("Nenhuma medalha ainda", "Entregue um relatório na mesa de escrita para ganhar a primeira."))
	return entries


## Um livro por categoria que já tem descobertas, na ordem em que o primeiro relatório chegou.
static func group_reports_into_books(reports: Array, created_categories: Array) -> Array:
	var books: Array = []
	var book_by_category := {}
	for index in range(reports.size() - 1, -1, -1):
		var report: Dictionary = reports[index]
		var category_id: String = report.get("category", "natureza")
		if not book_by_category.has(category_id):
			book_by_category[category_id] = {"name": _category_name(category_id, report, created_categories), "reports": []}
			books.append(book_by_category[category_id])
		book_by_category[category_id]["reports"].append(report)
	return books


static func _category_name(category_id: String, report: Dictionary, created_categories: Array) -> String:
	for category in created_categories:
		if category.get("id", "") == category_id:
			return category.get("name", category_id)
	var report_category_name: String = report.get("categoryNome", "")
	return report_category_name if report_category_name != "" else category_id


static func build_report_page_text(report: Dictionary) -> String:
	var parts := PackedStringArray()
	parts.append("Hipótese: %s" % report.get("hypothesis", ""))
	if str(report.get("howTested", "")) != "":
		parts.append("Como testei: %s" % report.get("howTested", ""))
	if HYPOTHESIS_RESULT_LABELS.has(report.get("hypothesisResult")):
		parts.append("Minha hipótese estava certa? %s" % HYPOTHESIS_RESULT_LABELS[report.get("hypothesisResult")])
	parts.append("Descoberta: %s" % report.get("discoveryText", ""))
	if report.get("imageUrl") != null:
		parts.append("(Tem um desenho: ele aparece aqui num próximo passo.)")
	if report.get("audioUrl") != null:
		parts.append("(Tem uma gravação de voz: ela toca aqui num próximo passo.)")
	var feedback: String = report.get("emmaFeedback", "")
	if feedback != "":
		parts.append("Professora Emma: %s" % feedback)
	for stamp in report.get("stamps", []):
		parts.append("Carimbo de %s: %s %s" % [stamp.get("author", "?"), stamp.get("stampLabel", ""), stamp.get("comment", "")])
	parts.append("Entregue em %s." % format_day(report.get("createdAt", "")))
	return "\n\n".join(parts)


static func build_mailbox_entries(state: Dictionary) -> Array:
	var letters: Array = state.get("letters", [])
	if letters.is_empty():
		return [_item("A caixa de correio está vazia", "As cartas e as respostas dos personagens aparecem aqui.")]
	var profiles: Array = state.get("characterProfiles", [])
	var entries: Array = [_heading("Cartas (%d)" % letters.size())]
	for letter in letters:
		entries.append(_build_letter_entry(letter, profiles))
	return entries


static func _build_letter_entry(letter: Dictionary, profiles: Array) -> Dictionary:
	var subject: String = letter.get("subject", "Carta")
	if letter.get("direction", "") == RECEIVED_LETTER_DIRECTION:
		var sender := character_display_name(letter.get("fromCharacterId", MENTOR_CHARACTER_ID), profiles)
		return _item("De %s: %s" % [sender, subject], "%s\n\nChegou em %s." % [letter.get("replyText", ""), format_day(letter.get("repliedAt", letter.get("createdAt", "")))])
	var recipient := character_display_name(letter.get("toCharacterId", MENTOR_CHARACTER_ID), profiles)
	var letter_text := "%s\n\nEnviada para %s em %s." % [letter.get("bodyText", ""), recipient, format_day(letter.get("createdAt", ""))]
	if letter.get("status", "") == REPLIED_LETTER_STATUS:
		letter_text += "\n\nResposta de %s:\n%s" % [recipient, letter.get("replyText", "")]
		return _item("%s (respondida)" % subject, letter_text)
	return _item(subject, letter_text + "\n\nAinda sem resposta.")


## Nome do personagem pelo perfil de carta salvo pelo admin; sem perfil, o id vira nome legível.
## O catálogo dos personagens embutidos (nomes com acento, selos) ainda mora no JavaScript do app.
static func character_display_name(character_id: String, profiles: Array) -> String:
	for profile in profiles:
		if profile.get("id", "") == character_id:
			var address_name: String = profile.get("letter", {}).get("addressName", "")
			if address_name != "":
				return address_name
	return " ".join(Array(character_id.split("_")).map(func(word: String): return word.capitalize()))


## "2026-11-06T18:00:00.000Z" → "06/11/2026".
static func format_day(iso_timestamp) -> String:
	var text := str(iso_timestamp) if iso_timestamp != null else ""
	if text.length() < 10:
		return "data desconhecida"
	return "%s/%s/%s" % [text.substr(8, 2), text.substr(5, 2), text.substr(0, 4)]


static func _shorten(text: String) -> String:
	return text if text.length() <= 60 else text.substr(0, 57).strip_edges() + "…"


static func _heading(label: String) -> Dictionary:
	return {"heading": true, "label": label}


static func _item(label: String, text: String) -> Dictionary:
	return {"label": label, "text": text}
