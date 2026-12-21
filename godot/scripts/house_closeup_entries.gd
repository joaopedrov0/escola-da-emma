extends RefCounted
## Leituras do estado da escola (JSON do núcleo, igual ao do app dos pais) que mais de uma tela usa:
## os livros da estante, um por assunto, e as datas no formato daqui. Só lê: nada aqui grava.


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
