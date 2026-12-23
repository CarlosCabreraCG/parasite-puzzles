class_name PursuitDream
extends DreamScene
## Visión del parásito persiguiendo al falso científico. La distancia refleja el progreso.
## Con setup(null) usa su propia cámara. No es un sueño que despierte a nadie: DreamManager no la inicia.

const TRACK_RADIUS := 24.0
const MAX_GAP := 16.0
const MIN_GAP := 1.3
const RUN_SPEED := 5.0

## Duración de la visión; 0 = no termina sola.
@export var vision_seconds := 6.0
## Desactivado, el progreso llega desde fuera con show_progress() (p. ej. en línea).
@export var follow_manager := true

var _parasite: ParasiteForm
var _scientist: Node3D
var _legs: Array[Node3D] = []
var _vision_camera: Camera3D
var _previous_camera: Camera3D
var _distance := 0.0
var _progress := 0.0
var _distracted := false
var _time := 0.0


func _exit_tree() -> void:
	super()
	if is_instance_valid(_previous_camera) and _previous_camera.is_inside_tree():
		_previous_camera.make_current()
	_previous_camera = null


## Con `new_player` null, la escena debe estar ya en el árbol.
func setup(new_player: Node3D) -> void:
	super(new_player)
	if new_player == null:
		_use_vision_camera()


func show_progress(progress: float, distracted: bool = false) -> void:
	_progress = clampf(progress, 0.0, 1.0)
	_distracted = distracted


func get_gap() -> float:
	return lerpf(MAX_GAP, MIN_GAP, _progress)


func _build() -> void:
	var stone := DreamShapes.material(Color(0.2, 0.22, 0.34))
	var glow := DreamShapes.material(Color(0.35, 0.5, 0.9), 1.0)
	var segments := 36
	for i in segments:
		var angle := TAU * i / segments
		var spot := _on_track(angle * TRACK_RADIUS)
		var slab := DreamShapes.solid_box(self, spot + Vector3.DOWN * 0.25, Vector3(6, 0.5, 4.8), stone)
		slab.rotation.y = angle
		if i % 3 == 0:
			var pillar := DreamShapes.box(self, spot * 0.82 + Vector3.UP * 2.0, Vector3(0.5, 5, 0.5), glow)
			pillar.rotation = Vector3(0.2, angle, 0.15 * (i % 4))
	_parasite = ParasiteForm.new()
	_parasite.agitation = 3.0
	add_child(_parasite)
	DreamShapes.light(_parasite, Vector3(0, 4, 1), Color(1.0, 0.3, 0.3), 9.0)
	_build_scientist()
	_vision_camera = Camera3D.new()
	_vision_camera.environment = make_environment()
	add_child(_vision_camera)
	_advance(0.0)


func _build_scientist() -> void:
	_scientist = Node3D.new()
	add_child(_scientist)
	var coat := DreamShapes.material(Color(0.9, 0.93, 1.0), 0.3)
	var skin := DreamShapes.material(Color(0.8, 0.62, 0.5))
	var trousers := DreamShapes.material(Color(0.15, 0.16, 0.22))
	DreamShapes.limb(_scientist, Vector3(0, 0.7, 0), Vector3(0, 1.5, 0), 0.34, 0.24, coat)
	DreamShapes.sphere(_scientist, Vector3(0, 1.75, 0), 0.2, skin)
	for side: float in [-1.0, 1.0]:
		DreamShapes.limb(_scientist, Vector3(side * 0.28, 1.4, 0), Vector3(side * 0.42, 0.9, -0.2),
				0.08, 0.06, coat)
		var hip := Node3D.new()
		hip.position = Vector3(side * 0.13, 0.75, 0)
		_scientist.add_child(hip)
		DreamShapes.limb(hip, Vector3(0, -0.75, 0), Vector3.ZERO, 0.07, 0.09, trousers)
		_legs.append(hip)
	DreamShapes.light(_scientist, Vector3(0, 3, 0), Color(0.7, 0.85, 1.0), 8.0)


func _advance(delta: float) -> void:
	if follow_manager:
		show_progress(DreamManager.get_pursuit_progress(), DreamManager.is_subconscious_distracted())
	_update_view(delta)
	_time += delta
	if vision_seconds > 0.0 and _time >= vision_seconds:
		_succeed(0.0)


func _update_view(delta: float) -> void:
	# Distraído, afloja el paso y mira a otro lado.
	var pace := 0.35 if _distracted else 1.0
	_distance += RUN_SPEED * pace * delta
	_set_runner(_scientist, _distance)
	if _distracted:
		_scientist.rotate_y(0.9)
	for i in _legs.size():
		_legs[i].rotation.x = sin(_distance * 2.5 + PI * i) * 0.6 * pace
	_set_runner(_parasite, _distance - get_gap())
	var eye := _on_track(_distance - get_gap() - 3.0) * 1.4 + Vector3.UP * 3.5
	var target := (_scientist.position + _parasite.position) * 0.5 + Vector3.UP * 1.2
	_vision_camera.transform = Transform3D(Basis.looking_at(target - eye), eye)


func _set_runner(runner: Node3D, distance: float) -> void:
	runner.position = _on_track(distance)
	runner.basis = Basis.looking_at(_on_track(distance + 0.5) - runner.position)


func _on_track(distance: float) -> Vector3:
	return Vector3.RIGHT.rotated(Vector3.UP, distance / TRACK_RADIUS) * TRACK_RADIUS


func _use_vision_camera() -> void:
	var current := get_viewport().get_camera_3d()
	if current != _vision_camera:
		_previous_camera = current
	_vision_camera.make_current()
