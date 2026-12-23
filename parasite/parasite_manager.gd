extends Node
## Fachada del parásito: coordina memoria, capacidades e IA. Contrato en docs/ARCHITECTURE.md.

## El cuerpo alcanzó la cámara de aislamiento bajo el control del parásito.
signal destination_reached(room_id: StringName)

const THOUGHT_SECONDS := 7.0

var memories := ParasiteMemoryDatabase.new()
var progression := ParasiteProgression.new()
var ai := ParasiteAI.new()


func _ready() -> void:
	ai.facility = FacilityManager
	_bind_ai()
	EventBus.world_action_performed.connect(_on_world_action_performed)
	EventBus.host_change_started.connect(_on_host_change_started)
	EventBus.host_changed.connect(_on_host_changed)
	EventBus.state_restored.connect(func() -> void: ai.restore_task())
	EventBus.door_changed.connect(_on_door_changed)
	EventBus.mechanism_output_changed.connect(_on_mechanism_output_changed)
	SaveManager.about_to_save.connect(func() -> void: ai.save_task())


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	ai.advance(delta)


## Cambia quién conduce el cuerpo (en online, el jugador parásito). Lo que hubiera en curso se interrumpe.
func set_ai(new_ai: ParasiteAI) -> void:
	ai.interrupt()
	ai.room_entered.disconnect(_on_room_entered)
	ai.destination_reached.disconnect(destination_reached.emit)
	new_ai.facility = ai.facility
	ai = new_ai
	_bind_ai()


func _bind_ai() -> void:
	ai.max_difficulty = get_max_difficulty
	ai.room_entered.connect(_on_room_entered)
	ai.destination_reached.connect(destination_reached.emit)


## Sustituye a FacilityManager por cualquier objeto con sus mismos métodos (pruebas).
func set_facility_provider(provider: Object) -> void:
	ai.facility = provider


func learn(memory_id: StringName) -> void:
	var before := progression.get_unlocked(memories.get_known())
	if not memories.learn(memory_id):
		return
	EventBus.parasite_learned.emit(memory_id)
	for ability_id in progression.get_unlocked(memories.get_known()):
		if not before.has(ability_id):
			EventBus.parasite_ability_unlocked.emit(ability_id)
			EventBus.notification_requested.emit(
					progression.get_data(ability_id).description, THOUGHT_SECONDS)


func knows(memory_id: StringName) -> bool:
	return memories.knows(memory_id)


func get_known_memories() -> Array[StringName]:
	return memories.get_known()


func get_memory_data(memory_id: StringName) -> MemoryData:
	return memories.get_data(memory_id)


func has_ability(ability_id: StringName) -> bool:
	return progression.get_unlocked(memories.get_known()).has(ability_id)


func get_max_difficulty() -> int:
	return progression.get_max_difficulty(memories.get_known())


func get_task_duration(difficulty: int, max_difficulty: int, solved_before: bool = false) -> float:
	return ParasiteTiming.get_work_duration(difficulty, max_difficulty, solved_before)


func get_room() -> StringName:
	return ai.get_room()


## El nivel informa de dónde está el cuerpo mientras lo usa el científico.
## Se rechaza si lo controla el parásito: entonces es la IA quien lo mueve.
func set_room(room_id: StringName) -> bool:
	if room_id.is_empty() or ConsciousnessManager.get_host() == Ids.PARASITE:
		return false
	GameState.set_value(GameState.PARASITE, ParasiteAI.ROOM, room_id)
	return true


## Desvío: cruzar esa puerta antes de seguir hacia el aislamiento. Las puertas de la ruta
## principal (o un id vacío) equivalen a retomar la meta por defecto.
func set_goal(door_id: StringName) -> void:
	var on_main_route := door_id == Ids.DOOR_DECON or door_id == Ids.DOOR_ISOLATION
	ai.set_goal(&"" if on_main_route else door_id)


## Tarea en curso: state (ParasiteAI.State), target, action, duration, remaining, blocked.
func get_status() -> Dictionary:
	return ai.get_status()


## Del más antiguo al más reciente. Cada entrada: kind, target, text.
func get_activity_log() -> Array[Dictionary]:
	return ParasiteActivityLog.get_entries()


func clear_activity_log() -> void:
	ParasiteActivityLog.clear()


func _observe(actor: StringName, target_id: StringName, action: StringName) -> void:
	if GameState.read_only:
		return
	for memory_id in memories.observe(actor, target_id, action):
		learn(memory_id)


func _on_world_action_performed(actor: StringName, target_id: StringName,
		action: StringName, _params: Dictionary) -> void:
	_observe(actor, target_id, action)


func _on_room_entered(room_id: StringName) -> void:
	_observe(Ids.PARASITE, room_id, ParasiteMemoryDatabase.EXPERIENCE_ARRIVE)


func _on_door_changed(_door_id: StringName) -> void:
	ai.notice_change()


func _on_mechanism_output_changed(_mechanism_id: StringName, _active: bool) -> void:
	ai.notice_change()


func _on_host_change_started(from: StringName, _to: StringName, _reason: StringName) -> void:
	if from == Ids.PARASITE and not GameState.read_only:
		ai.interrupt()


func _on_host_changed(host: StringName, _reason: StringName) -> void:
	if host == Ids.PARASITE:
		_observe(Ids.PARASITE, get_room(), ParasiteMemoryDatabase.EXPERIENCE_POSSESS)
	else:
		memories.reset_shared()
