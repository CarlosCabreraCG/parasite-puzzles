extends Node
## Todos los RPC de la partida. El anfitrión replica GameState y eventos; el cliente solo envía peticiones
## y su posición. Lo que llega del cliente se trata como no fiable.

signal world_received
## Respuesta del anfitrión a send_action (cliente).
signal action_answered(target_id: StringName, action: StringName, accepted: bool)
## Petición atendida o rechazada (anfitrión).
signal action_handled(target_id: StringName, action: StringName, accepted: bool)
signal pose_corrected(in_dream: bool, position: Vector3)

const SEND_SECONDS := 1.0 / 18.0
const CORRECTION_SECONDS := 0.4
const MAX_REQUESTS_PER_SECOND := 10.0

## Evento -> número de argumentos.
const EVENTS: Dictionary[StringName, int] = {
	&"host_change_started": 3, &"host_changed": 2,
	&"mechanism_output_changed": 2, &"door_changed": 1, &"item_changed": 2,
	&"parasite_learned": 1, &"parasite_ability_unlocked": 1,
	&"parasite_task_started": 3, &"parasite_task_finished": 3,
	&"dream_started": 1, &"dream_finished": 2, &"objective_changed": 2,
}

## El cliente ya pidió la instantánea: a partir de ahí recibe cambios.
var _subscribed := false
var _dirty: Dictionary[Array, bool] = {}
var _send_left := 0.0
var _correction_left := 0.0
var _request_budget := MAX_REQUESTS_PER_SECOND


func _ready() -> void:
	GameState.value_changed.connect(_on_value_changed)
	EventBus.state_restored.connect(_send_snapshot)
	NetworkManager.parasite_disconnected.connect(func(_id: int) -> void: _unsubscribe())
	for event: StringName in EVENTS:
		EventBus.connect(event, _on_event.bind(event))


func _process(delta: float) -> void:
	_send_left -= delta
	_correction_left -= delta
	_request_budget = minf(_request_budget + MAX_REQUESTS_PER_SECOND * delta, MAX_REQUESTS_PER_SECOND)
	if not _is_replicating() or _send_left > 0.0:
		return
	_send_left = SEND_SECONDS
	_flush()
	if ConsciousnessManager.can_act(Ids.SCIENTIST):
		_receive_hunt.rpc_id(NetworkManager.parasite_peer, SessionManager.hunt.pack())


# --- Llamadas locales del cliente ---

func request_world() -> void:
	if NetworkManager.is_client():
		_request_world.rpc_id(1)


## Destino de WorldActions.request en el cliente.
func send_action(target_id: StringName, action: StringName, params: Dictionary) -> bool:
	if not NetworkManager.is_client():
		return false
	_request_action.rpc_id(1, target_id, action, params)
	return true


## Se puede llamar en cada fotograma: limita sola la frecuencia de envío.
func submit_pose(in_dream: bool, position: Vector3, yaw: float, pitch: float) -> void:
	if not NetworkManager.is_client() or _send_left > 0.0:
		return
	_send_left = SEND_SECONDS
	_submit_pose.rpc_id(1, in_dream, position, yaw, pitch)


# --- Cliente -> anfitrión ---

@rpc("any_peer", "call_remote", "reliable")
func _request_world() -> void:
	if not _is_from_parasite() or not _spend_request():
		return
	SessionManager.attach_parasite()
	_subscribed = true
	SaveManager.flush()
	_send_snapshot()


@rpc("any_peer", "call_remote", "reliable")
func _request_action(target_id: Variant, action: Variant, params: Variant) -> void:
	if not _is_from_parasite() or not _spend_request():
		return
	if not RequestCheck.is_id(target_id) or not RequestCheck.is_id(action) \
			or not RequestCheck.is_params(params):
		return
	var target := StringName(target_id)
	var verb := StringName(action)
	var accepted := _subscribed and SessionManager.perform_parasite_action(target, verb)
	action_handled.emit(target, verb, accepted)
	_receive_answer.rpc_id(NetworkManager.parasite_peer, target, verb, accepted)


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _submit_pose(in_dream: Variant, position: Variant, yaw: Variant, pitch: Variant) -> void:
	if not _is_from_parasite() or not _subscribed:
		return
	if not (in_dream is bool and position is Vector3 and yaw is float and pitch is float):
		return
	if in_dream:
		if ConsciousnessManager.can_act(Ids.SCIENTIST) and not SessionManager.hunt.move_hunter(position):
			_correct(true, SessionManager.hunt.hunter)
	elif not SessionManager.move_body(position, yaw, pitch):
		_correct(false, SessionManager.get_body_position())


# --- Anfitrión -> cliente ---

@rpc("authority", "call_remote", "reliable")
func _receive_snapshot(state: Dictionary, transitioning: bool) -> void:
	if not SessionManager.is_client():
		return
	GameState.from_dict(state)
	ConsciousnessManager.is_transitioning = transitioning
	world_received.emit()


## Cada cambio: [sección, id, valor].
@rpc("authority", "call_remote", "reliable")
func _receive_changes(changes: Array) -> void:
	if not SessionManager.is_client():
		return
	for change: Array in changes:
		GameState.apply_remote(change[0], change[1], change[2])
		if change[0] == GameState.MECHANISMS:
			PuzzleManager.mechanism_changed.emit(change[1])


@rpc("authority", "call_remote", "reliable")
func _receive_event(event: StringName, arguments: Array) -> void:
	if not SessionManager.is_client() or EVENTS.get(event, -1) != arguments.size():
		return
	match event:
		&"host_change_started":
			ConsciousnessManager.is_transitioning = true
		&"host_changed":
			# Refresca lo que cambió mientras este jugador soñaba (objetos recogidos, cajas movidas).
			ConsciousnessManager.is_transitioning = false
			EventBus.state_restored.emit()
	EventBus.callv(&"emit_signal", [event] + arguments)


@rpc("authority", "call_remote", "unreliable_ordered", 1)
func _receive_hunt(data: PackedFloat32Array) -> void:
	if SessionManager.is_client():
		SessionManager.hunt.unpack(data)


@rpc("authority", "call_remote", "reliable")
func _receive_answer(target_id: StringName, action: StringName, accepted: bool) -> void:
	action_answered.emit(target_id, action, accepted)


@rpc("authority", "call_remote", "reliable")
func _receive_correction(in_dream: bool, position: Vector3) -> void:
	pose_corrected.emit(in_dream, position)


# --- Interno ---

func _is_replicating() -> bool:
	return _subscribed and NetworkManager.is_host() and NetworkManager.parasite_peer != 0


func _is_from_parasite() -> bool:
	return NetworkManager.is_host() and NetworkManager.parasite_peer != 0 \
			and multiplayer.get_remote_sender_id() == NetworkManager.parasite_peer


func _spend_request() -> bool:
	if _request_budget < 1.0:
		return false
	_request_budget -= 1.0
	return true


func _unsubscribe() -> void:
	_subscribed = false
	_dirty.clear()


func _send_snapshot() -> void:
	_dirty.clear()
	if _is_replicating():
		_receive_snapshot.rpc_id(NetworkManager.parasite_peer, GameState.to_dict(),
				ConsciousnessManager.is_transitioning)


func _on_value_changed(section: StringName, id: StringName, _value: Variant) -> void:
	if _is_replicating():
		_dirty[[section, id]] = true


## Agrupa los cambios desde el último envío: de cada valor solo viaja el más reciente.
func _flush() -> void:
	if _dirty.is_empty():
		return
	var changes := []
	for key: Array in _dirty:
		changes.append([key[0], key[1], GameState.get_value(key[0], key[1])])
	_dirty.clear()
	_receive_changes.rpc_id(NetworkManager.parasite_peer, changes)


## Los cambios pendientes salen antes que el evento: el cliente ve el mismo orden que el anfitrión.
func _on_event(...arguments: Array) -> void:
	if not _is_replicating():
		return
	var event: StringName = arguments.pop_back()
	if event == &"host_change_started":
		SaveManager.flush()
	_flush()
	_receive_event.rpc_id(NetworkManager.parasite_peer, event, arguments)


func _correct(in_dream: bool, position: Vector3) -> void:
	if _correction_left > 0.0:
		return
	_correction_left = CORRECTION_SECONDS
	_receive_correction.rpc_id(NetworkManager.parasite_peer, in_dream, position)
