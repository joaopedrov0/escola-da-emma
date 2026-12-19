extends RefCounted
## Mídias do relatório no formato que o núcleo aceita (data URL base64, igual ao app):
## imagem escolhida num arquivo (desenho salvo no Paint ou foto) e voz gravada em WAV.

const IMAGE_MIME_BY_EXTENSION := {"png": "image/png", "jpg": "image/jpeg", "jpeg": "image/jpeg", "webp": "image/webp"}
const IMAGE_FILE_FILTERS := ["*.png, *.jpg, *.jpeg, *.webp ; Imagens"]
const MAX_MEDIA_BYTES := 25 * 1024 * 1024
const VOICE_TEMP_FILE := "user://gravacao-relatorio.wav"


## Lê uma imagem do disco e devolve `{"data_url": ...}` ou `{"error": ...}`.
static func read_image_file_as_data_url(file_path: String) -> Dictionary:
	var mime: String = IMAGE_MIME_BY_EXTENSION.get(file_path.get_extension().to_lower(), "")
	if mime == "":
		return {"error": "Escolha uma imagem PNG, JPG ou WebP."}
	var bytes := FileAccess.get_file_as_bytes(file_path)
	if bytes.is_empty():
		return {"error": "Não consegui abrir a imagem."}
	return build_media_data_url(mime, bytes)


static func build_media_data_url(mime: String, bytes: PackedByteArray) -> Dictionary:
	if bytes.size() > MAX_MEDIA_BYTES:
		return {"error": "O arquivo passa de 25 MB."}
	return {"data_url": "data:%s;base64,%s" % [mime, Marshalls.raw_to_base64(bytes)]}


## Converte a gravação do microfone num WAV em data URL (o núcleo aceita `audio/wav`).
static func voice_recording_as_data_url(recording: AudioStreamWAV) -> Dictionary:
	if recording == null or recording.data.is_empty():
		return {"error": "A gravação ficou vazia."}
	var save_error := recording.save_to_wav(VOICE_TEMP_FILE)
	if save_error != OK:
		return {"error": "Não consegui salvar a gravação (%s)." % error_string(save_error)}
	var bytes := FileAccess.get_file_as_bytes(VOICE_TEMP_FILE)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(VOICE_TEMP_FILE))
	return build_media_data_url("audio/wav", bytes)


## Abre o Paint do Windows, como o app faz: a aluna desenha, salva e depois escolhe o arquivo.
static func open_windows_paint() -> String:
	if OS.get_name() != "Windows":
		return "O Paint só existe no Windows."
	if OS.create_process("mspaint.exe", []) == -1:
		return "Não consegui abrir o Paint."
	return ""
