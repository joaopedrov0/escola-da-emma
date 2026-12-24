extends RefCounted
## O que é novidade na casa, para o correio e o mural avisarem de longe: cartas que ela ainda não
## abriu (as mesmas marcas do correio) e missões que ela ainda não viu no mural. As marcas ficam só
## neste computador, na pasta de dados do jogo.

const MailConversations = preload("res://scripts/mail_conversations.gd")
const READ_LETTERS_FILE := "cartas-lidas.json"
const SEEN_MISSIONS_FILE := "missoes-vistas.json"


static func read_id_list(file_name: String) -> Dictionary:
	var path := SchoolCore.data_dir.path_join(file_name)
	var ids := {}
	if SchoolCore.data_dir == "" or not FileAccess.file_exists(path):
		return ids
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	for id in (parsed if parsed is Array else []):
		ids[str(id)] = true
	return ids


static func unread_letter_count(state: Dictionary) -> int:
	var total := 0
	for conversation in MailConversations.build_conversations(state, read_id_list(READ_LETTERS_FILE)):
		total += int(conversation["unread"])
	return total


## Missões ainda sem relatório que ela nunca viu no mural.
static func unseen_mission_ids(missions: Array) -> Array:
	var seen := read_id_list(SEEN_MISSIONS_FILE)
	return missions.map(func(mission): return str(mission.get("id", ""))).filter(func(id): return id != "" and not seen.has(id))


## Ela abriu o mural: as missões da lista deixam de ser novidade (a etiqueta NOVA aparece desta vez).
static func mark_missions_seen(missions: Array) -> void:
	var seen := read_id_list(SEEN_MISSIONS_FILE)
	for mission in missions:
		seen[str(mission.get("id", ""))] = true
	var file := FileAccess.open(SchoolCore.data_dir.path_join(SEEN_MISSIONS_FILE), FileAccess.WRITE) if SchoolCore.data_dir != "" else null
	if file:
		file.store_string(JSON.stringify(seen.keys()))
