extends Node
## Sueño activo y persecución del falso científico. Solo emite señales: nunca cambia de consciencia.

const ACTIVE := &"active"
const PURSUIT := &"pursuit"
const SCENE := &"scene"

const DREAMS: Array[StringName] = [Ids.DREAM_CIRCUIT, Ids.DREAM_MEMORY, Ids.DREAM_DUEL]
const PROGRESS_STEP := 0.01

## Progreso transitorio: se vuelca a GameState en cambios puntuales y al guardar.
var _pursuit := DreamPursuit.new()
var _last_emitted := 0.0
var _was_distracted := false


func _ready() -> void:
	EventBus.state_restored.connect(_restore)
	SaveManager.about_to_save.connect(_store_pursuit)


func _process(delta: float) -> void:
	advance(delta)


## Primera posesión = 0 o 1: ambas dan un puzle. Uno de cada tres sueños es el duelo.
func choose_dream(takeover_count: int) -> StringName:
	return DREAMS[maxi(takeover_count, 0) % DREAMS.size()]


func get_scene_path(dream_id: StringName) -> String:
	return "res://scenes/dream/%s.tscn" % dream_id


func start_dream(dream_id: StringName) -> bool:
	if not DREAMS.has(dream_id) or not get_active_dream().is_empty():
		return false
	GameState.set_value(GameState.DREAM, SCENE, {})
	GameState.set_value(GameState.DREAM, ACTIVE, dream_id)
	EventBus.dream_started.emit(dream_id)
	return true


func finish_dream(success: bool) -> void:
	var dream_id := get_active_dream()
	if dream_id.is_empty():
		return
	GameState.set_value(GameState.DREAM, ACTIVE, &"")
	GameState.set_value(GameState.DREAM, SCENE, {})
	EventBus.dream_finished.emit(dream_id, success)


func get_active_dream() -> StringName:
	return GameState.get_value(GameState.DREAM, ACTIVE, &"")


## Progreso interno del sueño activo; lo escribe y lee DreamScene.
func set_scene_state(dream_id: StringName, state: Dictionary) -> void:
	if not dream_id.is_empty() and dream_id == get_active_dream():
		GameState.set_value(GameState.DREAM, SCENE, state)


func get_scene_state(dream_id: StringName) -> Dictionary:
	if dream_id.is_empty() or dream_id != get_active_dream():
		return {}
	return GameState.get_value(GameState.DREAM, SCENE, {})


func start_pursuit(seconds: float) -> void:
	if not is_finite(seconds) or seconds <= 0.0:
		push_error("DreamManager: duración de persecución inválida (%s)" % seconds)
		return
	_pursuit.start(seconds)
	_was_distracted = false
	_store_pursuit()
	_emit_progress()


func stop_pursuit() -> void:
	_pursuit.stop()
	_was_distracted = false
	_store_pursuit()
	_emit_progress()


## El parásito pierde el rastro durante `seconds`: la captura se retrasa exactamente ese tiempo.
func delay_pursuit(seconds: float) -> void:
	if not is_finite(seconds) or seconds <= 0.0 or not _pursuit.is_running():
		return
	_pursuit.delay(seconds)
	_store_pursuit()


func get_pursuit_progress() -> float:
	return _pursuit.get_progress()


func get_pursuit_time_fraction() -> float:
	return _pursuit.get_time_fraction()


## Captura lograda por el jugador parásito antes de que venza la persecución (online).
func catch_subconscious() -> bool:
	if not _pursuit.is_running() or not ConsciousnessManager.can_act(Ids.SCIENTIST):
		return false
	_pursuit.finish()
	_was_distracted = false
	_store_pursuit()
	_emit_progress()
	EventBus.subconscious_caught.emit()
	return true


func is_pursuit_running() -> bool:
	return _pursuit.is_running()


func is_subconscious_distracted() -> bool:
	return _pursuit.is_distracted()


func advance(delta: float) -> void:
	if not _pursuit.is_running() or not ConsciousnessManager.can_act(Ids.SCIENTIST):
		return
	var caught := _pursuit.advance(delta)
	if caught:
		_store_pursuit()
	_update_distraction()
	if caught or absf(_pursuit.get_progress() - _last_emitted) >= PROGRESS_STEP:
		_emit_progress()
	if caught:
		EventBus.subconscious_caught.emit()


func _update_distraction() -> void:
	var distracted := _pursuit.is_distracted()
	if distracted and not _was_distracted:
		EventBus.notification_requested.emit("Tu subconsciente se desconcentra: algo se acerca.", 3.0)
	_was_distracted = distracted


func _emit_progress() -> void:
	_last_emitted = _pursuit.get_progress()
	EventBus.pursuit_changed.emit(_last_emitted)


func _store_pursuit() -> void:
	GameState.set_value(GameState.DREAM, PURSUIT, _pursuit.to_dict())


func _restore() -> void:
	_pursuit.from_dict(GameState.get_value(GameState.DREAM, PURSUIT, {}))
	_was_distracted = _pursuit.is_distracted()
	_emit_progress()
