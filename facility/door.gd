class_name FacilityDoor
extends Node3D
## Vista de una puerta: refleja GameState y ofrece las acciones según su estado.
## Origen en el suelo, en el centro del hueco; -Z local mira al lado interior (rooms[1]).

const SLIDE_SECONDS := 0.45
const OCCUPANT_MASK := 2 | 8  # player, movable
const COLOR_OPEN := Color(0.15, 1.0, 0.3)
const COLOR_LOCKED := Color(1.0, 0.12, 0.1)
const COLOR_OFF := Color(0.08, 0.08, 0.08)
const LOCK_TEXTS := {
	&"lockdown": "Bloqueada: confinamiento activo",
	&"requested": "Bloqueada",
	&"mechanism": "Bloqueada por su mecanismo",
	&"cycle": "Bloqueada: descontaminando",
}

@export var door_id: StringName
## Si queda vacía se usa la de FacilityLayout.
@export var config: Dictionary = {}

var _tween: Tween
var _light_material := StandardMaterial3D.new()

@onready var _leaf: MeshInstance3D = $Leaf
@onready var _blocker_shape: CollisionShape3D = $Blocker/Shape
@onready var _lever: Interactable = $Lever/Interactable
@onready var _glow: OmniLight3D = $Glow
@onready var _controls: Array[Interactable] = [
	$Blocker/Interactable, $PanelFront/Interactable, $PanelBack/Interactable,
]


func _ready() -> void:
	set_physics_process(false)
	($LightFront as MeshInstance3D).material_override = _light_material
	($LightBack as MeshInstance3D).material_override = _light_material
	if door_id.is_empty():
		push_error("FacilityDoor sin door_id")
		return
	if config.is_empty():
		config = FacilityLayout.DOORS.get(door_id, {})
	FacilityManager.register_door(door_id, config)
	for control in _controls:
		control.target_id = door_id
	_lever.target_id = door_id
	_lever.action = Ids.ACTION_BYPASS
	EventBus.door_changed.connect(_on_door_changed)
	EventBus.state_restored.connect(_refresh)
	_refresh()
	_tween.custom_step(SLIDE_SECONDS * 2.0)


## Verdadero cuando el hueco no tiene colisión.
func is_passable() -> bool:
	return _blocker_shape.disabled


## Solo activo mientras espera a que el hueco quede libre para cerrar.
func _physics_process(_delta: float) -> void:
	if not _is_occupied():
		set_physics_process(false)
		_blocker_shape.disabled = false
		_slide_to(0.0)


func _on_door_changed(id: StringName) -> void:
	if id == door_id:
		_refresh()


func _refresh() -> void:
	_refresh_controls()
	_refresh_light()
	if FacilityManager.is_open(door_id):
		set_physics_process(false)
		_slide_to(-FacilityLayout.DOOR_WIDTH)
		_tween.tween_callback(_blocker_shape.set_disabled.bind(true))
	elif is_passable():
		set_physics_process(true)
	else:
		_slide_to(0.0)


func _refresh_controls() -> void:
	var open := FacilityManager.is_open(door_id)
	for control in _controls:
		control.action = Ids.ACTION_CLOSE if open else Ids.ACTION_OPEN
		control.prompt = _get_prompt(open)
	var needs_lever := not open and \
			(FacilityManager.is_locked(door_id) or not FacilityManager.is_powered(door_id))
	_lever.prompt = "Accionar palanca de emergencia" if needs_lever else "Palanca de emergencia (en reposo)"


func _get_prompt(open: bool) -> String:
	if open:
		return "Cerrar puerta"
	if not FacilityManager.is_powered(door_id):
		return "Sin energía"
	if FacilityManager.is_locked(door_id):
		return LOCK_TEXTS.get(FacilityManager.get_lock_reason(door_id), "Bloqueada")
	return "Abrir puerta"


func _refresh_light() -> void:
	var powered := FacilityManager.is_powered(door_id)
	var color := COLOR_LOCKED if FacilityManager.is_locked(door_id) else COLOR_OPEN
	_light_material.albedo_color = color if powered else COLOR_OFF
	_light_material.emission_enabled = powered
	_light_material.emission = color
	_glow.visible = powered
	_glow.light_color = color


func _slide_to(x: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_leaf, "position:x", x, SLIDE_SECONDS)


func _is_occupied() -> bool:
	var shape := BoxShape3D.new()
	shape.size = Vector3(FacilityLayout.DOOR_WIDTH, FacilityLayout.DOOR_HEIGHT, 0.3)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = global_transform.translated_local(Vector3.UP * FacilityLayout.DOOR_HEIGHT * 0.5)
	query.collision_mask = OCCUPANT_MASK
	return not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()
