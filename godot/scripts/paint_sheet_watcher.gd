extends Node
## O caminho curto do Paint: abre o Paint já com uma folha em branco guardada na pasta do jogo e
## fica olhando o arquivo. Cada vez que ela salva no Paint, o desenho entra (ou se atualiza) no
## relatório sozinho, sem ela ter que procurar o arquivo.

## Ela salvou a folha no Paint: o desenho em data URL, pronto para o relatório.
signal drawing_saved(data_url: String)

const ReportMediaCapture = preload("res://scripts/report_media_capture.gd")
const CHECK_SECONDS := 1.0
const SHEET_SIZE := Vector2i(1000, 700)

var _file := ""
var _last_time := 0
var _changed := false
var _wait := 0.0


## Prepara a folha e abre o Paint. Devolve "" ou o aviso para ela.
func open_paint_sheet() -> String:
	if OS.get_name() != "Windows":
		return "O Paint só existe no Windows."
	var folder := SchoolCore.data_dir.path_join("desenhos")
	DirAccess.make_dir_recursive_absolute(folder)
	var file := folder.path_join("desenho-%d.png" % int(Time.get_unix_time_from_system()))
	var blank := Image.create_empty(SHEET_SIZE.x, SHEET_SIZE.y, false, Image.FORMAT_RGB8)
	blank.fill(Color.WHITE)
	if blank.save_png(file) != OK:
		return "Não consegui preparar a folha do Paint."
	if OS.create_process("mspaint.exe", [ProjectSettings.globalize_path(file)]) == -1:
		return "Não consegui abrir o Paint."
	watch_file(file)
	return ""


## Passa a olhar um arquivo (o teste da casa usa direto, sem o Paint).
func watch_file(file: String) -> void:
	_file = file
	_last_time = FileAccess.get_modified_time(file)
	_changed = false


func stop_watching() -> void:
	_file = ""


func _process(delta: float) -> void:
	if _file == "":
		return
	_wait += delta
	if _wait < CHECK_SECONDS:
		return
	_wait = 0.0
	if _changed:
		_changed = false
		var attached := ReportMediaCapture.read_image_file_as_data_url(_file)
		if attached.has("data_url"):
			drawing_saved.emit(attached["data_url"])
		return
	var modified := FileAccess.get_modified_time(_file)
	if modified != _last_time:
		_last_time = modified
		_changed = true
