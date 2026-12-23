extends Node
## Puertas y sistemas de la instalación. Estado persistente en GameState (DOORS y SECTORS).
##
## Una puerta que pasa a estar bloqueada se cierra; un bypass puede abrirla sin quitar el bloqueo.
##
## Vía recuperable: cada puerta tiene en su lado interior una palanca física que ejecuta `bypass`, así
## que nadie queda encerrado en una sala. Desde el pasillo, la puerta eléctrica (`manual`) ignora energía
## y confinamiento, y tras ella hay un control que anula el confinamiento.

const LOCK_NONE := &""
const LOCK_LOCKDOWN := &"lockdown"
const LOCK_REQUESTED := &"requested"
const LOCK_MECHANISM := &"mechanism"
const LOCK_CYCLE := &"cycle"

const SYSTEMS: Array[StringName] = [Ids.SYSTEM_LOCKDOWN, Ids.SYSTEM_DECON]
const SYSTEM_DIFFICULTY := 2

## Fuente de salidas y dificultades de mecanismos; sustituible en pruebas.
var mechanism_source: Object = PuzzleManager

var _configs: Dictionary = {}
## Última salida anunciada, solo para mecanismos que mechanism_source no conoce.
var _announced_outputs: Dictionary = {}


func _ready() -> void:
	EventBus.mechanism_output_changed.connect(_on_mechanism_output_changed)
	EventBus.state_restored.connect(_on_state_restored)
	GameState.value_changed.connect(_on_value_changed)
	for system in SYSTEMS:
		WorldActions.register(system, Ids.ACTION_TOGGLE, _on_toggle.bind(system), SYSTEM_DIFFICULTY)


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	var door := AirlockCycle.advance(delta)
	if door.is_empty():
		return
	_sync_airlock()
	if _configs.has(door) and is_powered(door) and not is_locked(door):
		_set_open(door, true)


## config: rooms [a, b]; opcionales: mechanism, difficulty, power (mecanismo que la alimenta),
## manual (ignora energía y confinamiento), airlock (sujeta al ciclo de system_decon).
func register_door(id: StringName, config: Dictionary) -> void:
	var rooms: Variant = config.get("rooms")
	if id.is_empty() or not rooms is Array or (rooms as Array).size() != 2:
		push_error("FacilityManager: configuración inválida para la puerta '%s'" % id)
		return
	_configs[id] = config.duplicate(true)
	WorldActions.register(id, Ids.ACTION_OPEN, _on_open.bind(id), 0, _can_open.bind(id))
	WorldActions.register(id, Ids.ACTION_CLOSE, _on_close.bind(id), 0, _can_close.bind(id))
	WorldActions.register(id, Ids.ACTION_BYPASS, _on_bypass.bind(id), 0, _can_bypass.bind(id))
	_update_difficulty(id)
	if not GameState.has_value(GameState.DOORS, id):
		_create_state(id)
	elif _are_sources_known(id):
		_sync_door(id)


## Olvida la puerta en ejecución; no borra su estado guardado.
func unregister_door(id: StringName) -> void:
	_configs.erase(id)
	WorldActions.unregister(id)


func has_door(id: StringName) -> bool:
	return _configs.has(id)


func is_open(id: StringName) -> bool:
	return _get_state(id).get("open", false)


func is_locked(id: StringName) -> bool:
	return _get_state(id).get("locked", false)


func is_powered(id: StringName) -> bool:
	return _get_state(id).get("powered", false)


func can_pass(id: StringName) -> bool:
	return is_open(id)


func set_locked(id: StringName, locked: bool) -> void:
	if not _configs.has(id):
		push_error("FacilityManager: puerta desconocida '%s'" % id)
		return
	var state := _get_state(id)
	state["lock_requested"] = locked
	GameState.set_value(GameState.DOORS, id, state)
	_sync_door(id)


func get_lock_reason(id: StringName) -> StringName:
	return _get_state(id).get("lock_reason", LOCK_NONE)


func get_rooms_of(id: StringName) -> Array[StringName]:
	var rooms: Array[StringName] = []
	if _configs.has(id):
		rooms.assign(_configs[id]["rooms"])
	return rooms


func find_path(from: StringName, to: StringName) -> Array[StringName]:
	var door_rooms := {}
	for id: StringName in _configs:
		door_rooms[id] = _configs[id]["rooms"]
	return RoomGraph.find_path(door_rooms, from, to)


func is_system_active(system: StringName) -> bool:
	return GameState.get_value(GameState.SECTORS, system, {}).get("active", false)


func set_system_active(system: StringName, active: bool) -> void:
	if not system in SYSTEMS:
		push_error("FacilityManager: sistema desconocido '%s'" % system)
		return
	if active == is_system_active(system):
		return
	if system == Ids.SYSTEM_DECON:
		AirlockCycle.cancel()
	var state: Dictionary = GameState.get_value(GameState.SECTORS, system, {})
	state["active"] = active
	GameState.set_value(GameState.SECTORS, system, state)
	for id: StringName in _configs:
		_sync_door(id)
	if active:
		_close_affected_by(system)


func _on_toggle(_actor: StringName, _params: Dictionary, system: StringName) -> bool:
	set_system_active(system, not is_system_active(system))
	return true


func _can_open(_actor: StringName, id: StringName) -> bool:
	return is_powered(id) and not is_open(id) and not is_locked(id)


func _can_close(_actor: StringName, id: StringName) -> bool:
	return is_open(id)


func _can_bypass(_actor: StringName, id: StringName) -> bool:
	return not is_open(id) and (is_locked(id) or not is_powered(id))


## Con la descontaminación activa, abrir una esclusa inicia el ciclo y la puerta se abre al terminar.
func _on_open(_actor: StringName, _params: Dictionary, id: StringName) -> bool:
	if is_system_active(Ids.SYSTEM_DECON) and _is_affected_by(id, Ids.SYSTEM_DECON):
		AirlockCycle.start(id)
		_sync_airlock()
		_close_affected_by(Ids.SYSTEM_DECON)
	else:
		_set_open(id, true)
	return true


func _on_close(_actor: StringName, _params: Dictionary, id: StringName) -> bool:
	_set_open(id, false)
	return true


func _on_bypass(_actor: StringName, _params: Dictionary, id: StringName) -> bool:
	if AirlockCycle.is_running() and _is_affected_by(id, Ids.SYSTEM_DECON):
		AirlockCycle.cancel()
		_sync_airlock()
	_set_open(id, true)
	return true


func _on_mechanism_output_changed(mechanism_id: StringName, active: bool) -> void:
	_announced_outputs[mechanism_id] = active
	_sync_mechanism(mechanism_id)


func _on_value_changed(section: StringName, id: StringName, _value: Variant) -> void:
	if section != GameState.MECHANISMS:
		return
	for door: StringName in _configs:
		if _configs[door].get("mechanism", &"") == id:
			_update_difficulty(door)
	# Diferido: el mecanismo puede estar a medio modificar cuando se escribe su estado.
	_sync_mechanism.call_deferred(id)


func _on_state_restored() -> void:
	_announced_outputs.clear()
	for id: StringName in _configs:
		_update_difficulty(id)
		if not GameState.has_value(GameState.DOORS, id):
			_create_state(id)


func _sync_mechanism(mechanism_id: StringName) -> void:
	for id: StringName in _configs:
		var config: Dictionary = _configs[id]
		if mechanism_id in [config.get("mechanism", &""), config.get("power", &"")]:
			_update_difficulty(id)
			_sync_door(id)


func _create_state(id: StringName) -> void:
	GameState.set_value(GameState.DOORS, id, {
		"open": false, "locked": false, "lock_reason": LOCK_NONE, "powered": true,
	})
	_sync_door(id)


func _compute_lock_reason(id: StringName) -> StringName:
	var config: Dictionary = _configs[id]
	if is_system_active(Ids.SYSTEM_LOCKDOWN) and _is_affected_by(id, Ids.SYSTEM_LOCKDOWN):
		return LOCK_LOCKDOWN
	if _get_state(id).get("lock_requested", false):
		return LOCK_REQUESTED
	if not _get_output(config.get("mechanism", &"")):
		return LOCK_MECHANISM
	if AirlockCycle.is_running() and _is_affected_by(id, Ids.SYSTEM_DECON):
		return LOCK_CYCLE
	return LOCK_NONE


## Recalcula bloqueo y energía. Solo la transición a bloqueada cierra la puerta.
func _sync_door(id: StringName) -> void:
	var state := _get_state(id)
	var config: Dictionary = _configs[id]
	var was_locked: bool = state.get("locked", false)
	state["lock_reason"] = _compute_lock_reason(id)
	state["locked"] = state["lock_reason"] != LOCK_NONE
	state["powered"] = config.get("manual", false) or _get_output(config.get("power", &""))
	if state["locked"] and not was_locked:
		state["open"] = false
	_commit(id, state)


func _sync_airlock() -> void:
	for id: StringName in _configs:
		if _is_affected_by(id, Ids.SYSTEM_DECON):
			_sync_door(id)


func _close_affected_by(system: StringName) -> void:
	for id: StringName in _configs:
		if _is_affected_by(id, system):
			_set_open(id, false)


func _is_affected_by(id: StringName, system: StringName) -> bool:
	var config: Dictionary = _configs[id]
	if system == Ids.SYSTEM_DECON:
		return config.get("airlock", false)
	return not config.get("manual", false)


func _set_open(id: StringName, open: bool) -> void:
	var state := _get_state(id)
	state["open"] = open
	_commit(id, state)


func _commit(id: StringName, state: Dictionary) -> void:
	if state == _get_state(id):
		return
	GameState.set_value(GameState.DOORS, id, state)
	EventBus.door_changed.emit(id)


func _get_state(id: StringName) -> Dictionary:
	return GameState.get_value(GameState.DOORS, id, {})


## Sin mecanismo asociado no hay restricción. Un mecanismo que aún no existe cuenta como inactivo.
func _get_output(mechanism_id: StringName) -> bool:
	if mechanism_id.is_empty():
		return true
	if _source_has(mechanism_id):
		return mechanism_source.call(&"get_output", mechanism_id)
	return _announced_outputs.get(mechanism_id, false)


func _are_sources_known(id: StringName) -> bool:
	for key: String in ["mechanism", "power"]:
		var mechanism_id: StringName = _configs[id].get(key, &"")
		if not mechanism_id.is_empty() and not _source_has(mechanism_id) \
				and not _announced_outputs.has(mechanism_id):
			return false
	return true


func _source_has(mechanism_id: StringName) -> bool:
	return mechanism_source.has_method(&"has_mechanism") and mechanism_source.has_method(&"get_output") \
			and mechanism_source.call(&"has_mechanism", mechanism_id)


func _update_difficulty(id: StringName) -> void:
	var difficulty: int = _configs[id].get("difficulty", 0)
	var mechanism_id: StringName = _configs[id].get("mechanism", &"")
	if not mechanism_id.is_empty() and _source_has(mechanism_id) \
			and mechanism_source.has_method(&"get_difficulty"):
		difficulty = maxi(difficulty, mechanism_source.call(&"get_difficulty", mechanism_id))
	WorldActions.set_difficulty(id, Ids.ACTION_BYPASS, difficulty)
