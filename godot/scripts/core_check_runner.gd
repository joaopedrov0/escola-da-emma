extends RefCounted
## Teste automático do marco 1: abre o banco do núcleo em Rust numa pasta nova, lê, grava,
## espera a porta de sincronização e confere que o jogo continua rodando enquanto isso.
## Imprime uma linha "CORE CHECK" por etapa e devolve true se tudo passou.

const LISTENER_WAIT_SECONDS := 5.0
const FRAME_WINDOW_SECONDS := 1.5
const MIN_FRAMES_IN_WINDOW := 10

var _failures := 0


func run_core_check(host: Node) -> bool:
	if not ClassDB.class_exists("EscolaCore"):
		_report_step(false, "extensão carregada", "a classe EscolaCore não existe (a biblioteca Rust não carregou)")
		return false
	_report_step(true, "extensão carregada", "classe EscolaCore registrada")
	var core: Node = ClassDB.instantiate("EscolaCore")
	host.add_child(core)
	var data_dir := "user://core-check/%d" % Time.get_ticks_usec()
	var started := Time.get_ticks_msec()
	var open_error: String = core.open_store(data_dir)
	_report_step(open_error == "", "banco aberto", open_error if open_error != "" else "%d ms em %s" % [Time.get_ticks_msec() - started, ProjectSettings.globalize_path(data_dir)])
	if open_error != "":
		return false
	_check_school_state(core)
	await _check_listener_and_frames(core, host)
	var code: String = core.open_pairing()
	_report_step(code.length() == 6, "código de pareamento", code)
	core.sync_now()
	await host.get_tree().create_timer(0.3).timeout
	core.queue_free()
	await host.get_tree().process_frame
	_report_step(true, "núcleo fechado", "o tokio parou sem travar o jogo")
	return _failures == 0


func _check_school_state(core: Node) -> void:
	var state: Dictionary = JSON.parse_string(core.school_state_json())
	var missions: int = state.get("missions", []).size()
	_report_step(missions > 0, "estado da escola", "%d missões do seed" % missions)
	var before: int = state.get("questions", []).size()
	var write_error: String = core.create_question("Por que o céu é azul? (teste do marco 1)")
	var after: int = JSON.parse_string(core.school_state_json()).get("questions", []).size()
	_report_step(write_error == "" and after == before + 1, "gravação", "perguntas: %d → %d %s" % [before, after, write_error])


func _check_listener_and_frames(core: Node, host: Node) -> void:
	var tree := host.get_tree()
	var frames_before := Engine.get_process_frames()
	var deadline := Time.get_ticks_msec() + int(LISTENER_WAIT_SECONDS * 1000)
	var listener := ""
	while Time.get_ticks_msec() < deadline:
		listener = JSON.parse_string(core.sync_overview_json()).get("listener", "")
		if not listener.begins_with("abrindo"):
			break
		await tree.process_frame
	_report_step(not listener.begins_with("abrindo"), "porta de sincronização", listener)
	await tree.create_timer(FRAME_WINDOW_SECONDS).timeout
	var frames := Engine.get_process_frames() - frames_before
	_report_step(frames >= MIN_FRAMES_IN_WINDOW, "jogo sem travar", "%d quadros enquanto a sincronização roda" % frames)


func _report_step(passed: bool, step: String, detail: String) -> void:
	if not passed:
		_failures += 1
	print("CORE CHECK %s | %s | %s" % ["ok  " if passed else "FALHOU", step, detail])
