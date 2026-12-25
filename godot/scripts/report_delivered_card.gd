extends PanelContainer
## Cartão "Relatório entregue!" por cima do livro, grande para ela ver que deu certo: onde o
## relatório foi parar, o título dela, as medalhas novas em destaque e que a resposta chega pelo
## correio quando alguém escrever (sem prometer quando).

const GameTheme = preload("res://scripts/game_theme.gd")
const KeyHint = preload("res://scripts/key_hint.gd")
const MEDAL_COLOR := Color("7a4d00")

var _title: Label
var _lines: Label
var _medals: Label
var _column: VBoxContainer


func _init() -> void:
	var box := GameTheme.flat_box(GameTheme.CREAM, 14, 40, 30)
	box.set_border_width_all(5)
	box.border_color = GameTheme.GOLD
	box.shadow_color = Color(0, 0, 0, 0.4)
	box.shadow_size = 12
	add_theme_stylebox_override("panel", box)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	_column = column
	_title = card_label(40, GameTheme.WOOD_DARK)
	_title.text = "Relatório entregue!"
	_lines = card_label(24, GameTheme.INK)
	_medals = card_label(26, MEDAL_COLOR)
	for part in [_title, _lines, _medals]:
		column.add_child(part)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


static func card_label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.custom_minimum_size.x = 600
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


## As teclas do cartão, no desenho de sempre: E escreve outro relatório, Esc fecha a mesa.
func add_key_hints(write_another: Callable, close_desk: Callable) -> void:
	var hints := KeyHint.make_row([KeyHint.make(["E"], "escrever outro", write_another), KeyHint.make(["Esc"], "fechar", close_desk)])
	hints.alignment = FlowContainer.ALIGNMENT_CENTER
	_column.add_child(hints)


## `response` é a resposta do núcleo ao entregar (`newlyUnlockedBadges`); `title` é o título dela agora.
func show_delivery(response: Dictionary, title: String) -> void:
	_lines.text = "\n".join(PackedStringArray(["Ele já está na estante da biblioteca.", "Seu título agora: %s." % title,
		"Quando alguém escrever uma resposta, ela chega pela caixa de correio."]))
	var badge_titles: Array = response.get("newlyUnlockedBadges", []).map(func(badge): return badge.get("title", ""))
	_medals.text = ("Medalha nova: %s!" if badge_titles.size() == 1 else "Medalhas novas: %s!") % ", ".join(PackedStringArray(badge_titles))
	_medals.visible = not badge_titles.is_empty()
	visible = true


func describe_card() -> String:
	return "%s\n%s\n%s" % [_title.text, _lines.text, _medals.text if _medals.visible else ""]
