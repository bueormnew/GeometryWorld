## Gestor de red para Geometry World (Godot 4).
## Conecta el videojuego con la API REST y la base de datos MySQL de forma 100% segura y portable.
## Gestiona la unión a salas con código de profesor, carga de preguntas dinámicas y reporte de progreso de estudiantes.
extends Node

# --- Signals ---

signal sala_joined(sala_data: Dictionary)
signal sala_join_failed(error_message: String)
signal sala_exited
signal progress_saved(success: bool, result_id: int)

# --- Constants & URLs ---

const CONFIG_PATH: String = "res://server_config.json"
const DEFAULT_LOCAL_API_URL: String = "http://127.0.0.1:8000/api"
const DEFAULT_REMOTE_API_URL: String = "http://145.79.2.196:8000/api"

# --- Public State ---

## Indica si el jugador está jugando actualmente en modo sala (con preguntas del profesor).
var is_in_sala: bool = false

## Código de la sala activa (ej. 'GEO101').
var current_sala_code: String = ""

## Nombre del estudiante ingresado al unirse a la sala.
var current_student_name: String = ""

## Datos completos de la sala actual (nombre, profesor, descripción, etc.).
var current_sala_data: Dictionary = {}

## Metadatos personalizados por nivel cargados de la base de datos.
var custom_levels_meta: Dictionary = {}

## Lista de IDs de niveles activos para la sala actual.
var active_level_ids: Array[String] = []

## URL base actual de la API.
var api_base_url: String = DEFAULT_LOCAL_API_URL

# --- Private Variables ---

var _http_request_sala: HTTPRequest
var _http_request_result: HTTPRequest
var _is_requesting: bool = false
var _local_server_pid: int = -1
var _auto_start_local_server: bool = true
var _retry_attempted: bool = false


# --- Lifecycle ---

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_config()
	_setup_http_nodes()
	if _auto_start_local_server and (api_base_url.contains("127.0.0.1") or api_base_url.contains("localhost")):
		_ensure_local_server_running()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if _local_server_pid > 0:
			OS.kill(_local_server_pid)
			_local_server_pid = -1


# --- Public Functions ---

## Se une a una sala utilizando el código del profesor y el nombre del estudiante.
func join_sala(code: String, student_name: String) -> void:
	var clean_code := code.strip_edges().to_upper()
	var clean_name := student_name.strip_edges()

	if clean_code == "":
		sala_join_failed.emit("Por favor ingresa un código de sala.")
		return

	if clean_name == "":
		sala_join_failed.emit("Por favor ingresa tu nombre de estudiante.")
		return

	if _is_requesting:
		sala_join_failed.emit("Ya hay una petición en curso. Por favor espera.")
		return

	_is_requesting = true
	current_student_name = clean_name
	current_sala_code = clean_code

	# Si es local y el servidor no está corriendo, iniciarlo de inmediato
	if _auto_start_local_server and (api_base_url.contains("127.0.0.1") or api_base_url.contains("localhost")):
		_ensure_local_server_running()

	# Hacer la petición HTTP GET
	var url := "%s/sala/?codigo=%s" % [api_base_url, clean_code.uri_encode()]
	var err := _http_request_sala.request(url)
	if err != OK:
		_is_requesting = false
		sala_join_failed.emit("Error interno de red al iniciar la petición (%d)." % err)


## Sale de la sala actual y restaura el juego a su estado offline por defecto.
func exit_sala() -> void:
	if not is_in_sala:
		return


	is_in_sala = false
	current_sala_code = ""
	current_student_name = ""
	current_sala_data = {}
	custom_levels_meta = {}
	active_level_ids.clear()

	# Restaurar preguntas originales del juego
	var qm = _get_question_manager()
	if qm and qm.has_method("restore_default_questions"):
		qm.restore_default_questions()

	# Restaurar niveles originales del juego
	var lm = _get_level_manager()
	if lm and lm.has_method("restore_default_levels"):
		lm.restore_default_levels()

	sala_exited.emit()


## Envía el progreso del estudiante al completar un nivel en modo sala.
func send_level_progress(level_id: String, score_data: Dictionary) -> void:
	if not is_in_sala or current_sala_code == "":
		return

	var payload: Dictionary = {
		"codigo": current_sala_code,
		"estudiante_nombre": current_student_name,
		"nivel_id": level_id,
		"correct_answers": score_data.get("correct_answers", 0),
		"total_questions": score_data.get("total_questions", 0),
		"star_rating": score_data.get("star_rating", 0),
		"best_score": score_data.get("best_score", 0),
		"completado": 1
	}

	var json_str := JSON.stringify(payload)
	var headers := PackedStringArray(["Content-Type: application/json; charset=utf-8"])
	var url := "%s/resultado/" % api_base_url

	var err := _http_request_result.request(url, headers, HTTPClient.METHOD_POST, json_str)
	if err != OK:
		push_warning("NetworkManager: Failed to send progress request (%d)" % err)


## Retorna el título personalizado para un nivel si existe, o el nombre por defecto.
func get_level_title(level_id: String, default_title: String) -> String:
	if is_in_sala and custom_levels_meta.has(level_id):
		var custom_title: String = custom_levels_meta[level_id].get("title", "")
		if custom_title != "":
			return custom_title
	return default_title


## Retorna la descripción personalizada para un nivel si existe, o la por defecto.
func get_level_description(level_id: String, default_desc: String) -> String:
	if is_in_sala and custom_levels_meta.has(level_id):
		var custom_desc: String = custom_levels_meta[level_id].get("description", "")
		if custom_desc != "":
			return custom_desc
	return default_desc


# --- Private Functions ---

func _setup_http_nodes() -> void:
	_http_request_sala = HTTPRequest.new()
	_http_request_sala.name = "HTTPRequestSala"
	_http_request_sala.timeout = 8.0
	add_child(_http_request_sala)
	_http_request_sala.request_completed.connect(_on_sala_request_completed)

	_http_request_result = HTTPRequest.new()
	_http_request_result.name = "HTTPRequestResult"
	_http_request_result.timeout = 8.0
	add_child(_http_request_result)
	_http_request_result.request_completed.connect(_on_result_request_completed)


func _load_config() -> void:
	# En proyectos exportados (OS.has_feature("standalone")), se prioriza la conexión remota
	# para que los jugadores jueguen sin depender de tener Python local instalado.
	var is_standalone := OS.has_feature("standalone")
	
	if FileAccess.file_exists(CONFIG_PATH):
		var file := FileAccess.open(CONFIG_PATH, FileAccess.READ)
		if file:
			var text := file.get_as_text()
			var json := JSON.new()
			if json.parse(text) == OK and json.data is Dictionary:
				var cfg: Dictionary = json.data
				if is_standalone:
					api_base_url = cfg.get("remote_api_url", cfg.get("api_url", DEFAULT_REMOTE_API_URL))
					_auto_start_local_server = false
				else:
					api_base_url = cfg.get("api_url", DEFAULT_LOCAL_API_URL)
					_auto_start_local_server = cfg.get("auto_start_local_server", true)
				return

	if is_standalone:
		api_base_url = DEFAULT_REMOTE_API_URL
		_auto_start_local_server = false
	else:
		api_base_url = DEFAULT_LOCAL_API_URL
		_auto_start_local_server = true


func _ensure_local_server_running() -> void:
	if not _is_port_open("127.0.0.1", 8000):
		_start_local_server()


func _is_port_open(host: String, port: int) -> bool:
	var tcp := StreamPeerTCP.new()
	var err := tcp.connect_to_host(host, port)
	if err == OK:
		var elapsed := 0.0
		while elapsed < 0.3:
			tcp.poll()
			var status := tcp.get_status()
			if status == StreamPeerTCP.STATUS_CONNECTED:
				tcp.disconnect_from_host()
				return true
			elif status == StreamPeerTCP.STATUS_ERROR:
				break
			OS.delay_msec(10)
			elapsed += 0.01
	return false


func _start_local_server() -> void:
	var server_script := ProjectSettings.globalize_path("res://server/api_server.py")
	var pid := OS.create_process("python", [server_script, "--port", "8000"])
	if pid <= 0:
		pid = OS.create_process("py", [server_script, "--port", "8000"])
	if pid > 0:
		_local_server_pid = pid
		print("NetworkManager: Servidor API local iniciado automáticamente (PID: %d)" % pid)


func _on_sala_request_completed(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_is_requesting = false

	if response_code == 0:
		# Si falló la primera vez y estamos en local, intentar auto-iniciar y reintentar 1 vez
		if not _retry_attempted and _auto_start_local_server and (api_base_url.contains("127.0.0.1") or api_base_url.contains("localhost")):
			_retry_attempted = true
			_start_local_server()
			await get_tree().create_timer(1.2).timeout
			join_sala(current_sala_code, current_student_name)
			return

		_retry_attempted = false
		sala_join_failed.emit("No se pudo conectar con el servidor API. Verifica la conexión a internet o que el servidor esté activo.")
		return

	_retry_attempted = false

	if response_code != 200:
		var err_msg := "Error en el servidor (%d)." % response_code
		var body_str := body.get_string_from_utf8()
		var json := JSON.new()
		if json.parse(body_str) == OK and json.data is Dictionary:
			err_msg = json.data.get("error", err_msg)
		sala_join_failed.emit(err_msg)
		return

	var body_text := body.get_string_from_utf8()
	var json := JSON.new()
	var parse_err := json.parse(body_text)
	if parse_err != OK or not json.data is Dictionary:
		sala_join_failed.emit("Respuesta inválida recibida del servidor.")
		return

	var data: Dictionary = json.data
	if not data.get("success", false):
		var error_str: String = data.get("error", "No se pudo acceder a la sala.")
		sala_join_failed.emit(error_str)
		return

	# Procesar datos exitosos de la sala
	_apply_sala_data(data)



func _apply_sala_data(data: Dictionary) -> void:
	is_in_sala = true
	current_sala_data = data.get("sala", {})
	current_sala_code = current_sala_data.get("codigo", "")
	custom_levels_meta = data.get("levels", {})

	var questions_dict: Dictionary = data.get("questions", {})

	# 1. Cargar y adaptar preguntas en QuestionManager
	var qm = _get_question_manager()
	var total_q_count := 0
	if qm and qm.has_method("load_sala_questions"):
		total_q_count = qm.load_sala_questions(questions_dict)

	# 2. Configurar niveles habilitados según la regla pedagógica:
	# Si sube 8 preguntas -> 4 niveles. Si sube 20 -> 5 niveles con preguntas al azar.
	var lm = _get_level_manager()
	if lm and lm.has_method("configure_sala_levels"):
		active_level_ids = lm.configure_sala_levels(questions_dict, total_q_count)

	sala_joined.emit(current_sala_data)


func _on_result_request_completed(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var success := (response_code == 200)
	var res_id := -1
	if success:
		var body_text := body.get_string_from_utf8()
		var json := JSON.new()
		if json.parse(body_text) == OK and json.data is Dictionary:
			res_id = int(json.data.get("resultado_id", -1))
	progress_saved.emit(success, res_id)


func _get_question_manager() -> Node:
	if has_node("/root/QuestionManager"):
		return get_node("/root/QuestionManager")
	return null


func _get_level_manager() -> Node:
	if has_node("/root/LevelManager"):
		return get_node("/root/LevelManager")
	return null
