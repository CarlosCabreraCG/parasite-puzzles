class_name FirstPersonController
extends CharacterBody3D
## Movimiento en primera persona. Sirve para el mundo físico y, con dream_mode, para el onírico.

const STAND_HEIGHT := 1.8
const CROUCH_HEIGHT := 1.0
const EYE_OFFSET := 0.15
const MAX_PITCH := deg_to_rad(88.0)
const HEADROOM_MARGIN := 0.05

@export var actor: StringName = Ids.SCIENTIST
## En el sueño el jugador se mueve sin controlar el cuerpo y no puede tocar el mundo físico.
@export var dream_mode := false
@export var input_enabled := true
@export var capture_mouse := true
@export var walk_speed := 3.2
@export var sprint_speed := 5.5
@export var crouch_speed := 1.6
@export var acceleration := 12.0
@export var mouse_sensitivity := 0.0025

var is_crouching := false

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _capsule: CapsuleShape3D

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera
@onready var interaction: InteractionSystem = $Head/Camera/InteractionSystem
@onready var manipulation: ManipulationSystem = $Head/Camera/ManipulationSystem
@onready var _collision: CollisionShape3D = $Collision


func _ready() -> void:
	add_to_group(&"player")
	_capsule = _collision.shape.duplicate()
	_collision.shape = _capsule
	interaction.add_exception(self)
	manipulation.carrier = self
	_apply_height()
	head.position.y = _eye_height()
	_sync_systems()
	if capture_mouse:
		ModalStack.request_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and is_input_active():
		rotate_view(motion.relative)


func _physics_process(delta: float) -> void:
	_sync_systems()
	var active := is_input_active()
	set_crouching(active and Input.is_action_pressed(&"crouch"))
	head.position.y = move_toward(head.position.y, _eye_height(), 5.0 * delta)

	var input := Vector2.ZERO
	if active:
		input = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var speed := walk_speed
	if is_crouching:
		speed = crouch_speed
	elif active and Input.is_action_pressed(&"sprint"):
		speed = sprint_speed
	var target := global_basis * Vector3(input.x, 0.0, input.y) * speed
	velocity.x = move_toward(velocity.x, target.x, acceleration * speed * delta)
	velocity.z = move_toward(velocity.z, target.z, acceleration * speed * delta)
	if not is_on_floor():
		velocity.y -= _gravity * delta
	move_and_slide()


## Falso con un panel abierto, con la entrada desactivada o si otra consciencia controla el cuerpo.
func is_input_active() -> bool:
	return input_enabled and not ModalStack.is_open() \
			and (dream_mode or ConsciousnessManager.can_act(actor))


func rotate_view(relative: Vector2) -> void:
	rotate_y(-relative.x * mouse_sensitivity)
	head.rotation.x = clampf(head.rotation.x - relative.y * mouse_sensitivity, -MAX_PITCH, MAX_PITCH)


## Coloca los pies en `new_position` (global). Ángulos en radianes; yaw 0 mira hacia -Z.
func set_pose(new_position: Vector3, yaw: float = 0.0, pitch: float = 0.0) -> void:
	manipulation.release()
	global_position = new_position
	global_rotation = Vector3(0.0, yaw, 0.0)
	head.rotation.x = clampf(pitch, -MAX_PITCH, MAX_PITCH)
	velocity = Vector3.ZERO


func get_pose() -> Dictionary:
	return {"position": global_position, "yaw": global_rotation.y, "pitch": head.rotation.x}


## Al levantarse comprueba el techo: si no cabe, sigue agachado y devuelve false.
func set_crouching(crouch: bool) -> bool:
	if crouch == is_crouching:
		return true
	if not crouch and not has_headroom():
		return false
	is_crouching = crouch
	_apply_height()
	return true


func has_headroom() -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = _capsule.radius - HEADROOM_MARGIN
	shape.height = STAND_HEIGHT - HEADROOM_MARGIN * 2.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY,
			global_position + Vector3.UP * (STAND_HEIGHT * 0.5 + HEADROOM_MARGIN))
	query.collision_mask = collision_mask
	var excluded: Array[RID] = [get_rid()]
	if manipulation.held != null:
		excluded.append(manipulation.held.get_rid())
	query.exclude = excluded
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _sync_systems() -> void:
	var active := is_input_active()
	interaction.actor = actor
	interaction.dream_mode = dream_mode
	interaction.active = active
	manipulation.actor = actor
	manipulation.active = active and not dream_mode


func _eye_height() -> float:
	return (CROUCH_HEIGHT if is_crouching else STAND_HEIGHT) - EYE_OFFSET


func _apply_height() -> void:
	_capsule.height = CROUCH_HEIGHT if is_crouching else STAND_HEIGHT
	_collision.position.y = _capsule.height * 0.5
