extends RefCounted
## Transforma o estado da escola (JSON do núcleo, igual ao do app dos pais) no que o mural mostra de
## perto e nos livros da estante (o correio tem o painel próprio, `mailbox_panel.gd`). Só lê: nada aqui grava. Cada entrada é um Dictionary:
## `{"heading": true, "label": ...}` (título de seção) ou `{"label": ..., "text": ...}` (item); a missão
## leva também `missionId`, para o mural abrir a cena dela.

const CONVERTED_QUESTION_STATUS := "transformada_em_missao"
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
	var entry := _item(mission_label + ("  (concluída)" if report_count > 0 else ""), mission_text)
	entry["missionId"] = mission_id
	return entry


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
