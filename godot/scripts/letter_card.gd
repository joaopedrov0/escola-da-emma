extends VBoxContainer
## Uma carta na conversa do correio: a mesma folha em que ela escreve (`letter_writing_sheet.gd`), só
## para ler, com papel, tinta, letra, selo e adesivos iguais aos de quando a carta foi feita. Embaixo,
## fora do papel, a data e, nas dela, se já foi respondida.

const LetterWritingSheet = preload("res://scripts/letter_writing_sheet.gd")
const HouseCloseupEntries = preload("res://scripts/house_closeup_entries.gd")
const FOOTER_COLOR := Color("d9c3a0")

var _sheet
var _footer := ""


## `writing` vem de `MailConversations.letter_writing`; `footer` é a data e, nas dela, a situação.
func show_letter(writing: Dictionary, footer: String, state: Dictionary, align_right: bool) -> void:
	_footer = footer
	add_theme_constant_override("separation", 12)
	_sheet = LetterWritingSheet.new()
	_sheet.show_written_letter(writing, state)
	_sheet.size_flags_horizontal = Control.SIZE_SHRINK_END if align_right else Control.SIZE_SHRINK_BEGIN
	add_child(_sheet)
	var footer_label := Label.new()
	footer_label.text = footer
	footer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if align_right else HORIZONTAL_ALIGNMENT_LEFT
	footer_label.add_theme_font_size_override("font_size", 14)
	footer_label.add_theme_color_override("font_color", FOOTER_COLOR)
	add_child(footer_label)


func card_text() -> String:
	return "\n".join(_sheet.sheet_texts() + PackedStringArray([_footer]))


func sticker_count() -> int:
	return _sheet.stickers().size()


static func footer_for(item: Dictionary) -> String:
	var day := HouseCloseupEntries.format_day(item.get("at", ""))
	if item["kind"] != "sent":
		return day
	var replied: bool = item["letter"].get("status", "") == "respondida"
	return "%s  ·  %s" % [day, "respondida" if replied else "esperando resposta"]
