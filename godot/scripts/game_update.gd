extends Node
## Atualização do jogo pelo release do GitHub. Ao abrir, lê `jogo-latest.json` do último release
## estável; se a versão for mais nova, avisa. Num clique baixa o .zip, confere a assinatura no núcleo
## (a mesma chave do app dos pais), troca os arquivos da pasta do jogo e abre a versão nova.
## Sem internet ou com qualquer erro, nada é trocado e o jogo segue como está. Os dados ficam em
## `user://` (%APPDATA%\EscolaDaEmma), fora da pasta do jogo, e não são tocados.

signal update_available(info: Dictionary)
signal download_progress(fraction: float)
signal update_failed(message: String)
signal update_installed

const MANIFEST_URL := "https://github.com/joaopedrov0/escola-da-emma/releases/latest/download/jogo-latest.json"
const DOWNLOAD_PREFIX := "https://github.com/joaopedrov0/escola-da-emma/releases/download/"
const WORK_DIR := "user://atualizacao"
## Arquivos que o .zip do release precisa ter para a troca valer.
const REQUIRED_FILES := ["EscolaDaEmma.exe", "escola_godot.dll"]
const BACKUP_SUFFIX := ".old"
const CHECK_TIMEOUT_SECONDS := 10.0
const DOWNLOAD_TIMEOUT_SECONDS := 900.0
const MAX_DOWNLOAD_BYTES := 300 * 1024 * 1024
const FAILED_DOWNLOAD := "Não deu para baixar a versão nova agora. O jogo continua igual; tente de novo mais tarde."

var available := {}
var is_downloading := false
var _request: HTTPRequest


func _ready() -> void:
	_request = HTTPRequest.new()
	_request.max_redirects = 8
	add_child(_request)
	if can_self_update():
		remove_previous_update_files()


## Só o jogo exportado para Windows se atualiza. Na biblioteca de debug, os testes podem apontar
## para um release falso com as variáveis `ESCOLA_UPDATE_*` (o jogo exportado ignora todas).
func can_self_update() -> bool:
	var user_args := OS.get_cmdline_user_args()
	if "--core-check" in user_args or "--house-check" in user_args:
		return false
	if test_setting("ESCOLA_UPDATE_MANIFEST_URL") != "":
		return true
	return OS.get_name() == "Windows" and not OS.has_feature("editor")


static func test_setting(variable: String) -> String:
	return OS.get_environment(variable) if OS.is_debug_build() else ""


func manifest_url() -> String:
	var test_url := test_setting("ESCOLA_UPDATE_MANIFEST_URL")
	return test_url if test_url != "" else MANIFEST_URL


func download_prefix() -> String:
	var test_url := test_setting("ESCOLA_UPDATE_MANIFEST_URL")
	return test_url.get_base_dir() + "/" if test_url != "" else DOWNLOAD_PREFIX


func install_dir() -> String:
	var test_dir := test_setting("ESCOLA_UPDATE_INSTALL_DIR")
	return test_dir if test_dir != "" else OS.get_executable_path().get_base_dir()


## Pergunta ao GitHub, sem incomodar: qualquer falha só deixa de mostrar o aviso.
func check_for_update() -> void:
	if not can_self_update() or not SchoolCore.is_core_open() or is_downloading:
		return
	_request.timeout = CHECK_TIMEOUT_SECONDS
	_request.download_file = ""
	if _request.request(manifest_url()) != OK:
		return
	var answer: Array = await _request.request_completed
	if answer[0] != HTTPRequest.RESULT_SUCCESS or answer[1] != 200:
		return
	var info = JSON.parse_string(answer[3].get_string_from_utf8())
	if info is Dictionary and is_valid_update_info(info):
		available = info
		update_available.emit(info)


func is_valid_update_info(info: Dictionary) -> bool:
	var url := str(info.get("url", ""))
	return (SchoolCore.core.is_newer_game_version(str(info.get("version", ""))) and url.begins_with(download_prefix())
		and url.ends_with(".zip") and not url.contains("..") and str(info.get("signature", "")) != "")


## Baixa, confere e instala. Termina abrindo a versão nova (e fechando esta) ou com `update_failed`.
func start_update() -> void:
	if available.is_empty() or is_downloading:
		return
	is_downloading = true
	DirAccess.make_dir_recursive_absolute(WORK_DIR)
	var zip_path := WORK_DIR.path_join("jogo.zip")
	DirAccess.remove_absolute(zip_path)
	_request.timeout = DOWNLOAD_TIMEOUT_SECONDS
	_request.body_size_limit = MAX_DOWNLOAD_BYTES
	_request.download_file = zip_path
	if _request.request(str(available["url"])) != OK:
		fail_update(FAILED_DOWNLOAD)
		return
	var answer: Array = await _request.request_completed
	is_downloading = false
	if answer[0] != HTTPRequest.RESULT_SUCCESS or answer[1] != 200:
		fail_update(FAILED_DOWNLOAD)
		return
	var problem := install_downloaded_zip(zip_path)
	if problem != "":
		fail_update(problem)
		return
	update_installed.emit()
	if test_setting("ESCOLA_UPDATE_NO_RESTART") == "":
		OS.create_process(OS.get_executable_path(), [])
		get_tree().quit()


func _process(_delta: float) -> void:
	if is_downloading and _request.get_body_size() > 0:
		download_progress.emit(float(_request.get_downloaded_bytes()) / _request.get_body_size())


func fail_update(message: String) -> void:
	is_downloading = false
	remove_work_dir()
	update_failed.emit(message)


## Assinatura, extração e troca. Devolve "" ou o motivo (e então nada foi trocado).
func install_downloaded_zip(zip_path: String) -> String:
	var signature_error: String = SchoolCore.core.verify_game_update(zip_path, Marshalls.base64_to_utf8(str(available["signature"])))
	if signature_error != "":
		return "A versão nova não passou na conferência de segurança e não foi instalada."
	var staged_dir := WORK_DIR.path_join("novo")
	if not extract_zip(zip_path, staged_dir):
		return "O arquivo da versão nova veio estragado. O jogo continua igual."
	if not replace_install_files(ProjectSettings.globalize_path(staged_dir), install_dir()):
		return "Não deu para trocar os arquivos do jogo nesta pasta. Baixe o .zip novo pelo GitHub."
	return ""


static func extract_zip(zip_path: String, staged_dir: String) -> bool:
	var reader := ZIPReader.new()
	if reader.open(zip_path) != OK:
		return false
	DirAccess.make_dir_recursive_absolute(staged_dir)
	for entry in reader.get_files():
		if entry.contains("..") or entry.begins_with("/") or entry.contains(":") or entry.ends_with("/") or entry.contains("/"):
			continue
		var file := FileAccess.open(staged_dir.path_join(entry), FileAccess.WRITE)
		if file == null:
			return false
		file.store_buffer(reader.read_file(entry))
		file.close()
	reader.close()
	return REQUIRED_FILES.all(func(required): return FileAccess.file_exists(staged_dir.path_join(required)))


## Cada arquivo velho vira `.old` (o Windows deixa renomear o .exe aberto, não sobrescrever) e o novo
## entra no lugar. Se um falhar, os anteriores voltam como estavam.
static func replace_install_files(staged_dir: String, target_dir: String) -> bool:
	var replaced: Array = []
	for file_name in DirAccess.get_files_at(staged_dir):
		var target := target_dir.path_join(file_name)
		DirAccess.remove_absolute(target + BACKUP_SUFFIX)
		var moved := not FileAccess.file_exists(target) or DirAccess.rename_absolute(target, target + BACKUP_SUFFIX) == OK
		if not moved or DirAccess.copy_absolute(staged_dir.path_join(file_name), target) != OK:
			undo_replaced_files(replaced + ([target] if moved else []))
			return false
		replaced.append(target)
	return true


static func undo_replaced_files(targets: Array) -> void:
	for target in targets:
		DirAccess.remove_absolute(target)
		if FileAccess.file_exists(target + BACKUP_SUFFIX):
			DirAccess.rename_absolute(target + BACKUP_SUFFIX, target)


## Na abertura seguinte, apaga os `.old` da troca e o .zip baixado.
func remove_previous_update_files() -> void:
	for file_name in DirAccess.get_files_at(install_dir()):
		if file_name.ends_with(BACKUP_SUFFIX):
			DirAccess.remove_absolute(install_dir().path_join(file_name))
	remove_work_dir()


static func remove_work_dir() -> void:
	var staged_dir := WORK_DIR.path_join("novo")
	for file_name in DirAccess.get_files_at(staged_dir):
		DirAccess.remove_absolute(staged_dir.path_join(file_name))
	DirAccess.remove_absolute(staged_dir)
	DirAccess.remove_absolute(WORK_DIR.path_join("jogo.zip"))
	DirAccess.remove_absolute(WORK_DIR)
