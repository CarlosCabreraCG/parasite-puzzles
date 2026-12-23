class_name LightMirror
extends StaticBody3D
## Espejo de dos caras sobre un poste. Cada uso lo gira 45 grados; la orientación se guarda en
## GameState.OBJECTS[mirror_id]["step"].

const MODEL := preload("res://assets/models/light_mirror.glb")
const BASE_MODEL := preload("res://assets/models/mirror_base.glb")
const STEPS := 4
const TURN_SECONDS := 0.25

var mirror_id: StringName
var initial_step := 0

var _head: Node3D
var _tween: Tween


static func create(id: StringName, step: int) -> LightMirror:
	var mirror := LightMirror.new()
	mirror.mirror_id = id
	mirror.name = id
	mirror.initial_step = step
	return mirror


func _ready() -> void:
	collision_layer = 1 | 4  # world, interactable
	collision_mask = 0
	add_child(BASE_MODEL.instantiate())
	_head = MODEL.instantiate() as Node3D
	add_child(_head)
	var shape := CylinderShape3D.new()
	shape.radius = 0.24
	shape.height = 1.2
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.6
	add_child(collision)
	var interactable := Interactable.new()
	interactable.name = "Interactable"
	interactable.target_id = mirror_id
	interactable.prompt = "Girar espejo"
	add_child(interactable)
	WorldActions.register(mirror_id, Ids.ACTION_TOGGLE, _on_turned, 1)
	GameState.value_changed.connect(_on_value_changed)
	EventBus.state_restored.connect(_refresh.bind(false))
	_refresh(false)


func get_step() -> int:
	return int(GameState.get_value(GameState.OBJECTS, mirror_id, {}).get("step", initial_step))


## Dirección en la que sale un haz que llega con `direction`.
func reflect(direction: Vector3) -> Vector3:
	var normal := global_basis * (Basis(Vector3.UP, get_step() * PI / STEPS) * Vector3.BACK)
	return direction.bounce(normal)


func _on_turned(_actor: StringName, _params: Dictionary) -> bool:
	GameState.set_value(GameState.OBJECTS, mirror_id, {"step": (get_step() + 1) % STEPS})
	return true


func _on_value_changed(section: StringName, id: StringName, _value: Variant) -> void:
	if section == GameState.OBJECTS and id == mirror_id:
		_refresh(true)


func _refresh(animated: bool) -> void:
	if _tween != null:
		_tween.kill()
	var angle := get_step() * PI / STEPS
	if not animated:
		_head.rotation.y = angle
		return
	# Las dos caras son iguales: siempre avanza, aunque el paso vuelva a cero.
	while angle < _head.rotation.y - 0.01:
		angle += PI
	_tween = create_tween()
	_tween.tween_property(_head, "rotation:y", angle, TURN_SECONDS)
	_tween.tween_callback(func() -> void: _head.rotation.y = fposmod(angle, PI))
