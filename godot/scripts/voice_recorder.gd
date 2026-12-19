extends Node
## Gravador de voz do relatório: microfone → barramento mudo com `AudioEffectRecord` (sem eco na
## caixa de som). Para sozinho em `MAX_RECORDING_SECONDS`. Precisa de `audio/driver/enable_input`.

signal recording_stopped(recording: AudioStreamWAV)

const RECORDING_BUS_NAME := "GravacaoVoz"
const MAX_RECORDING_SECONDS := 60.0

var is_recording := false

var _record_effect: AudioEffectRecord
var _microphone_player: AudioStreamPlayer
var _recording_started_ms := 0


func _ready() -> void:
	_record_effect = ensure_recording_bus()
	_microphone_player = AudioStreamPlayer.new()
	_microphone_player.stream = AudioStreamMicrophone.new()
	_microphone_player.bus = RECORDING_BUS_NAME
	add_child(_microphone_player)


func ensure_recording_bus() -> AudioEffectRecord:
	var bus_index := AudioServer.get_bus_index(RECORDING_BUS_NAME)
	if bus_index == -1:
		bus_index = AudioServer.bus_count
		AudioServer.add_bus(bus_index)
		AudioServer.set_bus_name(bus_index, RECORDING_BUS_NAME)
		AudioServer.set_bus_mute(bus_index, true)
		AudioServer.add_bus_effect(bus_index, AudioEffectRecord.new())
	return AudioServer.get_bus_effect(bus_index, 0)


func start_voice_recording() -> void:
	_microphone_player.play()
	_record_effect.set_recording_active(true)
	_recording_started_ms = Time.get_ticks_msec()
	is_recording = true


func stop_voice_recording() -> void:
	if not is_recording:
		return
	_record_effect.set_recording_active(false)
	_microphone_player.stop()
	is_recording = false
	recording_stopped.emit(_record_effect.get_recording())


func recorded_seconds() -> float:
	return (Time.get_ticks_msec() - _recording_started_ms) / 1000.0 if is_recording else 0.0


func _process(_delta: float) -> void:
	if is_recording and recorded_seconds() >= MAX_RECORDING_SECONDS:
		stop_voice_recording()
