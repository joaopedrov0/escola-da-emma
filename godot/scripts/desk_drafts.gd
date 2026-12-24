extends RefCounted
## Rascunhos das mesas de escrita (relatório e carta). Fechar a mesa guarda o que ela fez, para nada
## se perder sem perguntar; a mesa traz o rascunho de volta quando abre de novo. Ficam só neste
## computador, na pasta de dados do jogo, e somem quando ela entrega ou começa de novo.

const DRAFT_FOLDER := "rascunhos"


static func draft_path(key: String) -> String:
	return SchoolCore.data_dir.path_join(DRAFT_FOLDER).path_join(key.validate_filename() + ".json")


static func save_draft(key: String, data: Dictionary) -> void:
	if SchoolCore.data_dir == "":
		return
	DirAccess.make_dir_recursive_absolute(SchoolCore.data_dir.path_join(DRAFT_FOLDER))
	var file := FileAccess.open(draft_path(key), FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data.merged({"savedAt": Time.get_unix_time_from_system()})))


static func load_draft(key: String) -> Dictionary:
	if SchoolCore.data_dir == "" or not FileAccess.file_exists(draft_path(key)):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(draft_path(key)))
	return parsed if parsed is Dictionary else {}


## O rascunho guardado por último cujo nome começa com `prefix`: `{"key": ..., "data": ...}` ou vazio.
static func newest_draft(prefix: String) -> Dictionary:
	var folder := SchoolCore.data_dir.path_join(DRAFT_FOLDER)
	var newest := {}
	if SchoolCore.data_dir == "" or not DirAccess.dir_exists_absolute(folder):
		return newest
	for file_name in DirAccess.get_files_at(folder):
		if not file_name.begins_with(prefix) or file_name.get_extension() != "json":
			continue
		var data := load_draft(file_name.get_basename())
		if not data.is_empty() and float(data.get("savedAt", 0)) >= float(newest.get("data", {}).get("savedAt", -1)):
			newest = {"key": file_name.get_basename(), "data": data}
	return newest


static func delete_draft(key: String) -> void:
	if key != "" and SchoolCore.data_dir != "" and FileAccess.file_exists(draft_path(key)):
		DirAccess.remove_absolute(draft_path(key))
