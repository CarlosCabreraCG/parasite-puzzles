class_name PressurePlate
extends Area3D
## Placa de suelo que activa una entrada de tipo PLATE mientras tiene encima una caja o un cuerpo.

const MODEL := preload("res://assets/models/pressure_plate.glb")
const SIZE := Vector3(0.9, 0.3, 0.9)
const PRESSED_DEPTH := 0.022
const WEIGHT_MASK := 2 | 8  # player, movable
const CHECK_SECONDS := 0.1

var mechanism_id: StringName
var component_id: StringName

var _wait := 0.0
var _model: Node3D


static func create(mechanism: StringName, component: StringName) -> PressurePlate:
	var plate := PressurePlate.new()
	plate.name = component
	plate.mechanism_id = mechanism
	plate.component_id = component
	return plate


func _ready() -> void:
	collision_layer = 0
	collision_mask = WEIGHT_MASK
	_model = MODEL.instantiate() as Node3D
	add_child(_model)
	var shape := BoxShape3D.new()
	shape.size = SIZE
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = SIZE.y * 0.5
	add_child(collision)
	PuzzleManager.mechanism_changed.connect(_on_mechanism_changed)
	EventBus.state_restored.connect(_refresh)
	_refresh()


## Se consulta en vez de esperar a body_entered: así también vale tras cargar o empezar partida.
func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or GameState.read_only or not PuzzleManager.has_mechanism(mechanism_id):
		return
	_wait = CHECK_SECONDS
	var pressed := has_overlapping_bodies()
	if PuzzleManager.is_component_active(mechanism_id, component_id) != pressed:
		PuzzleManager.set_input(mechanism_id, component_id, pressed)


func _on_mechanism_changed(id: StringName) -> void:
	if id == mechanism_id:
		_refresh()


func _refresh() -> void:
	_model.position.y = -PRESSED_DEPTH if PuzzleManager.is_component_active(mechanism_id, component_id) else 0.0
