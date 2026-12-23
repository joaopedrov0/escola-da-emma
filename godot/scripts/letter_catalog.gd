extends RefCounted
## Catálogo do Correio no jogo: lê `lettersCatalog` do estado (fonte única em data/letters-catalog.json)
## e resolve perfil de carta, papel, tinta, letra, selo e o que já está desbloqueado.

const FONTS_DIR := "res://fonts/"
const DEFAULT_PAPER := "caderno"
const MENTOR_FALLBACK_ID := "professora_emma"
const PAPER_COLORS := {"caderno": Color("fbf8ef"), "pergaminho": Color("f1e2bd"), "estrelado": Color("1f2a4a"), "botanico": Color("f1e5c4")}
const ENVELOPE_COLORS := {"cream": Color("f3e6c8"), "kraft": Color("c9a272")}
const GREETING_PATTERN := "(?i)^querid[oa]\\b.{0,40}[,!:]$"
const CLOSING_PATTERN := "(?i)^(com (carinho|admiração|amor|saudade)|um abraço|abraços|beijos)"
const SIGNATURE_PATTERN := "(?i)^(professora emma|profª emma|exploradora|emma)\\.?$"
const EMOJI_PATTERN := "[\\x{1F000}-\\x{1FAFF}\\x{2600}-\\x{27BF}\\x{FE0F}\\x{200D}]"

static var _font_cache := {}


static func catalog_of(state: Dictionary) -> Dictionary:
	return state.get("lettersCatalog", {})


## Perfil de carta de um personagem: genérico ← embutido ← pacote importado ← o que o admin salvou
## (`characterProfiles`), na mesma ordem do app dos pais.
static func character_letter_profile(character_id: String, state: Dictionary) -> Dictionary:
	var catalog := catalog_of(state)
	var pack := find_character_pack(character_id)
	var display_name: String = pack.get("name", " ".join(Array(character_id.split("_")).map(func(word: String): return word.capitalize())))
	var profile := {}
	for key in catalog.get("genericLetterProfile", {}):
		profile[key] = str(catalog["genericLetterProfile"][key]).replace("{nomePersonagem}", display_name).replace("{corPersonagem}", pack.get("color", "#8c1f2a"))
	profile.merge(catalog.get("builtinLetterProfiles", {}).get(character_id, {}), true)
	profile.merge(pack.get("letter", {}), true)
	for saved in state.get("characterProfiles", []):
		if saved.get("id", "") == character_id:
			profile.merge(saved.get("letter", {}), true)
	return profile


## Pacote de personagem desta máquina (`SchoolCore.character_packs`), ou {} para um embutido.
static func find_character_pack(character_id: String) -> Dictionary:
	for pack in SchoolCore.character_packs:
		if pack.get("id", "") == character_id:
			return pack
	return {}


## Os personagens que os pais tiraram da escola (`removedCharacterIds` do estado).
static func is_removed_character(character_id: String, state: Dictionary) -> bool:
	return character_id in state.get("removedCharacterIds", [])


## Quem faz o papel de mentora agora (o núcleo resolve; a Professora Emma se o estado não diz).
static func mentor_id(state: Dictionary) -> String:
	return str(state.get("mentorCharacterId", MENTOR_FALLBACK_ID))


## Para quem ela pode escrever: os personagens embutidos, os importados e os que o admin configurou,
## menos os que saíram da escola.
static func list_letter_recipients(state: Dictionary) -> Array:
	var ids: Array = catalog_of(state).get("builtinLetterProfiles", {}).keys()
	for character_id in SchoolCore.character_packs.map(func(pack): return pack.get("id", "")) + state.get("characterProfiles", []).map(func(saved): return saved.get("id", "")):
		if character_id != "" and not character_id in ids:
			ids.append(character_id)
	ids = ids.filter(func(id): return not is_removed_character(id, state))
	return ids.map(func(id): return {"id": id, "name": character_letter_profile(id, state).get("addressName", id)})


## Regra `unlock`: null (livre) | {badge} | {reports}, igual à do app.
static func is_unlocked(unlock, state: Dictionary) -> bool:
	if not unlock is Dictionary:
		return true
	if unlock.has("badge"):
		var badge_ok: bool = state.get("badges", []).any(func(badge): return badge.get("id", "") == unlock["badge"] and badge.get("unlocked", false) == true)
		if not badge_ok:
			return false
	return state.get("reports", []).size() >= int(unlock.get("reports", 0))


static func describe_unlock(unlock, state: Dictionary) -> String:
	if not unlock is Dictionary:
		return ""
	if unlock.has("badge"):
		for badge in state.get("badges", []):
			if badge.get("id", "") == unlock["badge"]:
				return "ganhe a medalha %s" % badge.get("title", "especial")
		return "ganhe uma medalha especial"
	return "publique %d relatório(s)" % int(unlock.get("reports", 0))


static func ink_color(ink_id: String, paper: String, state: Dictionary) -> Color:
	var catalog := catalog_of(state)
	var paper_info: Dictionary = catalog.get("papers", {}).get(paper, {})
	var ink: Dictionary = catalog.get("inks", {}).get(ink_id, catalog.get("inks", {}).get(paper_info.get("defaultInk", "marrom"), {}))
	return Color(ink.get("onDark", "#f3efe2") if paper_info.get("dark", false) else ink.get("color", "#26221d"))


static func handwriting_font(font_id: String, paper: String, state: Dictionary) -> Font:
	var catalog := catalog_of(state)
	var fonts: Dictionary = catalog.get("fonts", {})
	var chosen: Dictionary = fonts.get(font_id, fonts.get(catalog.get("papers", {}).get(paper, {}).get("defaultFont", "kalam"), {}))
	var file_name: String = chosen.get("file", "")
	if file_name == "":
		return ThemeDB.fallback_font
	if not _font_cache.has(file_name):
		_font_cache[file_name] = load(FONTS_DIR + file_name)
	return _font_cache[file_name]


static func find_stamp(stamp_id: String, state: Dictionary) -> Dictionary:
	var stamps: Array = catalog_of(state).get("stamps", [])
	for stamp in stamps:
		if stamp.get("id", "") == stamp_id:
			return stamp
	return stamps[0] if not stamps.is_empty() else {"id": "selo_lupa", "title": "Lupa Curiosa", "wax": "#a3262a"}


static func paper_color(paper: String) -> Color:
	return PAPER_COLORS.get(paper, PAPER_COLORS[DEFAULT_PAPER])


## Tira saudação e assinatura que cartas antigas guardavam no texto (a folha já as desenha),
## como `cleanLetterText` do app.
static func clean_letter_text(text: String) -> String:
	var lines: Array = Array(RegEx.create_from_string(EMOJI_PATTERN).sub(text, "", true).split("\n")).map(func(line: String): return line.strip_edges(false, true))
	while not lines.is_empty() and lines[0].strip_edges() == "":
		lines.pop_front()
	if lines.size() > 1 and _matches(GREETING_PATTERN, lines[0].strip_edges()):
		lines.pop_front()
	while not lines.is_empty() and lines[-1].strip_edges() == "":
		lines.pop_back()
	for pass_number in 2:
		if not lines.is_empty() and (_matches(SIGNATURE_PATTERN, lines[-1].strip_edges()) or _matches(CLOSING_PATTERN, lines[-1].strip_edges())):
			lines.pop_back()
	return "\n".join(PackedStringArray(lines)).strip_edges()


static func _matches(pattern: String, text: String) -> bool:
	var regex := RegEx.create_from_string(pattern)
	return regex.search(text) != null
