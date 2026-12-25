extends RefCounted
## Visual dos controles do jogo (botões, campos, listas, barras de rolagem) na paleta de madeira e
## papel da casa, no lugar do cinza padrão do Godot. `apply_to_default_theme` muda o tema padrão, que
## vale para todos os painéis; botões de ação principal usam a variação "PrimaryButton".

const INK := Color("3b2a1d")
const PAPER := Color("fffaf0")
const PAPER_EDGE := Color("d9c3a0")
## Dicas e textos de exemplo: escuros o bastante para ler no papel (contraste de pelo menos 4,5:1).
const PLACEHOLDER := Color("7a6450")
const WOOD := Color("5b3a1e")
const WOOD_HOVER := Color("74502c")
const WOOD_PRESSED := Color("3e2714")
const WOOD_SHADOW := Color("2e1d0e")
const WOOD_DARK := Color("2b1a0e")
const GOLD := Color("e0b347")
const GOLD_HOVER := Color("ecc463")
const GOLD_PRESSED := Color("c99a33")
const GOLD_SHADOW := Color("a0782a")
const CREAM := Color("fdf3dc")
const FOCUS_BROWN := Color("8b5a2b")
## Cores dos painéis de papel (cena da missão e ajustes dos pais).
const PANEL_BACKGROUND_COLOR := Color("fdf6e3")
const PANEL_BORDER_COLOR := Color("8b5a2b")
const TITLE_COLOR := Color("5b3a1e")
const BODY_COLOR := Color("3b2a1d")
const HEADING_COLOR := Color("8b5a2b")
const HINT_COLOR := Color("6f5a45")


static func apply_to_default_theme() -> void:
	var theme := ThemeDB.get_default_theme()
	## Nenhum texto menor que 18 (guia de acessibilidade do Xbox para PC), a não ser que a tela peça maior.
	theme.default_font_size = 18
	style_buttons(theme, "Button", WOOD, WOOD_HOVER, WOOD_PRESSED, WOOD_SHADOW, CREAM)
	theme.add_type("PrimaryButton")
	theme.set_type_variation("PrimaryButton", "Button")
	style_buttons(theme, "PrimaryButton", GOLD, GOLD_HOVER, GOLD_PRESSED, GOLD_SHADOW, INK)
	style_toolbar_buttons(theme)
	style_option_button(theme)
	style_text_fields(theme)
	style_popup_menu(theme)
	style_scroll_bar(theme, "VScrollBar")
	style_scroll_bar(theme, "HScrollBar")


static func flat_box(color: Color, radius: int, margin_x: float, margin_y: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.content_margin_left = margin_x
	box.content_margin_right = margin_x
	box.content_margin_top = margin_y
	box.content_margin_bottom = margin_y
	return box


## Botões da barra de ferramentas do relatório: sem fundo, com texto escuro que continua legível
## no hover (papel mais escuro) e quando marcados (dourado).
static func style_toolbar_buttons(theme: Theme) -> void:
	theme.add_type("ToolbarButton")
	theme.set_type_variation("ToolbarButton", "Button")
	for state in [["normal", Color(PAPER, 0.0)], ["hover", PAPER_EDGE], ["pressed", GOLD], ["hover_pressed", GOLD_HOVER], ["disabled", Color(PAPER, 0.0)]]:
		theme.set_stylebox(state[0], "ToolbarButton", flat_box(state[1], 8, 12, 6))
	theme.set_stylebox("focus", "ToolbarButton", StyleBoxEmpty.new())
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		theme.set_color(color_name, "ToolbarButton", INK)
	theme.set_color("font_disabled_color", "ToolbarButton", PLACEHOLDER)


## Botão com uma borda de baixo mais escura, que some quando ele é apertado.
static func style_buttons(theme: Theme, type_name: String, color: Color, hover: Color, pressed: Color, shadow: Color, font_color: Color) -> void:
	for state in [["normal", color], ["hover", hover], ["pressed", pressed], ["disabled", color.lerp(PAPER_EDGE, 0.6)]]:
		var box := flat_box(state[1], 10, 16, 7)
		if state[0] != "pressed":
			box.border_width_bottom = 3
			box.border_color = shadow if state[0] != "disabled" else PAPER_EDGE
		theme.set_stylebox(state[0], type_name, box)
	theme.set_stylebox("focus", type_name, focus_ring())
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		theme.set_color(color_name, type_name, font_color)
	theme.set_color("font_disabled_color", type_name, font_color.lerp(PAPER, 0.5))


static func focus_ring() -> StyleBoxFlat:
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.set_corner_radius_all(11)
	ring.set_border_width_all(3)
	ring.border_color = GOLD
	ring.set_expand_margin_all(2)
	return ring


static func field_box(border: Color) -> StyleBoxFlat:
	var box := flat_box(PAPER, 8, 12, 8)
	box.set_border_width_all(2)
	box.border_color = border
	return box


## Seletores parecem campos de papel, para não competir com os botões.
static func style_option_button(theme: Theme) -> void:
	theme.set_stylebox("normal", "OptionButton", field_box(PAPER_EDGE))
	theme.set_stylebox("hover", "OptionButton", field_box(FOCUS_BROWN))
	theme.set_stylebox("pressed", "OptionButton", field_box(FOCUS_BROWN))
	theme.set_stylebox("disabled", "OptionButton", field_box(PAPER_EDGE))
	theme.set_stylebox("focus", "OptionButton", focus_ring())
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		theme.set_color(color_name, "OptionButton", INK)


static func style_text_fields(theme: Theme) -> void:
	for type_name in ["LineEdit", "TextEdit"]:
		theme.set_stylebox("normal", type_name, field_box(PAPER_EDGE))
		theme.set_stylebox("focus", type_name, field_box(FOCUS_BROWN))
		theme.set_stylebox("read_only", type_name, field_box(PAPER_EDGE))
		theme.set_color("font_color", type_name, INK)
		theme.set_color("font_placeholder_color", type_name, PLACEHOLDER)
		theme.set_color("caret_color", type_name, FOCUS_BROWN)
		theme.set_color("selection_color", type_name, Color(GOLD, 0.45))
		theme.set_color("font_selected_color", type_name, INK)
	theme.set_color("background_color", "TextEdit", Color(0, 0, 0, 0))


static func style_popup_menu(theme: Theme) -> void:
	var panel := field_box(PAPER_EDGE)
	panel.set_content_margin_all(6)
	theme.set_stylebox("panel", "PopupMenu", panel)
	theme.set_stylebox("hover", "PopupMenu", flat_box(Color(GOLD, 0.55), 6, 8, 4))
	for color_name in ["font_color", "font_hover_color", "font_accelerator_color"]:
		theme.set_color(color_name, "PopupMenu", INK)
	theme.set_color("font_disabled_color", "PopupMenu", PLACEHOLDER)


static func style_scroll_bar(theme: Theme, type_name: String) -> void:
	theme.set_stylebox("scroll", type_name, flat_box(Color(PAPER_EDGE, 0.5), 6, 3, 3))
	theme.set_stylebox("grabber", type_name, flat_box(FOCUS_BROWN, 6, 3, 3))
	theme.set_stylebox("grabber_highlight", type_name, flat_box(Color("a0703f"), 6, 3, 3))
	theme.set_stylebox("grabber_pressed", type_name, flat_box(WOOD, 6, 3, 3))
