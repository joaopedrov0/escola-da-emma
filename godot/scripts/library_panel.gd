extends CanvasLayer
## Estante da biblioteca, como no app antigo: os livros em pé na prateleira, um por assunto com a
## lombada na cor dele e o número de descobertas, e a caixa de medalhas no fim. Setas escolhem,
## E ou Enter abre o livro; no livro, as setas viram as páginas e Esc volta para a estante.

signal library_closed

const GameTheme = preload("res://scripts/game_theme.gd")
const HouseCloseupEntries = preload("res://scripts/house_closeup_entries.gd")
const LibraryBookView = preload("res://scripts/library_book_view.gd")
const KeyHint = preload("res://scripts/key_hint.gd")
const BOOK_COLORS := [Color("1f3b5c"), Color("5a2a3a"), Color("2f4a35"), Color("3b2f4f"), Color("6b3b1a"), Color("244a4f")]
const MEDAL_BOX_COLOR := Color("7a5a12")
const SHELF_SIZE := Vector2(1100, 470)
const CABINET_COLOR := Color("23150b")
const PLANK_COLOR := Color("6b4226")
const HINT_COLOR := Color("d9c3a0")

var is_library_open := false

var _root: Control
var _shelf_view: Control
var _spine_row: HBoxContainer
var _book_view
var _hint_label: Label
## Dicas de tecla embaixo da estante ou do livro (clicáveis: viram a página, voltam, fecham).
var _hint_row: HFlowContainer
## Cada livro: {name, color, reports} ou o de medalhas, {name, color, badges}.
var _books: Array = []
var _selected_book := 0
var _open_page := -1
## Abertura (par de páginas) do relatório aberto, e quantas ele tem.
var _open_spread := 0
var _spread_count := 1


class BookSpine extends Control:
	## Lombada desenhada: faixas douradas, título em pé e o número de páginas embaixo.
	var title := ""
	var count := 0
	var color := Color.BLACK
	var selected := false

	func _draw() -> void:
		var lift := 14.0 if selected else 0.0
		var body := Rect2(Vector2(0, lift * -1 + 14), size - Vector2(0, 14))
		draw_rect(body, color)
		draw_rect(Rect2(body.position, Vector2(6, body.size.y)), color.darkened(0.35))
		draw_rect(Rect2(body.position + Vector2(body.size.x - 6, 0), Vector2(6, body.size.y)), color.darkened(0.25))
		for band_y in [18.0, 28.0, body.size.y - 46.0, body.size.y - 36.0]:
			draw_rect(Rect2(body.position + Vector2(0, band_y), Vector2(body.size.x, 3)), GameTheme.GOLD.darkened(0.15))
		draw_rect(Rect2(body.position + Vector2(12, 40), Vector2(body.size.x - 24, body.size.y - 96)), Color(GameTheme.GOLD, 0.7), false, 2.0)
		if selected:
			draw_rect(body.grow(3), GameTheme.GOLD, false, 4.0)
		var font := get_theme_default_font()
		draw_set_transform(body.position + Vector2(body.size.x / 2 + 8, body.size.y - 70), -PI / 2)
		draw_string(font, Vector2.ZERO, title, HORIZONTAL_ALIGNMENT_CENTER, body.size.y - 130, 20, GameTheme.CREAM)
		draw_set_transform(Vector2.ZERO)
		var badge_center := body.position + Vector2(body.size.x / 2, body.size.y - 18)
		draw_circle(badge_center, 13.0, GameTheme.GOLD)
		draw_string(font, badge_center + Vector2(-13, 6), str(count), HORIZONTAL_ALIGNMENT_CENTER, 26, 18, GameTheme.INK)


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim_backdrop := ColorRect.new()
	dim_backdrop.color = Color(0, 0, 0, 0.6)
	_root.add_child(dim_backdrop)
	dim_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center_box := CenterContainer.new()
	_root.add_child(center_box)
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	center_box.add_child(column)
	_shelf_view = build_shelf_view()
	column.add_child(_shelf_view)
	_book_view = LibraryBookView.new()
	column.add_child(_book_view)
	_hint_label = Label.new()
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.add_theme_font_size_override("font_size", 18)
	_hint_label.add_theme_color_override("font_color", HINT_COLOR)
	column.add_child(_hint_label)
	_hint_row = KeyHint.make_row([])
	_hint_row.alignment = FlowContainer.ALIGNMENT_CENTER
	column.add_child(_hint_row)
	_root.visible = false


func build_shelf_view() -> PanelContainer:
	var cabinet := PanelContainer.new()
	cabinet.custom_minimum_size = SHELF_SIZE
	var cabinet_style := GameTheme.flat_box(CABINET_COLOR, 14, 28, 22)
	cabinet_style.set_border_width_all(10)
	cabinet_style.border_color = GameTheme.WOOD
	cabinet.add_theme_stylebox_override("panel", cabinet_style)
	var column := VBoxContainer.new()
	cabinet.add_child(column)
	var title := Label.new()
	title.text = "Estante de Descobertas"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", GameTheme.GOLD)
	column.add_child(title)
	_spine_row = HBoxContainer.new()
	_spine_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_spine_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_spine_row.add_theme_constant_override("separation", 10)
	column.add_child(_spine_row)
	var plank := ColorRect.new()
	plank.color = PLANK_COLOR
	plank.custom_minimum_size = Vector2(0, 14)
	column.add_child(plank)
	return cabinet


func open_library() -> void:
	var state: Dictionary = SchoolCore.school_state
	_books = HouseCloseupEntries.group_reports_into_books(state.get("reports", []), state.get("categories", []))
	for book_index in _books.size():
		_books[book_index]["color"] = BOOK_COLORS[book_index % BOOK_COLORS.size()]
	_books.append({"name": "Medalhas", "color": MEDAL_BOX_COLOR, "badges": state.get("badges", [])})
	_selected_book = clampi(_selected_book, 0, _books.size() - 1)
	_root.visible = true
	is_library_open = true
	show_shelf()


func show_shelf() -> void:
	_open_page = -1
	_book_view.visible = false
	_shelf_view.visible = true
	for old_spine in _spine_row.get_children():
		old_spine.queue_free()
	for book_index in _books.size():
		_spine_row.add_child(build_spine(book_index))
	_hint_label.text = "A estante ainda está vazia: cada relatório entregue na mesa vira uma página aqui." if _books.size() == 1 else ""
	set_key_hints([KeyHint.make(["←", "→"], "escolher"), KeyHint.make(["E"], "abrir", open_selected_book), KeyHint.make(["Esc"], "fechar", close_library)])


func set_key_hints(hints: Array) -> void:
	_hint_label.visible = _hint_label.text != ""
	for old_hint in _hint_row.get_children():
		_hint_row.remove_child(old_hint)
		old_hint.queue_free()
	for hint in hints:
		_hint_row.add_child(hint)


func build_spine(book_index: int) -> BookSpine:
	var book: Dictionary = _books[book_index]
	var spine := BookSpine.new()
	spine.title = book["name"]
	spine.count = book.get("reports", book.get("badges", [])).size()
	spine.color = book["color"]
	spine.selected = book_index == _selected_book
	spine.custom_minimum_size = Vector2(clampf(70 + spine.count * 8, 76, 120), 300 + (book_index * 37) % 60)
	spine.size_flags_vertical = Control.SIZE_SHRINK_END
	spine.mouse_filter = Control.MOUSE_FILTER_STOP
	spine.gui_input.connect(_on_spine_input.bind(book_index))
	return spine


func _on_spine_input(event: InputEvent, book_index: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		select_book(book_index)
		open_selected_book()


func select_book(book_index: int) -> void:
	if _books.is_empty():
		return
	_selected_book = wrapi(book_index, 0, _books.size())
	GameSound.play_sound("book_slide")
	for spine_index in _spine_row.get_child_count():
		var spine: BookSpine = _spine_row.get_child(spine_index)
		spine.selected = spine_index == _selected_book
		spine.queue_redraw()


func open_selected_book() -> void:
	GameSound.play_sound("book_open")
	_shelf_view.visible = false
	_book_view.visible = true
	show_book_page(0)


func show_book_page(page_index: int, spread := 0) -> void:
	var book: Dictionary = _books[_selected_book]
	if book.has("badges"):
		_open_page = 0
		_book_view.show_medal_spread(book["badges"], book["color"])
		_hint_label.text = ""
		set_key_hints([KeyHint.make(["Esc"], "voltar à estante", show_shelf)])
		return
	var reports: Array = book["reports"]
	_open_page = clampi(page_index, 0, reports.size() - 1)
	_spread_count = _book_view.show_report_spread(reports[_open_page], spread, book["color"])
	_open_spread = clampi(spread, 0, _spread_count - 1)
	var pages_text := "  ·  páginas %d e %d de %d" % [_open_spread * 2 + 1, _open_spread * 2 + 2, _spread_count * 2] if _spread_count > 1 else ""
	_hint_label.text = "%s  ·  descoberta %d de %d%s" % [book["name"], _open_page + 1, reports.size(), pages_text]
	set_key_hints([KeyHint.make(["←"], "voltar a página", turn_page.bind(-1)), KeyHint.make(["→"], "virar a página", turn_page.bind(1)),
		KeyHint.make(["Esc"], "voltar à estante", show_shelf)])


## Vira para a próxima (ou anterior) abertura; no fim de uma descoberta, passa para a outra.
func turn_page(direction: int) -> void:
	var book: Dictionary = _books[_selected_book]
	if not book.has("reports"):
		return
	var next_spread := _open_spread + direction
	if next_spread >= 0 and next_spread < _spread_count:
		GameSound.play_sound("book_flip")
		show_book_page(_open_page, next_spread)
		return
	var next_report := _open_page + direction
	if next_report >= 0 and next_report < book["reports"].size():
		GameSound.play_sound("book_flip")
		show_book_page(next_report, 0 if direction > 0 else 999)


## Tudo o que a estante mostra (nomes dos livros, títulos das descobertas e as medalhas); usado pelo teste da casa.
func list_visible_labels() -> PackedStringArray:
	var labels := PackedStringArray()
	for book in _books:
		labels.append(book["name"] if book.has("reports") else "Medalhas (%d de %d)" % [book["badges"].filter(func(badge): return badge.get("unlocked", false) == true).size(), book["badges"].size()])
		for report in book.get("reports", []):
			labels.append(report.get("missionTitle", "Descoberta"))
	return labels


func close_library() -> void:
	_book_view.clear_pages(Color.BLACK)
	_root.visible = false
	is_library_open = false
	library_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not is_library_open or not event is InputEventKey or not event.pressed:
		return
	var on_shelf := _open_page < 0
	if event.is_action_pressed("ui_cancel"):
		if on_shelf:
			close_library()
		else:
			show_shelf()
	elif event.is_action_pressed("move_left") or event.is_action_pressed("move_right"):
		var direction := -1 if event.is_action_pressed("move_left") else 1
		if on_shelf:
			select_book(_selected_book + direction)
		else:
			turn_page(direction)
	elif on_shelf and (event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")):
		open_selected_book()
	else:
		return
	get_viewport().set_input_as_handled()
