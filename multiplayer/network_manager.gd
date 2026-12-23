extends Node
## Transporte ENet y saludo inicial. Nada se abre hasta llamar a host_game() o join_game().
## El saludo se hace en la autenticación de SceneMultiplayer: un par rechazado nunca llega a enviar RPC.

signal parasite_connected(peer_id: int)
signal parasite_disconnected(peer_id: int)
signal joined
signal join_failed(message: String)
signal host_lost(message: String)

enum Mode { OFFLINE, HOST, CLIENT }

const PROTOCOL_VERSION := 1
const DEFAULT_PORT := 24560
const MIN_PORT := 1024
const MAX_PORT := 65535
const HELLO := "parasite-puzle"
const ACCEPTED := "ok"
const MAX_HELLO_BYTES := 64
const MAX_REASON_BYTES := 256
## Hay hueco de sobra para conectar y recibir el motivo del rechazo.
const MAX_CONNECTIONS := 4
const AUTH_SECONDS := 5.0
const JOIN_SECONDS := 8.0
const REJECT_LINGER_SECONDS := 0.5
const PEER_TIMEOUT_MIN_MS := 10000
const PEER_TIMEOUT_MAX_MS := 20000

## Interfaz en la que escucha el anfitrión. Las pruebas usan 127.0.0.1.
var bind_address := "*"
var mode := Mode.OFFLINE
var port := 0
## Par que ocupa la plaza de parásito; 0 si está libre.
var parasite_peer := 0

var _join_left := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_fail_join.bind("No se pudo conectar con el anfitrión."))
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	_scene_multiplayer().peer_authenticating.connect(_on_peer_authenticating)
	_scene_multiplayer().peer_authentication_failed.connect(_on_authentication_failed)


func _process(delta: float) -> void:
	if _join_left <= 0.0:
		return
	_join_left -= delta
	if _join_left <= 0.0:
		_fail_join("El anfitrión no responde.")


func _exit_tree() -> void:
	leave()


func is_online() -> bool:
	return mode != Mode.OFFLINE


func is_host() -> bool:
	return mode == Mode.HOST


func is_client() -> bool:
	return mode == Mode.CLIENT


func host_game(at_port: int = DEFAULT_PORT) -> Error:
	if is_online():
		return ERR_ALREADY_IN_USE
	if not is_valid_port(at_port):
		return ERR_INVALID_PARAMETER
	var peer := ENetMultiplayerPeer.new()
	peer.set_bind_ip(bind_address)
	var error := peer.create_server(at_port, MAX_CONNECTIONS)
	if error == OK:
		port = at_port
		_start(peer, Mode.HOST)
	return error


## Solo direcciones IP: no se resuelven nombres.
func join_game(address: String, at_port: int = DEFAULT_PORT) -> Error:
	if is_online():
		return ERR_ALREADY_IN_USE
	if not address.is_valid_ip_address() or not is_valid_port(at_port):
		return ERR_INVALID_PARAMETER
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address, at_port)
	if error == OK:
		port = at_port
		_start(peer, Mode.CLIENT)
		_join_left = JOIN_SECONDS
	return error


func leave() -> void:
	if not is_online():
		return
	mode = Mode.OFFLINE
	parasite_peer = 0
	_join_left = 0.0
	var peer := multiplayer.multiplayer_peer
	_scene_multiplayer().auth_callback = Callable()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	if peer != null:
		peer.close()


static func is_valid_port(value: int) -> bool:
	return value >= MIN_PORT and value <= MAX_PORT


static func make_hello(version: int = PROTOCOL_VERSION) -> PackedByteArray:
	return ("%s|%d" % [HELLO, version]).to_utf8_buffer()


## Motivo del rechazo, o vacío si el saludo es válido.
static func check_hello(data: PackedByteArray, seat_taken: bool) -> String:
	if data.size() > MAX_HELLO_BYTES:
		return "Saludo no válido."
	var parts := data.get_string_from_ascii().split("|")
	if parts.size() != 2 or parts[0] != HELLO or not parts[1].is_valid_int():
		return "Saludo no válido."
	if parts[1].to_int() != PROTOCOL_VERSION:
		return "Versión distinta: el anfitrión usa la %d y tú la %d." \
				% [PROTOCOL_VERSION, parts[1].to_int()]
	return "La partida ya está completa." if seat_taken else ""


func _start(peer: ENetMultiplayerPeer, new_mode: Mode) -> void:
	mode = new_mode
	var api := _scene_multiplayer()
	api.server_relay = false
	api.allow_object_decoding = false
	api.auth_timeout = AUTH_SECONDS
	api.auth_callback = _on_auth_received
	api.multiplayer_peer = peer


func _on_peer_authenticating(id: int) -> void:
	if is_client():
		_scene_multiplayer().send_auth(id, make_hello())


func _on_auth_received(id: int, data: PackedByteArray) -> void:
	if is_client():
		_read_answer(id, data)
	elif is_host():
		_answer(id, data)


func _answer(id: int, data: PackedByteArray) -> void:
	if id == parasite_peer:
		return
	var api := _scene_multiplayer()
	var reason := check_hello(data, parasite_peer != 0)
	if reason.is_empty():
		parasite_peer = id
		api.send_auth(id, ACCEPTED.to_utf8_buffer())
		api.complete_auth(id)
		return
	api.send_auth(id, reason.to_utf8_buffer())
	var peer := api.multiplayer_peer
	await get_tree().create_timer(REJECT_LINGER_SECONDS).timeout
	if api.multiplayer_peer == peer and api.get_authenticating_peers().has(id):
		api.disconnect_peer(id)


func _read_answer(id: int, data: PackedByteArray) -> void:
	var text := data.slice(0, MAX_REASON_BYTES).get_string_from_utf8()
	if text == ACCEPTED:
		_scene_multiplayer().complete_auth(id)
	else:
		# Diferido: no se puede cerrar la conexión mientras se procesan sus paquetes.
		_fail_join.call_deferred(text)


func _on_authentication_failed(id: int) -> void:
	if is_host() and id == parasite_peer:
		parasite_peer = 0
	elif is_client():
		_fail_join.call_deferred("El anfitrión rechazó la conexión.")


func _on_peer_connected(id: int) -> void:
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet != null and enet.get_peer(id) != null:
		enet.get_peer(id).set_timeout(0, PEER_TIMEOUT_MIN_MS, PEER_TIMEOUT_MAX_MS)
	if is_host() and id == parasite_peer:
		parasite_connected.emit(id)


func _on_peer_disconnected(id: int) -> void:
	if is_host() and id == parasite_peer:
		parasite_peer = 0
		parasite_disconnected.emit(id)


func _on_connected_to_server() -> void:
	_join_left = 0.0
	joined.emit()


func _fail_join(message: String) -> void:
	if not is_client():
		return
	leave()
	join_failed.emit(message)


func _on_server_disconnected() -> void:
	if is_client():
		_lose_host.call_deferred()


func _lose_host() -> void:
	if is_client():
		leave()
		host_lost.emit("Se perdió la conexión con el anfitrión.")


func _scene_multiplayer() -> SceneMultiplayer:
	return multiplayer as SceneMultiplayer
