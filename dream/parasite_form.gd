class_name ParasiteForm
extends Node3D
## Forma verdadera del parásito: torso arqueado, demasiadas patas y ojos desparejados. Mira hacia -Z.

const LEG_COUNT := 8

var agitation := 1.0

var _flesh := DreamShapes.material(Color(0.07, 0.03, 0.09))
var _eyes := DreamShapes.material(Color(1.0, 0.15, 0.1), 3.0)
var _core := DreamShapes.material(Color(0.25, 0.05, 0.3), 0.5)
var _legs: Array[Node3D] = []
var _core_mesh: MeshInstance3D
var _time := 0.0


func _ready() -> void:
	DreamShapes.limb(self, Vector3(0, 1.1, 0.7), Vector3(0, 2.3, -0.1), 0.25, 0.55, _flesh)
	DreamShapes.limb(self, Vector3(0, 2.3, -0.1), Vector3(0, 2.9, -0.9), 0.5, 0.18, _flesh)
	var skull := DreamShapes.sphere(self, Vector3(0, 2.95, -1.0), 0.32, _flesh)
	skull.scale = Vector3(0.8, 0.75, 1.7)
	for eye: Vector4 in [Vector4(-0.17, 3.08, -1.4, 0.07), Vector4(0.15, 3.0, -1.44, 0.1),
			Vector4(0.03, 3.17, -1.32, 0.05), Vector4(-0.07, 2.9, -1.5, 0.04)]:
		DreamShapes.sphere(self, Vector3(eye.x, eye.y, eye.z), eye.w, _eyes)
	_core_mesh = DreamShapes.sphere(self, Vector3(0, 2.0, -0.4), 0.38, _core)
	for i in LEG_COUNT:
		_add_leg(i)


func _process(delta: float) -> void:
	_time += delta * agitation
	for i in _legs.size():
		_legs[i].rotation.x = sin(_time * 5.0 + i * 1.9) * 0.18
	_core_mesh.scale = Vector3.ONE * (1.0 + sin(_time * 4.0) * 0.08)


## openness 0 = replegada, 1 = núcleo totalmente expuesto.
func set_look(eye_color: Color, core_color: Color, core_glow: float, openness: float) -> void:
	DreamShapes.paint(_eyes, eye_color, 3.0)
	DreamShapes.paint(_core, core_color, core_glow)
	_core_mesh.position = Vector3(0, 2.0, -0.4 - openness * 0.45)
	for i in _legs.size():
		_legs[i].rotation.z = (-1.0 if i % 2 == 0 else 1.0) * openness * 0.35


func _add_leg(index: int) -> void:
	var side := -1.0 if index % 2 == 0 else 1.0
	var row := floori(index / 2.0)
	var leg := Node3D.new()
	leg.position = Vector3(side * 0.25, 1.8, 0.4 - row * 0.3)
	add_child(leg)
	_legs.append(leg)
	var knee := Vector3(side * (1.0 + row * 0.12), 0.9, 0.9 - row * 0.75)
	var foot := Vector3(side * (1.5 + row * 0.1), -1.8, 1.4 - row * 1.1)
	DreamShapes.limb(leg, Vector3.ZERO, knee, 0.11, 0.07, _flesh)
	DreamShapes.limb(leg, knee, foot, 0.07, 0.015, _flesh)
