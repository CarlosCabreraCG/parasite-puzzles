class_name ParasiteForm
extends Node3D
## Forma verdadera del parásito: torso arqueado, demasiadas patas y ojos desparejados. Mira hacia -Z.
## Las piezas con nombre y sus bisagras vienen de tools/blender/parasite.py.

const MODEL := preload("res://assets/models/parasite.glb")
const LEG_COUNT := 8
const RIB_OPENING := 1.35

var agitation := 1.0

var _eyes := DreamShapes.material(Color(1.0, 0.15, 0.1), 3.0)
var _core := DreamShapes.material(Color(0.25, 0.05, 0.3), 0.5)
var _legs: Array[Node3D] = []
var _core_mesh: MeshInstance3D
var _core_rest: Vector3
var _ribs_left: Node3D
var _ribs_right: Node3D
var _openness := 0.0
var _time := 0.0


func _ready() -> void:
	var model := MODEL.instantiate() as Node3D
	add_child(model)
	(model.get_node("Eyes") as MeshInstance3D).material_override = _eyes
	_core_mesh = model.get_node("Core")
	_core_mesh.material_override = _core
	_core_rest = _core_mesh.position
	_ribs_left = model.get_node("RibsL")
	_ribs_right = model.get_node("RibsR")
	for i in LEG_COUNT:
		_legs.append(model.get_node("Leg%d" % i) as Node3D)


func _process(delta: float) -> void:
	_time += delta * agitation
	for i in _legs.size():
		_legs[i].rotation.x = sin(_time * 5.0 + i * 1.9) * 0.18
	_core_mesh.scale = Vector3.ONE * (1.0 + sin(_time * 4.0) * 0.08)
	# Las costillas respiran apenas; al exponerse se abren del todo.
	var spread := _openness * RIB_OPENING + sin(_time * 4.0) * 0.04
	_ribs_left.rotation.y = spread
	_ribs_right.rotation.y = -spread


## openness 0 = replegada, 1 = núcleo totalmente expuesto.
func set_look(eye_color: Color, core_color: Color, core_glow: float, openness: float) -> void:
	DreamShapes.paint(_eyes, eye_color, 3.0)
	DreamShapes.paint(_core, core_color, core_glow)
	_openness = openness
	_core_mesh.position = _core_rest + Vector3.FORWARD * openness * 0.45
	for i in _legs.size():
		_legs[i].rotation.z = (-1.0 if i % 2 == 0 else 1.0) * openness * 0.35
