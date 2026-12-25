extends Button
## Dica de tecla: a mesma tecla de teclado desenhada do guia do canto (andar e pausa), com o que ela
## faz embaixo, numa plaquinha escura. Assim ela reconhece pelo formato, em qualquer tela, que aquilo
## é um guia. Quando a dica tem uma ação, clicar faz o mesmo que apertar a tecla. Criada com
## `new(teclas, texto)` (as bandejas da mesa de máquinas), é a versão sem plaquinha, com o texto ao lado.

const GameTheme = preload("res://scripts/game_theme.gd")
const KEY_SIZE := 30.0
const KEY_GAP := 4.0
const KEY_DEPTH := 4.0
const KEY_FACE := Color("fdf3dc")
const KEY_SIDE := Color("b49a74")
const KEY_MARK := Color("3b2a1d")
const BACKING := Color(0.16, 0.1, 0.05, 0.78)
const BACKING_HOVER := Color(0.3, 0.19, 0.09, 0.92)
const CAPTION_SIZE := 18
const PADDING := Vector2(12, 8)
const CAPTION_GAP := 6.0
## Teclas que viram setas desenhadas; o resto é escrito na tecla ("Esc", "E", "Enter").
const ARROWS := {"←": Vector2.LEFT, "→": Vector2.RIGHT, "↑": Vector2.UP, "↓": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}

## As teclas da dica, em ordem: ["Esc"], ["E"], ["↑", "↓"], ["←", "→"].
var keys: Array = []
var caption := "":
	set(new_caption):
		caption = new_caption
		fit_to_caption()
## Com pouca altura (o cabeçalho da mesa de máquinas): o que a tecla faz vai ao lado dela, não embaixo.
var inline := false:
	set(new_inline):
		inline = new_inline
		fit_to_caption()
## Sem plaquinha escura, para quando a dica já está sobre um fundo escuro (bandejas da mesa).
var plain := false:
	set(new_plain):
		plain = new_plain
		fit_to_caption()
var _hovered := false


func _init(key_list: Array = [], first_caption := "") -> void:
	if key_list.is_empty():
		return
	keys = key_list
	inline = true
	plain = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption = first_caption


## `action` vazia: a dica só mostra a tecla (não dá para clicar).
static func make(key_list: Array, what: String, action := Callable()) -> Button:
	var hint: Button = load("res://scripts/key_hint.gd").new()
	hint.keys = key_list
	hint.caption = what
	if action.is_valid():
		hint.pressed.connect(action)
	else:
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return hint


func _ready() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	text = ""
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if mouse_filter != Control.MOUSE_FILTER_IGNORE else Control.CURSOR_ARROW
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_entered.connect(set_hovered.bind(true))
	mouse_exited.connect(set_hovered.bind(false))
	for style in ["normal", "hover", "pressed", "focus"]:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())
	fit_to_caption()


func fit_to_caption() -> void:
	custom_minimum_size = hint_size()
	reset_size()
	queue_redraw()


func set_hovered(hovered: bool) -> void:
	_hovered = hovered
	queue_redraw()


func key_width(key: String) -> float:
	return KEY_SIZE if ARROWS.has(key) or key.length() <= 1 else KEY_SIZE + 14.0 * (key.length() - 1)


func keys_width() -> float:
	var total := 0.0
	for key in keys:
		total += key_width(key)
	return total + KEY_GAP * maxf(0, keys.size() - 1)


func caption_width() -> float:
	return get_theme_default_font().get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, CAPTION_SIZE).x


func hint_size() -> Vector2:
	if plain:
		return Vector2(keys_width() + caption_width() + 10.0, KEY_SIZE + KEY_DEPTH)
	if inline:
		return Vector2(keys_width() + caption_width() + PADDING.x * 3, KEY_SIZE + KEY_DEPTH + 12)
	var width := maxf(keys_width(), caption_width()) + PADDING.x * 2
	return Vector2(width, PADDING.y * 2 + KEY_SIZE + KEY_DEPTH + CAPTION_GAP + CAPTION_SIZE + 4)


## O que a dica diz, para os testes ("Esc fechar").
func hint_text() -> String:
	return "%s %s" % [" ".join(PackedStringArray(keys)), caption]


func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	var clickable := mouse_filter != Control.MOUSE_FILTER_IGNORE
	if not plain:
		draw_style_box(GameTheme.flat_box(BACKING_HOVER if _hovered and clickable else BACKING, 10, 0, 0), area)
	var x := 0.0 if plain else (PADDING.x if inline else (size.x - keys_width()) / 2.0)
	var key_top := 0.0 if plain else (6.0 if inline else PADDING.y)
	for key in keys:
		var key_rect := Rect2(Vector2(x, key_top), Vector2(key_width(key), KEY_SIZE))
		draw_key_cap(self, key_rect)
		if ARROWS.has(key):
			draw_key_arrow(self, key_rect.get_center(), ARROWS[key])
		else:
			draw_string(get_theme_default_font(), key_rect.position + Vector2(0, KEY_SIZE * 0.72), key, HORIZONTAL_ALIGNMENT_CENTER, key_rect.size.x, 17, KEY_MARK)
		x += key_rect.size.x + KEY_GAP
	if inline:
		var gap := 10.0 if plain else PADDING.x
		draw_string(get_theme_default_font(), Vector2(x - KEY_GAP + gap, key_top + KEY_SIZE * 0.72), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, CAPTION_SIZE, GameTheme.CREAM)
		return
	var caption_y := PADDING.y + KEY_SIZE + KEY_DEPTH + CAPTION_GAP + CAPTION_SIZE - 2
	draw_string(get_theme_default_font(), Vector2(0, caption_y), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, CAPTION_SIZE, GameTheme.CREAM)


## Tecla com a lateral mais escura embaixo, como uma tecla de teclado vista de frente.
static func draw_key_cap(canvas: CanvasItem, key_rect: Rect2) -> void:
	canvas.draw_style_box(GameTheme.flat_box(KEY_SIDE, 6, 0, 0), Rect2(key_rect.position + Vector2(0, KEY_DEPTH), key_rect.size))
	canvas.draw_style_box(GameTheme.flat_box(KEY_FACE, 6, 0, 0), key_rect)


static func draw_key_arrow(canvas: CanvasItem, center: Vector2, direction: Vector2) -> void:
	var side := Vector2(-direction.y, direction.x)
	canvas.draw_colored_polygon(PackedVector2Array([center + direction * 8, center - direction * 5 + side * 7, center - direction * 5 - side * 7]), KEY_MARK)


## Fileira de dicas, da esquerda para a direita; passa para a linha de baixo se não couber.
static func make_row(hints: Array) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	for hint in hints:
		row.add_child(hint)
	return row
