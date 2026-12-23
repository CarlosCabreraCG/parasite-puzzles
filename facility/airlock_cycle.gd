class_name AirlockCycle
extends RefCounted
## Ciclo de descontaminación en curso. Todo su estado vive en GameState.SECTORS/system_decon.

const DURATION := 6.0


static func is_running() -> bool:
	return get_remaining() > 0.0


static func get_remaining() -> float:
	return _read().get("remaining", 0.0)


static func get_target_door() -> StringName:
	return _read().get("door", &"")


static func start(door_id: StringName) -> void:
	_write(door_id, DURATION)


static func cancel() -> void:
	if is_running():
		_write(&"", 0.0)


## Devuelve la puerta que debe abrirse si el ciclo termina en este avance.
static func advance(delta: float) -> StringName:
	if not is_running():
		return &""
	var door := get_target_door()
	var remaining := maxf(get_remaining() - delta, 0.0)
	_write(door if remaining > 0.0 else &"", remaining)
	return door if remaining <= 0.0 else &""


static func _read() -> Dictionary:
	return GameState.get_value(GameState.SECTORS, Ids.SYSTEM_DECON, {})


static func _write(door_id: StringName, remaining: float) -> void:
	var state := _read()
	state["door"] = door_id
	state["remaining"] = remaining
	GameState.set_value(GameState.SECTORS, Ids.SYSTEM_DECON, state)
