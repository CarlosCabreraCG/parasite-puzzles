class_name DreamHunt
extends RefCounted
## Caza onírica online: el jugador parásito persigue al falso científico por el anillo de PursuitDream.
## Corre en el anfitrión y no conoce escenas. El tope máximo lo pone el reloj de DreamManager.

const RADIUS := PursuitDream.TRACK_RADIUS
## Fracción del tiempo de persecución antes de la cual no hay captura posible.
const MIN_FRACTION := 0.3
const CATCH_DISTANCE := 1.8
const START_GAP := 24.0
const LANE_HALF := 2.6
const START_POSITION := Vector3(RADIUS, 0.1, 6.0)

const RUN_SPEED := 5.2
const RELAXED_SPEED := 3.6
const DISTRACTED_SPEED := 1.2
## Por encima de esta distancia el falso científico afloja: nunca se pierde del todo.
const RELAXED_GAP := 32.0
const TURN_GAP := 14.0
## Lo que avanza de golpe si lo tocan demasiado pronto.
const SLIP_DISTANCE := 18.0

const DROP_SECONDS := 6.0
const MAX_OBSTACLES := 6
const OBSTACLE_SIZE := Vector3(3.0, 1.6, 0.8)
const OBSTACLE_OFFSET := 1.5
const OBSTACLE_CLEARANCE := 4.0

const MAX_HUNTER_SPEED := 7.0
const HUNTER_SLACK := 1.5
const MAX_SILENCE := 3.0

var prey_angle := 0.0
var direction := 1.0
var distracted := false
var hunter := START_POSITION
## Ángulo y lado (-1 interior, 1 exterior) de cada obstáculo.
var obstacles: Array[Vector2] = []

var _drop_left := DROP_SECONDS
var _side := 1.0
var _silence := 0.0


func _init() -> void:
	reset()


func reset() -> void:
	hunter = START_POSITION
	prey_angle = angle_of(hunter) + START_GAP / RADIUS
	direction = 1.0
	distracted = false
	obstacles.clear()
	_drop_left = DROP_SECONDS
	_silence = 0.0


## `can_catch` es falso antes del tiempo mínimo. Devuelve true cuando el parásito lo alcanza.
func advance(delta: float, is_distracted: bool, can_catch: bool) -> bool:
	_silence = minf(_silence + delta, MAX_SILENCE)
	distracted = is_distracted
	var gap := get_gap()
	if absf(gap) < TURN_GAP and not is_zero_approx(gap):
		direction = signf(gap)
	var speed := RUN_SPEED
	if distracted:
		speed = DISTRACTED_SPEED
	elif absf(gap) > RELAXED_GAP:
		speed = RELAXED_SPEED
	prey_angle = wrapf(prey_angle + direction * speed * delta / RADIUS, -PI, PI)
	if not distracted:
		_advance_obstacles(delta)
	if hunter.distance_to(position_at(prey_angle)) > CATCH_DISTANCE:
		return false
	if can_catch:
		return true
	prey_angle = wrapf(prey_angle + direction * SLIP_DISTANCE / RADIUS, -PI, PI)
	return false


## Distancia por el anillo hasta el falso científico; el signo indica el sentido.
func get_gap() -> float:
	return wrapf(prey_angle - angle_of(hunter), -PI, PI) * RADIUS


## Valida la posición (local al sueño) que envía el cliente. Falso si no es creíble.
func move_hunter(position: Vector3) -> bool:
	if not position.is_finite() or position.y < -1.0 or position.y > 3.0:
		return false
	if absf(Vector2(position.x, position.z).length() - RADIUS) > LANE_HALF + 0.3:
		return false
	if position.distance_to(hunter) > MAX_HUNTER_SPEED * _silence + HUNTER_SLACK:
		return false
	for obstacle in obstacles:
		if _is_inside(position, obstacle):
			return false
	hunter = position
	_silence = 0.0
	return true


static func position_at(angle: float, radius: float = RADIUS) -> Vector3:
	return Vector3.RIGHT.rotated(Vector3.UP, angle) * radius


static func angle_of(position: Vector3) -> float:
	return atan2(-position.z, position.x)


static func obstacle_transform(obstacle: Vector2) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, obstacle.x),
			position_at(obstacle.x, RADIUS + obstacle.y * OBSTACLE_OFFSET)
			+ Vector3.UP * OBSTACLE_SIZE.y * 0.5)


## Instantánea para el cliente: ángulo, sentido, distracción y pares ángulo/lado.
func pack() -> PackedFloat32Array:
	var data := PackedFloat32Array([prey_angle, direction, 1.0 if distracted else 0.0])
	for obstacle in obstacles:
		data.append(obstacle.x)
		data.append(obstacle.y)
	return data


func unpack(data: PackedFloat32Array) -> void:
	if data.size() < 3 or data.size() % 2 == 0 or data.size() > 3 + MAX_OBSTACLES * 2:
		return
	prey_angle = data[0]
	direction = data[1]
	distracted = data[2] > 0.5
	obstacles.clear()
	for i in range(3, data.size(), 2):
		obstacles.append(Vector2(data[i], data[i + 1]))


func _advance_obstacles(delta: float) -> void:
	_drop_left -= delta
	if _drop_left > 0.0:
		return
	_drop_left = DROP_SECONDS
	_side = -_side
	# Nunca encima del parásito: quedaría atrapado dentro.
	if hunter.distance_to(position_at(prey_angle)) < OBSTACLE_CLEARANCE:
		return
	obstacles.append(Vector2(prey_angle, _side))
	if obstacles.size() > MAX_OBSTACLES:
		obstacles.pop_front()


## El cliente ya choca con ellos; aquí solo se rechaza lo evidente.
func _is_inside(position: Vector3, obstacle: Vector2) -> bool:
	var local := obstacle_transform(obstacle).affine_inverse() * position
	return absf(local.x) < OBSTACLE_SIZE.x * 0.5 and absf(local.z) < OBSTACLE_SIZE.z * 0.5
