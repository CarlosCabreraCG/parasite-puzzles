class_name ParasiteMemoryDatabase
extends RefCounted
## Qué sabe el parásito y qué experiencias guionizadas le enseñan cada recuerdo.

const DIRECTORY := "res://resources/memories"
const KNOWN := &"memories"
const OBSERVED := &"observed"
const SHARED := &"shared_this_wake"

const DOORS := &"memory_doors"
const CORRIDOR := &"memory_corridor"
const INVENTORY := &"memory_inventory"
const LOCKDOWN := &"memory_lockdown"
const CIRCUITS := &"memory_circuits"
const PATTERN := &"memory_pattern"
const DECON := &"memory_decon"
const NAME := &"memory_name"

## Experiencias propias que no son acciones de WorldActions.
const EXPERIENCE_POSSESS := &"possess"
const EXPERIENCE_ARRIVE := &"arrive"

## Recuerdos que el científico puede filtrar, como máximo, cada vez que está despierto.
const MAX_SHARED_PER_WAKE := 2

## `target` y `action` admiten comodines. `count`: veces que debe ocurrir.
const RULES: Array[Dictionary] = [
	{"memory": NAME, "actor": Ids.PARASITE, "target": "*", "action": "possess", "count": 1},
	{"memory": DOORS, "actor": Ids.PARASITE, "target": "door_*", "action": "open", "count": 1},
	{"memory": DOORS, "actor": Ids.SCIENTIST, "target": "door_*", "action": "open", "count": 2},
	{"memory": CORRIDOR, "actor": Ids.PARASITE, "target": "room_corridor", "action": "arrive", "count": 1},
	{"memory": DECON, "actor": Ids.PARASITE, "target": "room_decon", "action": "arrive", "count": 1},
	{"memory": DECON, "actor": Ids.SCIENTIST, "target": "system_decon", "action": "toggle", "count": 1},
	{"memory": LOCKDOWN, "actor": Ids.SCIENTIST, "target": "system_lockdown", "action": "toggle", "count": 1},
	{"memory": INVENTORY, "actor": Ids.SCIENTIST, "target": "*", "action": "pick_up", "count": 2},
	{"memory": CIRCUITS, "actor": Ids.PARASITE, "target": "door_*", "action": "bypass", "count": 1},
	{"memory": CIRCUITS, "actor": Ids.SCIENTIST, "target": "puzzle_*", "action": "*", "count": 2},
	{"memory": PATTERN, "actor": Ids.PARASITE, "target": "door_*", "action": "bypass", "count": 3},
	{"memory": PATTERN, "actor": Ids.SCIENTIST, "target": "puzzle_*", "action": "*", "count": 6},
]

var _memories: Dictionary[StringName, MemoryData] = {}


func _init() -> void:
	for file in ResourceLoader.list_directory(DIRECTORY):
		var memory := load(DIRECTORY.path_join(file)) as MemoryData
		if memory != null:
			_memories[memory.id] = memory


func get_all() -> Array[MemoryData]:
	return _memories.values()


func get_data(memory_id: StringName) -> MemoryData:
	return _memories.get(memory_id)


func get_known() -> Array[StringName]:
	var result: Array[StringName] = []
	result.assign(GameState.get_value(GameState.PARASITE, KNOWN, []))
	return result


func knows(memory_id: StringName) -> bool:
	return get_known().has(memory_id)


## Devuelve true solo si el recuerdo es nuevo.
func learn(memory_id: StringName) -> bool:
	if not _memories.has(memory_id):
		push_error("ParasiteMemoryDatabase: recuerdo desconocido '%s'" % memory_id)
		return false
	var known := get_known()
	if known.has(memory_id):
		return false
	known.append(memory_id)
	GameState.set_value(GameState.PARASITE, KNOWN, known)
	return true


## Registra una experiencia y devuelve los recuerdos que debe enseñar ahora.
func observe(actor: StringName, target_id: StringName, action: StringName) -> Array[StringName]:
	var result: Array[StringName] = []
	var known := get_known()
	var observed: Dictionary = GameState.get_value(GameState.PARASITE, OBSERVED, {})
	var shared: int = GameState.get_value(GameState.PARASITE, SHARED, 0)
	for rule in RULES:
		var memory: StringName = rule["memory"]
		if rule["actor"] != actor or known.has(memory) or result.has(memory) \
				or not String(target_id).match(rule["target"]) \
				or not String(action).match(rule["action"]):
			continue
		var key := "%s:%s" % [actor, memory]
		observed[key] = int(observed.get(key, 0)) + 1
		if observed[key] < rule["count"]:
			continue
		if actor == Ids.SCIENTIST:
			if shared >= MAX_SHARED_PER_WAKE:
				continue
			shared += 1
		result.append(memory)
	GameState.set_value(GameState.PARASITE, OBSERVED, observed)
	GameState.set_value(GameState.PARASITE, SHARED, shared)
	return result


func reset_shared() -> void:
	GameState.set_value(GameState.PARASITE, SHARED, 0)
