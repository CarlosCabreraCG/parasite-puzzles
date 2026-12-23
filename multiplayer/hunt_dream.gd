class_name HuntDream
extends PursuitDream
## Sueño del jugador parásito mientras el científico está despierto. Solo muestra lo que decide el anfitrión.

const LANE := DreamHunt.LANE_HALF - 0.1
const SMOOTHING := 12.0
## Radianes a partir de los cuales un salto es una escabullida y no se interpola.
const JUMP := 0.5
const BEACON_SIZE := Vector3(0.12, 30.0, 0.12)

var hunt: DreamHunt = SessionManager.hunt

var _shown_angle := 0.0
var _bodies: Dictionary[Vector2, StaticBody3D] = {}
var _barrier := DreamShapes.material(Color(0.75, 0.35, 0.3), 0.6)


func _build() -> void:
	_shown_angle = hunt.prey_angle
	super()
	_parasite.visible = false
	# Haz de luz sobre la presa: el anillo es curvo y sin él no se sabe hacia dónde correr.
	DreamShapes.box(_scientist, Vector3.UP * (BEACON_SIZE.y * 0.5 + 2.2), BEACON_SIZE,
			DreamShapes.material(Color(0.75, 0.9, 1.0), 3.0))


func _advance(delta: float) -> void:
	_time += delta
	var turn := wrapf(hunt.prey_angle - _shown_angle, -PI, PI)
	var weight := minf(SMOOTHING * delta, 1.0) if absf(turn) < JUMP else 1.0
	_shown_angle = wrapf(_shown_angle + turn * weight, -PI, PI)
	_set_runner(_scientist, _shown_angle * TRACK_RADIUS)
	if hunt.direction < 0.0:
		_scientist.rotate_y(PI)
	if hunt.distracted:
		_scientist.rotate_y(0.9)
	var pace := 0.35 if hunt.distracted else 1.0
	for i in _legs.size():
		_legs[i].rotation.x = sin(_time * 12.0 * pace + PI * i) * 0.6 * pace
	_refresh_obstacles()
	_keep_on_track()


func _refresh_obstacles() -> void:
	for key: Vector2 in _bodies.keys():
		if not hunt.obstacles.has(key):
			_bodies[key].queue_free()
			_bodies.erase(key)
	for obstacle in hunt.obstacles:
		if not _bodies.has(obstacle):
			var body := DreamShapes.solid_box(self, Vector3.ZERO, DreamHunt.OBSTACLE_SIZE, _barrier)
			body.transform = DreamHunt.obstacle_transform(obstacle)
			_bodies[obstacle] = body


func _keep_on_track() -> void:
	if not is_instance_valid(player):
		return
	var local := to_local(player.global_position)
	var flat := Vector2(local.x, local.z)
	var radius := clampf(flat.length(), TRACK_RADIUS - LANE, TRACK_RADIUS + LANE)
	if flat.is_zero_approx() or is_equal_approx(radius, flat.length()):
		return
	flat = flat.normalized() * radius
	player.global_position = to_global(Vector3(flat.x, local.y, flat.y))
