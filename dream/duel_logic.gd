class_name DuelLogic
extends RefCounted
## Duelo contra la forma verdadera del parásito. Coordenadas locales de la arena, sobre el plano XZ.
## acechar -> avisar -> embestir -> (falla) expuesta -> acechar. Solo es vulnerable expuesta.

signal state_changed(state: State)
signal player_hit
signal damaged(health: int)

enum State { STALK, WARN, LUNGE, EXPOSED, DESTROYED }

const MAX_HEALTH := 3
const ARENA_RADIUS := 13.0
const START_POSITION := Vector3(0, 0, -7)
const STALK_DISTANCE := 7.0
const STALK_SPEED := 5.0
const LUNGE_SPEED := 17.0
const HIT_RADIUS := 1.3
## La dirección se fija antes de embestir para que esquivar sea justo.
const AIM_LOCK_SECONDS := 0.35
const DURATIONS := {
	State.STALK: 3.0, State.WARN: 1.2, State.LUNGE: 0.75, State.EXPOSED: 3.0,
}

var state := State.STALK
var health := MAX_HEALTH
var position := START_POSITION
var lunge_direction := Vector3.BACK
var time_left: float = DURATIONS[State.STALK]


func advance(delta: float, player_position: Vector3) -> void:
	var player := Vector3(player_position.x, 0.0, player_position.z)
	var remaining := delta
	while remaining > 0.0 and state != State.DESTROYED:
		var step := minf(remaining, time_left)
		remaining -= step
		if not _move(step, player):
			_enter(State.STALK)
			player_hit.emit()
			return
		time_left -= step
		if time_left <= 0.0:
			_enter(_next_state())


## Devuelve true si la luz la hiere. Cada exposición admite un único impacto.
func damage() -> bool:
	if state != State.EXPOSED:
		return false
	health -= 1
	_enter(State.DESTROYED if health <= 0 else State.STALK)
	damaged.emit(health)
	return true


func is_destroyed() -> bool:
	return state == State.DESTROYED


func to_dict() -> Dictionary:
	return {"health": health}


## Al cargar conserva las heridas y vuelve a acechar desde el principio.
func from_dict(data: Dictionary) -> void:
	health = clampi(data.get("health", MAX_HEALTH), 0, MAX_HEALTH)
	position = START_POSITION
	_enter(State.DESTROYED if health == 0 else State.STALK)


## Devuelve false si la embestida alcanza al jugador.
func _move(step: float, player: Vector3) -> bool:
	match state:
		State.STALK:
			var away := position - player
			away = Vector3.BACK if away.length() < 0.01 else away.normalized()
			var goal := player + away.rotated(Vector3.UP, 0.5) * STALK_DISTANCE
			position = position.move_toward(goal, STALK_SPEED * step).limit_length(ARENA_RADIUS)
		State.WARN:
			if time_left > AIM_LOCK_SECONDS and position.distance_to(player) > 0.01:
				lunge_direction = position.direction_to(player)
		State.LUNGE:
			var from := position
			position = (position + lunge_direction * LUNGE_SPEED * step).limit_length(ARENA_RADIUS)
			var closest := Geometry3D.get_closest_point_to_segment(player, from, position)
			return closest.distance_to(player) > HIT_RADIUS
	return true


func _next_state() -> State:
	match state:
		State.STALK:
			return State.WARN
		State.WARN:
			return State.LUNGE
		State.LUNGE:
			return State.EXPOSED
	return State.STALK


func _enter(next: State) -> void:
	state = next
	time_left = DURATIONS.get(next, 0.0)
	# Herida, acecha menos tiempo.
	if next == State.STALK:
		time_left -= 0.6 * (MAX_HEALTH - health)
	state_changed.emit(next)
