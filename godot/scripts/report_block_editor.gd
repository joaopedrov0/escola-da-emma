extends PanelContainer
## O relatório sendo escrito no livro aberto, como um documento: títulos e parágrafos são texto comum
## (Enter num título começa um parágrafo, Enter num parágrafo começa outro, Backspace num bloco vazio
## apaga o bloco). Desenhos, gravações e "acertei?" têm um "×". Os blocos correm pelas duas páginas
## na ordem e, quando não cabem, continuam nas páginas seguintes, como no livro da estante.

signal blocks_changed
## Mudou a abertura mostrada ou o número de aberturas.
signal spread_changed(spread: int, spread_count: int)
## Mudou o tipo do bloco em que ela está escrevendo ("heading", "text" ou "").
signal focused_type_changed(block_type: String)

const GameTheme = preload("res://scripts/game_theme.gd")
const ReportBlocks = preload("res://scripts/report_blocks.gd")
const BookSpread = preload("res://scripts/book_spread.gd")
const ReportBlockRows = preload("res://scripts/report_block_rows.gd")
const COVER_COLOR := Color("3b2f4f")
const ROW_GAP := 12.0
const HEADER_ESTIMATE := 86.0
## Depois de mudar as páginas, confere de novo com as alturas de verdade (no máximo estas vezes).
const SETTLE_PASSES := 3

var _pages: Array = []
var _rows: Array = []
var _header: Array = []
var _focused_row: Control = null
var _spread := 0
var _spread_count := 1
var _relayout_queued := false
var _settle_passes := 0


func _init() -> void:
	add_theme_stylebox_override("panel", BookSpread.build_cover_style(COVER_COLOR))
	_pages = BookSpread.fill_cover(self)
	_header = [BookSpread.page_label("", 28, GameTheme.WOOD), BookSpread.page_label("", 18, BookSpread.CAPTION_COLOR)]


## Título da missão e "escrito por" no alto da primeira página, como no livro da estante.
func set_header(title: String, byline: String) -> void:
	_header[0].text = title
	_header[1].text = byline


func set_blocks(blocks: Array) -> void:
	for row in _rows:
		if row.get_parent() != null:
			row.get_parent().remove_child(row)
		row.queue_free()
	_rows.clear()
	_focused_row = null
	_spread = 0
	_settle_passes = 0
	for block in blocks:
		add_block(block)
	_focused_row = null
	relayout()


## Põe um bloco depois daquele em que ela está (ou no fim) e devolve a linha criada.
func add_block(block: Dictionary) -> Control:
	var row := ReportBlockRows.build_row(block, self)
	var position := _rows.find(_focused_row) + 1 if _focused_row != null else _rows.size()
	_rows.insert(position, row)
	_focused_row = row
	blocks_changed.emit()
	queue_relayout()
	return row


func remove_row(row: Control) -> void:
	var position := _rows.find(row)
	if position < 0:
		return
	_rows.remove_at(position)
	if _focused_row == row:
		_focused_row = _rows[position - 1] if position > 0 else null
	if row.get_parent() != null:
		row.get_parent().remove_child(row)
	row.queue_free()
	blocks_changed.emit()
	queue_relayout()


## Troca o bloco de uma linha mantendo o lugar dela (o desenho que ela salvou de novo no Paint).
func replace_row(row: Control, block: Dictionary) -> Control:
	var position := _rows.find(row)
	if position < 0:
		return add_block(block)
	var new_row := ReportBlockRows.build_row(block, self)
	_rows[position] = new_row
	if _focused_row == row:
		_focused_row = new_row
	if row.get_parent() != null:
		row.get_parent().remove_child(row)
	row.queue_free()
	blocks_changed.emit()
	queue_relayout()
	return new_row


func row_before(row: Control) -> Control:
	var position := _rows.find(row)
	return _rows[position - 1] if position > 0 else null


func note_focus(row: Control) -> void:
	_focused_row = row
	focused_type_changed.emit(row.get_meta("block").get("type", ""))


func note_text_changed() -> void:
	blocks_changed.emit()
	queue_relayout()


func queue_relayout() -> void:
	_settle_passes = 0
	if not _relayout_queued:
		_relayout_queued = true
		relayout.call_deferred()


## Divide os blocos em páginas pela altura e mostra a abertura que tem o bloco em que ela está.
func relayout() -> void:
	_relayout_queued = false
	var pages := split_into_pages()
	_spread_count = maxi(1, ceili(pages.size() / 2.0))
	if _focused_row != null:
		for page_index in pages.size():
			if pages[page_index].has(_focused_row):
				_spread = page_index / 2
	_spread = clampi(_spread, 0, _spread_count - 1)
	for side in 2:
		var page_index := _spread * 2 + side
		var wanted: Array = (_header if page_index == 0 else []) + (pages[page_index] if page_index < pages.size() else [])
		show_on_page(_pages[side], wanted, page_index + 1)
	spread_changed.emit(_spread, _spread_count)
	if is_inside_tree() and _settle_passes < SETTLE_PASSES and not get_tree().process_frame.is_connected(settle):
		_settle_passes += 1
		get_tree().process_frame.connect(settle, CONNECT_ONE_SHOT)


## Um quadro depois, as linhas novas já têm altura de verdade; refaz as páginas se mudou algo.
func settle() -> void:
	var pages := split_into_pages()
	for side in 2:
		var page_index := _spread * 2 + side
		var expected: Array = pages[page_index] if page_index < pages.size() else []
		var shown: Array = _pages[side].get_children().filter(func(child): return _rows.has(child))
		if shown != expected:
			relayout()
			return


func split_into_pages() -> Array:
	var pages: Array = [[]]
	var used := header_height()
	for row in _rows:
		var height := row_height(row)
		if used + height > BookSpread.CONTENT_HEIGHT and not pages[-1].is_empty():
			pages.append([])
			used = 0.0
		pages[-1].append(row)
		used += height
	keep_headings_with_text(pages)
	return pages


## Um título no pé da página desce para a próxima, junto com o texto dele.
static func keep_headings_with_text(pages: Array) -> void:
	for page_index in pages.size() - 1:
		var page: Array = pages[page_index]
		if page.size() > 1 and page[-1].get_meta("block").get("type", "") == "heading":
			pages[page_index + 1].push_front(page.pop_back())


func header_height() -> float:
	if not _header[0].is_inside_tree():
		return HEADER_ESTIMATE
	return _header[0].get_combined_minimum_size().y + _header[1].get_combined_minimum_size().y + ROW_GAP * 2


## Altura real da linha se ela já está numa página; senão, a mesma conta do livro da estante.
func row_height(row: Control) -> float:
	if row.is_inside_tree() and row.size.x >= BookSpread.TEXT_WIDTH - 1.0:
		return row.get_combined_minimum_size().y + ROW_GAP
	return ReportBlocks.estimate_read_height(ReportBlockRows.read_block(row), BookSpread.TEXT_WIDTH) + ROW_GAP


## Deixa na página só os controles pedidos, na ordem, sem tirar quem já está nela (o cursor fica).
func show_on_page(page: VBoxContainer, wanted: Array, number: int) -> void:
	for child in page.get_children():
		if not wanted.has(child):
			page.remove_child(child)
			if not _rows.has(child) and not _header.has(child):
				child.queue_free()
	for position in wanted.size():
		var control: Control = wanted[position]
		if control.get_parent() != page:
			move_keeping_caret(control, page)
		page.move_child(control, position)
	BookSpread.add_page_number(page, number)


## Passa a linha para outra página; se ela estava escrevendo nela, o cursor volta para o mesmo lugar.
func move_keeping_caret(control: Control, page: VBoxContainer) -> void:
	var caret := ReportBlockRows.focused_caret(control)
	if control.get_parent() != null:
		control.get_parent().remove_child(control)
	page.add_child(control)
	if caret >= 0:
		ReportBlockRows.focus_row(control, caret)


func current_spread() -> int:
	return _spread


func show_spread(spread: int) -> void:
	_focused_row = null
	_spread = clampi(spread, 0, _spread_count - 1)
	relayout()


## Troca o bloco em que ela está entre título e parágrafo, mantendo o texto.
func set_focused_type(block_type: String) -> void:
	if _focused_row == null or not ReportBlockRows.is_text_row(_focused_row):
		return
	var block := ReportBlockRows.read_block(_focused_row)
	if block.get("type", "") == block_type:
		return
	block["type"] = block_type
	var old_row := _focused_row
	var new_row := add_block(block)
	remove_row(old_row)
	_focused_row = new_row
	relayout()
	ReportBlockRows.focus_row(new_row, -1)
	focused_type_changed.emit(block_type)


## Os blocos como o núcleo recebe: textos lidos dos campos, mídias em data URL.
func payload_blocks() -> Array:
	var blocks: Array = []
	for row in _rows:
		var block := ReportBlockRows.read_block(row)
		block.erase("hint")
		if block.get("type", "") in ["heading", "text"]:
			block["text"] = str(block.get("text", "")).strip_edges()
		blocks.append(block)
	return drop_unused_sections(blocks)


## Tira o que ficou vazio: parágrafos em branco, o "acertei?" sem resposta e os títulos sugeridos que
## ela não usou (título sem nada escrito embaixo até o próximo título), para o livro e o app dos pais
## não mostrarem títulos soltos.
static func drop_unused_sections(blocks: Array) -> Array:
	var kept: Array = blocks.filter(func(block): return not is_empty_block(block))
	var result: Array = []
	for index in kept.size():
		if kept[index].get("type", "") == "heading" and (index + 1 >= kept.size() or kept[index + 1].get("type", "") == "heading"):
			continue
		result.append(kept[index])
	return result


static func is_empty_block(block: Dictionary) -> bool:
	match block.get("type", ""):
		"text", "heading":
			return str(block.get("text", "")) == ""
		"result":
			return str(block.get("value", "")) == ""
	return false


## Tudo o que está na mesa, até o que está vazio e as dicas, para o rascunho voltar igual.
func draft_blocks() -> Array:
	return _rows.map(func(row): return ReportBlockRows.read_block(row))


## Se o relatório tem desenho, foto ou gravação.
func has_media() -> bool:
	return payload_blocks().any(func(block): return block.get("type", "") in ["image", "audio"])


## Se ela já escreveu algum parágrafo (os títulos sugeridos não contam).
func has_written_text() -> bool:
	return payload_blocks().any(func(block): return block.get("type", "") == "text" and str(block.get("text", "")) != "")


## Primeiro parágrafo, para o cursor já começar nele.
func focus_first_paragraph() -> void:
	for row in _rows:
		if row.get_meta("block").get("type", "") == "text":
			_focused_row = row
			relayout()
			ReportBlockRows.focus_row(row, -1)
			return

