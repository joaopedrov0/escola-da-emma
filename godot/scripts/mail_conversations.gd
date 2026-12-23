extends RefCounted
## As cartas como conversas, uma por personagem (como num app de mensagens): as que o personagem
## mandou, as que ela escreveu e a resposta de cada uma, em ordem de data. Só lê o estado.

const LetterCatalog = preload("res://scripts/letter_catalog.gd")
const RECEIVED_DIRECTION := "recebida"
const REPLIED_STATUS := "respondida"


static func letter_character(letter: Dictionary) -> String:
	if letter.get("direction", "") == RECEIVED_DIRECTION:
		return str(letter.get("fromCharacterId", LetterCatalog.MENTOR_FALLBACK_ID))
	return str(letter.get("toCharacterId", LetterCatalog.MENTOR_FALLBACK_ID))


## `[{id, name, items, unread, last}]`: primeiro quem tem carta nova, depois a conversa mais recente,
## e no fim os personagens com quem ela ainda não trocou cartas. Cada item é
## `{kind: received | sent | reply, letter, at, unread}`.
static func build_conversations(state: Dictionary, read_letter_ids: Dictionary) -> Array:
	var by_character := {}
	for recipient in LetterCatalog.list_letter_recipients(state):
		by_character[recipient["id"]] = {"id": recipient["id"], "name": recipient["name"], "items": [], "unread": 0, "last": ""}
	for letter in state.get("letters", []):
		var character_id := letter_character(letter)
		if not by_character.has(character_id):
			by_character[character_id] = {"id": character_id, "name": LetterCatalog.character_letter_profile(character_id, state).get("addressName", character_id), "items": [], "unread": 0, "last": ""}
		add_letter_items(by_character[character_id], letter, read_letter_ids)
	var conversations: Array = by_character.values()
	for conversation in conversations:
		conversation["items"].sort_custom(func(a, b): return str(a["at"]) < str(b["at"]))
	conversations.sort_custom(func(a, b): return [a["unread"] > 0, a["last"]] > [b["unread"] > 0, b["last"]])
	return conversations


static func add_letter_items(conversation: Dictionary, letter: Dictionary, read_letter_ids: Dictionary) -> void:
	var unread := not read_letter_ids.has(letter.get("id", ""))
	if letter.get("direction", "") == RECEIVED_DIRECTION:
		append_item(conversation, {"kind": "received", "letter": letter, "at": str(letter.get("createdAt", letter.get("repliedAt", ""))), "unread": unread})
		return
	append_item(conversation, {"kind": "sent", "letter": letter, "at": str(letter.get("createdAt", "")), "unread": false})
	if letter.get("status", "") == REPLIED_STATUS and str(letter.get("replyText", "")) != "":
		append_item(conversation, {"kind": "reply", "letter": letter, "at": str(letter.get("repliedAt", letter.get("createdAt", ""))), "unread": unread})


static func append_item(conversation: Dictionary, item: Dictionary) -> void:
	conversation["items"].append(item)
	if item["unread"]:
		conversation["unread"] += 1
	if str(item["at"]) > str(conversation["last"]):
		conversation["last"] = item["at"]


## Como a carta aparece na folha: papel, tinta, letra e os textos prontos.
static func letter_writing(item: Dictionary, state: Dictionary) -> Dictionary:
	var letter: Dictionary = item["letter"]
	var profile := LetterCatalog.character_letter_profile(letter_character(letter), state)
	var student_name: String = state.get("student", {}).get("name", "Exploradora")
	if item["kind"] == "sent":
		return {"paper": letter.get("paperStyle", LetterCatalog.DEFAULT_PAPER), "ink": str(letter.get("inkId", "")), "font": str(letter.get("fontId", "")),
			"subject": letter.get("subject", ""), "greeting": profile.get("greetingTo", ""), "body": LetterCatalog.clean_letter_text(letter.get("bodyText", "")),
			"signature": "Com carinho, %s" % student_name, "stickers": letter.get("stickers", []),
			"wax": Color(LetterCatalog.find_stamp(str(letter.get("stampId", "")), state).get("wax", "#a3262a"))}
	return {"paper": "pergaminho", "ink": profile.get("inkId", ""), "font": profile.get("fontId", ""), "subject": letter.get("subject", "") if item["kind"] == "received" else "",
		"greeting": str(profile.get("replyGreeting", "")).replace("{nome}", student_name), "body": LetterCatalog.clean_letter_text(letter.get("replyText", "")),
		"signature": "%s\n%s" % [profile.get("closing", ""), profile.get("signature", "")], "wax": Color(profile.get("sealColor", "#8c1f2a"))}
