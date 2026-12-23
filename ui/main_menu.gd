class_name MainMenu
extends Control
## Menú principal. Nada escucha en la red hasta pulsar "Crear partida".

const GAME_SCENE := "res://scenes/main.tscn"

@onready var _address: LineEdit = %Address
@onready var _port: SpinBox = %Port
@onready var _message: Label = %Message
@onready var _solo_button: Button = %SoloButton
@onready var _host_button: Button = %HostButton
@onready var _join_button: Button = %JoinButton


func _ready() -> void:
	SessionManager.end_session()
	ModalStack.request_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_port.min_value = NetworkManager.MIN_PORT
	_port.max_value = NetworkManager.MAX_PORT
	_port.value = NetworkManager.DEFAULT_PORT
	_message.text = SessionManager.end_message
	SessionManager.end_message = ""
	_solo_button.pressed.connect(play_solo)
	_host_button.pressed.connect(host)
	_join_button.pressed.connect(join)
	(%QuitButton as Button).pressed.connect(func() -> void: get_tree().quit())
	SessionManager.client_started.connect(_open_game)
	NetworkManager.join_failed.connect(_on_join_failed)
	_solo_button.grab_focus()


func play_solo() -> void:
	NetworkManager.leave()
	_open_game()


func host() -> void:
	var error := SessionManager.host_game(int(_port.value))
	if error == OK:
		_open_game()
	else:
		_message.text = "No se pudo abrir el puerto %d (%s)." % [int(_port.value), error_string(error)]


func join() -> void:
	var address := _address.text.strip_edges()
	if not address.is_valid_ip_address():
		_message.text = "Escribe una dirección IP válida, por ejemplo 192.168.1.20."
		return
	var error := SessionManager.join_game(address, int(_port.value))
	if error != OK:
		_message.text = "No se pudo iniciar la conexión (%s)." % error_string(error)
		return
	_message.text = "Conectando con %s…" % address
	_set_waiting(true)


func get_message() -> String:
	return _message.text


func _on_join_failed(message: String) -> void:
	_message.text = message
	_set_waiting(false)


func _set_waiting(waiting: bool) -> void:
	_join_button.disabled = waiting
	_host_button.disabled = waiting


func _open_game() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)
