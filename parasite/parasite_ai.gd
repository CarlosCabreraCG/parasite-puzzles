class_name ParasiteAI
extends RefCounted
## Usa el cuerpo mientras el científico sueña. Actúa solo mediante WorldActions.
## El reloj de la tarea en curso vive aquí y se vuelca a GameState en cada transición y al guardar.

signal room_entered(room_id: StringName)
signal destination_reached(room_id: StringName)

enum State { IDLE, PLAN, MOVE, WORK, WAIT }

const ROOM := &"room"
const GOAL := &"goal"
const TASK := &"task"
const PARTIAL := &"partial_work"
const SOLVED := &"solved"
const DESTINATION := Ids.ROOM_ISOLATION
const MAX_STEPS := 1000

## Cualquier objeto con find_path, can_pass, is_locked y get_rooms_of.
var facility: Object
## func() -> int
var max_difficulty := Callable()

var _state := State.IDLE
var _target: StringName
var _action: StringName
var _duration := 0.0
var _elapsed := 0.0
var _attempts := 0
var _works := 0
var _avoid := ""
var _gave_up := false


func get_room() -> StringName:
	return GameState.get_value(GameState.PARASITE, ROOM, Ids.ROOM_LAB)


## Vacío = ruta principal hacia DESTINATION.
func get_goal() -> StringName:
	return GameState.get_value(GameState.PARASITE, GOAL, &"")


func set_goal(door_id: StringName) -> void:
	if door_id == get_goal():
		return
	GameState.set_value(GameState.PARASITE, GOAL, door_id)
	interrupt()


func get_status() -> Dictionary:
	return {
		"state": _state, "target": _target, "action": _action, "duration": _duration,
		"remaining": maxf(_duration - _elapsed, 0.0), "blocked": _gave_up,
	}


func has_solved(target_id: StringName, action: StringName, difficulty: int) -> bool:
	var solved: Dictionary = GameState.get_value(GameState.PARASITE, SOLVED, {})
	return difficulty in solved.get(_key(target_id, action), [])


func advance(delta: float) -> void:
	for _step in MAX_STEPS:
		if not ConsciousnessManager.can_act(Ids.PARASITE):
			interrupt()
			return
		match _state:
			State.IDLE:
				if get_room() == DESTINATION and get_goal().is_empty():
					return
				_state = State.PLAN
			State.PLAN:
				_plan()
			_:
				if _gave_up or delta <= 0.0:
					return
				var used := minf(delta, maxf(_duration - _elapsed, 0.0))
				_elapsed += used
				delta -= used
				if _elapsed >= _duration - 0.0001:
					_complete()


## Detiene lo que esté haciendo y conserva RETAINED_WORK del trabajo realizado.
func interrupt() -> void:
	if _state == State.IDLE:
		return
	var was_working := _state == State.WORK
	var target := _target
	var action := _action
	if was_working:
		_set_partial(_key(target, action), _elapsed * ParasiteTiming.RETAINED_WORK)
	_reset_effort()
	_enter(State.IDLE)
	if was_working:
		ParasiteActivityLog.add(&"interrupted", target,
				"Tus dedos seguían sobre {place} cuando volviste. No terminaron lo que hacían.")
		EventBus.parasite_task_finished.emit(target, action, false)


## Algo cambió en la instalación: si se había rendido, vuelve a intentarlo.
func notice_change() -> void:
	if _gave_up:
		_reset_effort()
		_enter(State.PLAN)


func save_task() -> void:
	GameState.set_value(GameState.PARASITE, TASK, {
		"state": _state, "target": _target, "action": _action, "duration": _duration,
		"elapsed": _elapsed, "attempts": _attempts, "works": _works, "avoid": _avoid,
		"gave_up": _gave_up,
	})


func restore_task() -> void:
	var saved: Dictionary = GameState.get_value(GameState.PARASITE, TASK, {})
	_state = saved.get("state", State.IDLE)
	_target = saved.get("target", &"")
	_action = saved.get("action", &"")
	_duration = saved.get("duration", 0.0)
	_elapsed = saved.get("elapsed", 0.0)
	_attempts = saved.get("attempts", 0)
	_works = saved.get("works", 0)
	_avoid = saved.get("avoid", "")
	_gave_up = saved.get("gave_up", false)


func _plan() -> void:
	if get_room() == DESTINATION and get_goal().is_empty():
		_enter(State.IDLE)
		return
	var door := _next_door()
	if door.is_empty() or _other_side(door).is_empty():
		_fail()
	elif _can_pass(door):
		_enter(State.MOVE, door, &"", ParasiteTiming.MOVE_SECONDS)
	elif _works >= ParasiteTiming.MAX_WORKS_PER_DOOR:
		_fail()
	else:
		var action := _choose_action(door)
		if action.is_empty():
			_fail()
		else:
			_start_work(door, action)


func _next_door() -> StringName:
	var room := get_room()
	var goal := get_goal()
	if goal.is_empty():
		return _first_door(_find_path(room, DESTINATION))
	var rooms := _rooms_of(goal)
	if rooms.has(room):
		return goal
	var best: Array = []
	for side: StringName in rooms:
		var path := _find_path(room, side)
		if not path.is_empty() and (best.is_empty() or path.size() < best.size()):
			best = path
	return _first_door(best)


## El estado de la puerta se consulta al llegar a ella: es lo que el parásito percibe.
func _choose_action(door: StringName) -> StringName:
	var options: Array[StringName] = [Ids.ACTION_OPEN, Ids.ACTION_BYPASS]
	if _ask(&"is_locked", [door]) == true:
		options.reverse()
	var fallback := &""
	for action in options:
		if not WorldActions.is_available(Ids.PARASITE, door, action):
			continue
		if _key(door, action) != _avoid:
			return action
		fallback = action
	return fallback


func _start_work(door: StringName, action: StringName) -> void:
	var key := _key(door, action)
	var difficulty := WorldActions.get_difficulty(door, action)
	var duration := ParasiteTiming.get_work_duration(
			difficulty, max_difficulty.call(), has_solved(door, action, difficulty))
	var partial: Dictionary = GameState.get_value(GameState.PARASITE, PARTIAL, {})
	var done := minf(partial.get(key, 0.0), duration * ParasiteTiming.MAX_RESUME)
	_set_partial(key, 0.0)
	_enter(State.WORK, door, action, duration, done)
	EventBus.parasite_task_started.emit(door, action, duration - done)


func _complete() -> void:
	match _state:
		State.MOVE:
			_complete_move()
		State.WORK:
			_complete_work()
		State.WAIT:
			_enter(State.PLAN)


func _complete_move() -> void:
	var door := _target
	var room := _other_side(door)
	if room.is_empty() or not _can_pass(door):
		_fail()
		return
	if door == get_goal():
		GameState.set_value(GameState.PARASITE, GOAL, &"")
	_reset_effort()
	GameState.set_value(GameState.PARASITE, ROOM, room)
	_enter(State.PLAN)
	ParasiteActivityLog.add(&"moved", room,
			"Hay huellas tuyas que llegan hasta {place}. No recuerdas haberlas dejado.")
	room_entered.emit(room)
	if room == DESTINATION:
		ParasiteActivityLog.add(&"destination", room,
				"Hay vaho reciente en el cristal de {place}. Tiene la forma de tu boca.")
		destination_reached.emit(room)


func _complete_work() -> void:
	var door := _target
	var action := _action
	var difficulty := WorldActions.get_difficulty(door, action)
	# Se abandona la tarea antes de actuar: la acción puede provocar un cambio de consciencia.
	_works += 1
	_enter(State.PLAN)
	var done := WorldActions.request(Ids.PARASITE, door, action)
	if done:
		_remember_solution(door, action, difficulty)
		if action == Ids.ACTION_BYPASS:
			ParasiteActivityLog.add(&"bypassed", door,
					"Tienes las uñas rotas y restos de cable entre los dedos. Alguien forzó {place}.")
		else:
			ParasiteActivityLog.add(&"opened", door,
					"El tirador de {place} conserva el calor de una mano. De la tuya.")
	var success := done or _can_pass(door)
	if not success and _state == State.PLAN:
		_avoid = _key(door, action)
		_fail()
	EventBus.parasite_task_finished.emit(door, action, success)


func _fail() -> void:
	_attempts += 1
	_works = 0
	if _attempts <= ParasiteTiming.MAX_RETRIES:
		_enter(State.WAIT, &"", &"", ParasiteTiming.RETRY_SECONDS * _attempts)
		return
	ParasiteActivityLog.add(&"blocked", get_room(),
			"En {place} hay marcas de golpes a la altura de tus puños. No encontró salida.")
	if not get_goal().is_empty():
		GameState.set_value(GameState.PARASITE, GOAL, &"")
		_reset_effort()
		_enter(State.PLAN)
		return
	_gave_up = true
	_enter(State.WAIT)
	EventBus.notification_requested.emit(
			"No hay salida. Todavía. Puedo quedarme muy quieto dentro de ti.", 5.0)


func _enter(state: State, target: StringName = &"", action: StringName = &"",
		duration: float = 0.0, elapsed: float = 0.0) -> void:
	_state = state
	_target = target
	_action = action
	_duration = duration
	_elapsed = elapsed
	save_task()


func _reset_effort() -> void:
	_attempts = 0
	_works = 0
	_avoid = ""
	_gave_up = false


func _remember_solution(door: StringName, action: StringName, difficulty: int) -> void:
	var solved: Dictionary = GameState.get_value(GameState.PARASITE, SOLVED, {})
	var levels: Array = solved.get_or_add(_key(door, action), [])
	if not levels.has(difficulty):
		levels.append(difficulty)
		GameState.set_value(GameState.PARASITE, SOLVED, solved)


func _set_partial(key: String, seconds: float) -> void:
	var partial: Dictionary = GameState.get_value(GameState.PARASITE, PARTIAL, {})
	if seconds > 0.0:
		partial[key] = seconds
	else:
		partial.erase(key)
	GameState.set_value(GameState.PARASITE, PARTIAL, partial)


func _key(target_id: StringName, action: StringName) -> String:
	return "%s/%s" % [target_id, action]


func _first_door(path: Array) -> StringName:
	return &"" if path.is_empty() else path[0]


## Habitación al otro lado de la puerta, o vacío si no da a la habitación actual.
func _other_side(door: StringName) -> StringName:
	var rooms := _rooms_of(door)
	if rooms.size() != 2 or not rooms.has(get_room()):
		return &""
	return rooms[1] if rooms[0] == get_room() else rooms[0]


func _can_pass(door: StringName) -> bool:
	return _ask(&"can_pass", [door]) == true


func _find_path(from: StringName, to: StringName) -> Array:
	var path: Variant = _ask(&"find_path", [from, to])
	return path if path is Array else []


func _rooms_of(door: StringName) -> Array:
	var rooms: Variant = _ask(&"get_rooms_of", [door])
	return rooms if rooms is Array else []


func _ask(method: StringName, arguments: Array) -> Variant:
	if not is_instance_valid(facility) or not facility.has_method(method):
		return null
	return facility.callv(method, arguments)
