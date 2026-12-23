extends Node
## Partida online: quién es quién y qué puede hacer el jugador parásito. El anfitrión es el científico.
## En el anfitrión valida y ejecuta; en el cliente solo deja los sistemas en modo reflejo.

signal client_started
## La partida online terminó sin que el jugador local lo pidiera.
signal ended(message: String)
signal parasite_presence_changed(present: bool)

enum Role { SOLO, HOST, CLIENT }

const SAVE_PATH := "user://online_savegame.json"
const AUTOSAVE_PATH := "user://online_autosave.json"
const PARASITE_ACTIONS: Array[StringName] = [Ids.ACTION_OPEN, Ids.ACTION_BYPASS]
## Distancia máxima al centro de la puerta para abrirla o seguir forzándola.
const DOOR_REACH := 3.5
const MAX_BODY_SPEED := 7.0
const BODY_SLACK := 1.5
const MAX_SILENCE := 5.0

var role := Role.SOLO
## Caza en curso: simulada en el anfitrión y copiada en el cliente.
var hunt := DreamHunt.new()
## Aviso pendiente para el menú principal.
var end_message := ""

var _pilot: ParasitePilot
var _body := {}
var _body_silence := 0.0


func _ready() -> void:
	NetworkManager.joined.connect(_begin_client)
	NetworkManager.host_lost.connect(_on_host_lost)
	NetworkManager.parasite_disconnected.connect(func(_id: int) -> void: detach_parasite())
	EventBus.host_change_started.connect(_on_host_change_started)
	EventBus.host_changed.connect(func(_host: StringName, _reason: StringName) -> void: _begin_phase())
	EventBus.state_restored.connect(_begin_phase)


func _process(delta: float) -> void:
	advance(delta)


func is_online() -> bool:
	return role != Role.SOLO


func is_host() -> bool:
	return role == Role.HOST


func is_client() -> bool:
	return role == Role.CLIENT


func get_local_actor() -> StringName:
	return Ids.PARASITE if is_client() else Ids.SCIENTIST


## En el anfitrión: hay un jugador conduciendo al parásito en lugar de la IA.
func has_parasite_player() -> bool:
	return _pilot != null


func host_game(port: int) -> Error:
	end_session()
	var error := NetworkManager.host_game(port)
	if error == OK:
		role = Role.HOST
	return error


## Si devuelve OK, el resultado llega con client_started o NetworkManager.join_failed.
func join_game(address: String, port: int) -> Error:
	end_session()
	return NetworkManager.join_game(address, port)


## Cierra la conexión y devuelve todos los sistemas al modo individual.
func end_session() -> void:
	NetworkManager.leave()
	if not is_online():
		return
	role = Role.SOLO
	_pilot = null
	GameState.read_only = false
	WorldActions.forwarder = Callable()
	WorldActions.policy = Callable()
	_set_simulation(true)
	ParasiteManager.set_ai(ParasiteAI.new())
	GameState.reset()


func advance(delta: float) -> void:
	if not is_host() or _pilot == null:
		return
	_body_silence = minf(_body_silence + delta, MAX_SILENCE)
	if _pilot.is_working() and not _is_near(_pilot.get_target()):
		_pilot.interrupt()
	if DreamManager.is_pursuit_running() and ConsciousnessManager.can_act(Ids.SCIENTIST):
		var can_catch := DreamManager.get_pursuit_time_fraction() >= DreamHunt.MIN_FRACTION
		if hunt.advance(delta, DreamManager.is_subconscious_distracted(), can_catch):
			DreamManager.catch_subconscious()


# --- Anfitrión ---

## El jugador parásito tiene el mundo cargado: sustituye a la IA.
func attach_parasite() -> void:
	if not is_host() or _pilot != null:
		return
	_pilot = ParasitePilot.new()
	ParasiteManager.set_ai(_pilot)
	WorldActions.policy = _allows
	_begin_phase()
	if ConsciousnessManager.get_host() == Ids.PARASITE:
		BodyPose.store(_body)
	parasite_presence_changed.emit(true)


func detach_parasite() -> void:
	if _pilot == null:
		return
	if ConsciousnessManager.get_host() == Ids.PARASITE:
		BodyPose.store(_body)
	_pilot = null
	WorldActions.policy = Callable()
	ParasiteManager.set_ai(ParasiteAI.new())
	parasite_presence_changed.emit(false)


## Acción pedida por el jugador parásito. El actor nunca viene del mensaje.
func perform_parasite_action(target_id: StringName, action: StringName) -> bool:
	return _pilot != null and WorldActions.is_available(Ids.PARASITE, target_id, action) \
			and _is_near(target_id) and _pilot.perform(target_id, action)


## Falso si hay que devolver al cliente a la última posición válida.
func move_body(position: Vector3, yaw: float, pitch: float) -> bool:
	if _pilot == null or not ConsciousnessManager.can_act(Ids.PARASITE):
		return true
	if not position.is_finite() or not is_finite(yaw) or not is_finite(pitch):
		return false
	var reach := MAX_BODY_SPEED * _body_silence + BODY_SLACK
	var room := FacilityLayout.get_room_at(position)
	if room.is_empty() or position.distance_to(_body["position"]) > reach:
		return false
	if room != ParasiteManager.get_room() and not _pilot.enter_room(room):
		return false
	_body = {"position": position, "yaw": wrapf(yaw, -PI, PI), "pitch": clampf(pitch, -PI * 0.5, PI * 0.5)}
	_body_silence = 0.0
	return true


func get_body_position() -> Vector3:
	return _body.get("position", FacilityLayout.SPAWN_POSITION)


func _allows(actor: StringName, target_id: StringName, action: StringName) -> bool:
	return actor != Ids.PARASITE or (action in PARASITE_ACTIONS and FacilityManager.has_door(target_id))


func _is_near(door: StringName) -> bool:
	return FacilityLayout.DOORS.has(door) \
			and get_body_position().distance_to(FacilityLayout.DOORS[door]["position"]) <= DOOR_REACH


func _begin_phase() -> void:
	if not is_host():
		return
	hunt.reset()
	_body = BodyPose.resolve()
	_body_silence = 0.0


func _on_host_change_started(from: StringName, _to: StringName, _reason: StringName) -> void:
	if from == Ids.PARASITE and _pilot != null:
		BodyPose.store(_body)


# --- Cliente ---

func _begin_client() -> void:
	role = Role.CLIENT
	GameState.reset()
	ParasiteManager.set_ai(ParasitePilot.new())
	_set_simulation(false)
	GameState.read_only = true
	WorldActions.policy = _allows
	WorldActions.forwarder = Synchronization.send_action
	client_started.emit()


func _on_host_lost(message: String) -> void:
	if not is_client():
		return
	end_message = message
	ended.emit(message)


## Con PROCESS_MODE_DISABLED los sistemas siguen reaccionando a señales, pero su reloj no avanza.
func _set_simulation(running: bool) -> void:
	for system: Node in [FacilityManager, PuzzleManager, ParasiteManager, DreamManager]:
		system.process_mode = Node.PROCESS_MODE_INHERIT if running else Node.PROCESS_MODE_DISABLED
