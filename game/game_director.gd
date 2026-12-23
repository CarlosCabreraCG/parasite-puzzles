class_name GameDirector
extends Node
## Reglas de la partida: cuándo cambia el control, objetivo y finales. No conoce escenas ni interfaz.

signal session_ready
signal ended(victory: bool)

const STARTED := &"started"
const TAKEOVERS := &"takeovers"
const SEALED := &"sealed_at_takeover"
const ENDING := &"ending"
const CORE_CALMED := &"core_calmed"

const STATUS_ACTIVE := &"active"
const STATUS_COMPLETED := &"completed"
const STATUS_FAILED := &"failed"

const FIRST_PURSUIT_SECONDS := 75.0
const PURSUIT_SECONDS := 240.0
## Dificultad que debe alcanzar el cierre de descontaminación para considerarse sellado.
const SEAL_DIFFICULTY := 4
const MAX_WAKE_CLUES := 3
## Tiempo que la persecución queda detenida al calmar el núcleo. Solo ocurre una vez.
const CORE_CALM_SECONDS := 90.0

var autosave_path := ""


func _ready() -> void:
	if GameState.read_only:
		_follow_remote()
		return
	EventBus.subconscious_caught.connect(_on_subconscious_caught)
	EventBus.dream_finished.connect(_on_dream_finished)
	EventBus.host_change_started.connect(_on_host_change_started)
	EventBus.host_changed.connect(_on_host_changed)
	EventBus.state_restored.connect(_on_state_restored)
	ParasiteManager.destination_reached.connect(_on_destination_reached)
	EventBus.mechanism_output_changed.connect(_on_mechanism_output_changed)


## En el cliente online las reglas corren en el anfitrión: aquí solo se anuncia lo que llega.
func _follow_remote() -> void:
	EventBus.state_restored.connect(func() -> void: session_ready.emit())
	GameState.value_changed.connect(
			func(section: StringName, id: StringName, value: Variant) -> void:
				if section == GameState.FLAGS and id == ENDING and value != &"":
					ended.emit(value == &"contained"))


## GameState.reset() desencadena la preparación en _on_state_restored.
func start_new_game() -> void:
	GameState.reset()


func is_sealed() -> bool:
	return not FacilityManager.can_pass(Ids.DOOR_DECON) \
			and PuzzleManager.get_difficulty(Ids.PUZZLE_DECON) >= SEAL_DIFFICULTY


func get_ending() -> StringName:
	return GameState.get_value(GameState.FLAGS, ENDING, &"")


func _on_state_restored() -> void:
	PrototypePuzzles.create_all()
	if not GameState.get_value(GameState.FLAGS, STARTED, false):
		GameState.set_value(GameState.FLAGS, STARTED, true)
		_set_objective(STATUS_ACTIVE)
		DreamManager.start_pursuit(FIRST_PURSUIT_SECONDS)
		EventBus.notification_requested.emit("La cabeza te late a dos ritmos distintos.", 5.0)
	session_ready.emit()


func _on_mechanism_output_changed(id: StringName, active: bool) -> void:
	if id != Ids.PUZZLE_CORE or not active or not DreamManager.is_pursuit_running() \
			or GameState.get_value(GameState.FLAGS, CORE_CALMED, false):
		return
	GameState.set_value(GameState.FLAGS, CORE_CALMED, true)
	DreamManager.delay_pursuit(CORE_CALM_SECONDS)
	EventBus.notification_requested.emit("El zumbido cesa. Lo que llevas dentro se queda quieto, escuchando.", 6.0)


func _on_subconscious_caught() -> void:
	if get_ending().is_empty():
		ConsciousnessManager.request_switch(Ids.PARASITE, &"subconscious_caught")


func _on_dream_finished(dream_id: StringName, success: bool) -> void:
	if not get_ending().is_empty():
		return
	if success:
		ConsciousnessManager.request_switch(Ids.SCIENTIST, dream_id)
	else:
		DreamManager.start_dream(dream_id)


func _on_host_change_started(_from: StringName, to: StringName, _reason: StringName) -> void:
	if to != Ids.PARASITE:
		return
	var beyond_seal := ParasiteManager.get_room() in [Ids.ROOM_DECON, Ids.ROOM_ISOLATION]
	GameState.set_value(GameState.FLAGS, SEALED, is_sealed() and not beyond_seal)


func _on_host_changed(host: StringName, _reason: StringName) -> void:
	if host == Ids.PARASITE:
		_begin_takeover()
	else:
		_begin_wake()


func _begin_takeover() -> void:
	var count: int = GameState.get_value(GameState.FLAGS, TAKEOVERS, 0) + 1
	GameState.set_value(GameState.FLAGS, TAKEOVERS, count)
	DreamManager.stop_pursuit()
	# La primera vez curiosea en el almacén: da margen para aprender el sueño.
	if count == 1:
		ParasiteManager.set_goal(Ids.DOOR_STORAGE)
	DreamManager.start_dream(DreamManager.choose_dream(count))


func _begin_wake() -> void:
	var clues := ParasiteManager.get_activity_log()
	for clue in clues.slice(-MAX_WAKE_CLUES):
		EventBus.notification_requested.emit(clue["text"], 7.0)
	ParasiteManager.clear_activity_log()
	var held: bool = GameState.get_value(GameState.FLAGS, SEALED, false)
	if held and not ParasiteManager.get_room() in [Ids.ROOM_DECON, Ids.ROOM_ISOLATION]:
		_finish(true)
		return
	DreamManager.start_pursuit(PURSUIT_SECONDS)
	if not autosave_path.is_empty():
		SaveManager.save_game(autosave_path)


func _on_destination_reached(_room_id: StringName) -> void:
	_finish(false)


func _finish(victory: bool) -> void:
	if not get_ending().is_empty():
		return
	GameState.set_value(GameState.FLAGS, ENDING, &"contained" if victory else &"escaped")
	DreamManager.stop_pursuit()
	_set_objective(STATUS_COMPLETED if victory else STATUS_FAILED)
	ended.emit(victory)


func _set_objective(status: StringName) -> void:
	GameState.set_value(GameState.OBJECTIVES, Ids.OBJECTIVE_SEAL_DECON, status)
	EventBus.objective_changed.emit(Ids.OBJECTIVE_SEAL_DECON, status)
