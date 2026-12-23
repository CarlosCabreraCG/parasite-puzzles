extends Node
## Punto único de validación de acciones sobre el mundo físico, para el jugador y para el parásito.
## En el cliente de una partida online, request() solo envía la petición al anfitrión.

## func(actor, target_id, action) -> bool: límite adicional de la partida online.
var policy := Callable()
## func(target_id, action, params) -> bool. Si existe, sustituye a la ejecución local; `true` significa
## enviada, no aceptada.
var forwarder := Callable()

var _entries: Dictionary = {}


## handler: func(actor: StringName, params: Dictionary) -> bool
## condition (opcional): func(actor: StringName) -> bool
## difficulty: 0 trivial … 5 muy difícil. Determina cuánto tarda el parásito.
func register(target_id: StringName, action: StringName, handler: Callable,
		difficulty: int = 0, condition: Callable = Callable()) -> void:
	if target_id.is_empty() or action.is_empty() or not handler.is_valid():
		push_error("WorldActions: registro inválido '%s/%s'" % [target_id, action])
		return
	if not _entries.has(target_id):
		_entries[target_id] = {}
	_entries[target_id][action] = {
		"handler": handler, "difficulty": clampi(difficulty, 0, 5), "condition": condition,
	}


func unregister(target_id: StringName) -> void:
	_entries.erase(target_id)


func set_difficulty(target_id: StringName, action: StringName, difficulty: int) -> void:
	var entry := _find(target_id, action)
	if not entry.is_empty():
		entry["difficulty"] = clampi(difficulty, 0, 5)


func get_difficulty(target_id: StringName, action: StringName) -> int:
	return _find(target_id, action).get("difficulty", 0)


func get_actions(target_id: StringName) -> Array[StringName]:
	var result: Array[StringName] = []
	result.assign(_entries.get(target_id, {}).keys())
	return result


func is_available(actor: StringName, target_id: StringName, action: StringName) -> bool:
	if not ConsciousnessManager.can_act(actor):
		return false
	if policy.is_valid() and not policy.call(actor, target_id, action):
		return false
	var entry := _find(target_id, action)
	if entry.is_empty() or not (entry["handler"] as Callable).is_valid():
		return false
	var condition: Callable = entry["condition"]
	return condition.is_null() or (condition.is_valid() and condition.call(actor))


func request(actor: StringName, target_id: StringName, action: StringName,
		params: Dictionary = {}) -> bool:
	if not is_available(actor, target_id, action):
		return false
	if forwarder.is_valid():
		return forwarder.call(target_id, action, params)
	if not _find(target_id, action)["handler"].call(actor, params):
		return false
	EventBus.world_action_performed.emit(actor, target_id, action, params)
	return true


func _find(target_id: StringName, action: StringName) -> Dictionary:
	return _entries.get(target_id, {}).get(action, {})
