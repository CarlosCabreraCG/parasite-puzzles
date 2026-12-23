class_name ManipulationSystem
extends Node3D
## Agarra, mueve, suelta y lanza RigidBody3D de la capa "movable".

signal object_grabbed(body: RigidBody3D)
signal object_released(body: RigidBody3D)
## &"grab" si se puede agarrar lo que se mira, &"held" si se lleva algo, &"" en otro caso.
signal hint_changed(hint: StringName)

const MOVABLE_LAYER := 4
const FOLLOW_GAIN := 12.0
const MAX_FOLLOW_SPEED := 8.0
const BREAK_DISTANCE := 1.8
const MIN_CARRIER_DISTANCE := 1.1

@export var ray: InteractionSystem
@export var hold_distance := 1.7
@export var throw_speed := 4.5
@export var max_mass := 60.0

var actor: StringName = Ids.SCIENTIST
var active := true:
	set(value):
		active = value
		if not active:
			release()
var carrier: PhysicsBody3D
var held: RigidBody3D

var _hint: StringName
var _gravity_scale := 1.0


func _ready() -> void:
	EventBus.state_restored.connect(release)
	EventBus.host_change_started.connect(
			func(_from: StringName, _to: StringName, _reason: StringName) -> void: release())


func _exit_tree() -> void:
	release()


func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event.is_action_pressed(&"primary_action"):
		if held != null:
			release()
		else:
			try_grab(ray.get_target() as RigidBody3D)
	elif event.is_action_pressed(&"secondary_action"):
		throw_held()


func _physics_process(delta: float) -> void:
	if held != null:
		_carry(delta)
	var hint: StringName = &""
	if held != null:
		hint = &"held"
	elif active and can_grab(ray.get_target() as RigidBody3D):
		hint = &"grab"
	if hint != _hint:
		_hint = hint
		hint_changed.emit(hint)


func can_grab(body: RigidBody3D) -> bool:
	if body == null or not _is_movable(body) or body.mass > max_mass:
		return false
	var movable := body as MovableObject
	if movable != null:
		return WorldActions.is_available(actor, movable.object_id, MovableObject.ACTION_MOVE)
	return ConsciousnessManager.can_act(actor)


func try_grab(body: RigidBody3D) -> bool:
	if not active or held != null or not can_grab(body):
		return false
	var movable := body as MovableObject
	if movable != null \
			and not WorldActions.request(actor, movable.object_id, MovableObject.ACTION_MOVE):
		return false
	held = body
	_gravity_scale = body.gravity_scale
	body.gravity_scale = 0.0
	body.sleeping = false
	body.tree_exiting.connect(release)
	if carrier != null:
		body.add_collision_exception_with(carrier)
	object_grabbed.emit(body)
	return true


func release() -> void:
	if held == null:
		return
	var body := held
	held = null
	body.tree_exiting.disconnect(release)
	body.gravity_scale = _gravity_scale
	body.sleeping = false
	if carrier != null:
		body.remove_collision_exception_with(carrier)
	object_released.emit(body)


func throw_held() -> bool:
	if held == null or not ConsciousnessManager.can_act(actor):
		return false
	var body := held
	release()
	body.linear_velocity = -global_basis.z * throw_speed
	return true


func _carry(delta: float) -> void:
	if not _is_movable(held) or not ConsciousnessManager.can_act(actor):
		release()
		return
	var offset := _hold_point() - held.global_position
	if offset.length() > BREAK_DISTANCE:
		release()
		return
	held.linear_velocity = (offset * FOLLOW_GAIN).limit_length(MAX_FOLLOW_SPEED)
	held.angular_velocity = held.angular_velocity.lerp(Vector3.ZERO, minf(10.0 * delta, 1.0))


## Al mirar abajo o arriba mantiene el objeto fuera del cuerpo del jugador.
func _hold_point() -> Vector3:
	var offset := -global_basis.z * hold_distance
	var flat := Vector3(offset.x, 0.0, offset.z)
	if carrier != null and flat.length() < MIN_CARRIER_DISTANCE:
		flat = -carrier.global_basis.z * MIN_CARRIER_DISTANCE
	return global_position + Vector3(flat.x, offset.y, flat.z)


func _is_movable(body: RigidBody3D) -> bool:
	return body.get_collision_layer_value(MOVABLE_LAYER) and not body.freeze
