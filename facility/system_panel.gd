class_name SystemPanel
extends StaticBody3D
## Interruptor de pared de un sistema de seguridad. Su frente es +Z.

const SIZE := Vector3(0.4, 0.5, 0.08)
const TITLES := {
	Ids.SYSTEM_LOCKDOWN: "Confinamiento",
	Ids.SYSTEM_DECON: "Descontaminación",
}

var _system: StringName
var _interactable := Interactable.new()
var _material := StandardMaterial3D.new()


static func create(system: StringName) -> SystemPanel:
	var panel := SystemPanel.new()
	panel._system = system
	panel.name = "panel_%s" % system
	return panel


func _ready() -> void:
	collision_layer = 1 | 4  # world, interactable
	collision_mask = 0
	var mesh := BoxMesh.new()
	mesh.size = SIZE
	mesh.material = _material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	add_child(instance)
	var shape := BoxShape3D.new()
	shape.size = SIZE
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)
	add_child(RoomBuilder.create_label(TITLES[_system], Vector3(0, 0.38, 0), 0.0))
	_interactable.name = "Interactable"
	_interactable.target_id = _system
	_interactable.action = Ids.ACTION_TOGGLE
	add_child(_interactable)
	GameState.value_changed.connect(_on_value_changed)
	EventBus.state_restored.connect(_refresh)
	_refresh()


func _on_value_changed(section: StringName, id: StringName, _value: Variant) -> void:
	if section == GameState.SECTORS and id == _system:
		_refresh()


func _refresh() -> void:
	var active := FacilityManager.is_system_active(_system)
	_interactable.prompt = "%s %s" % ["Desactivar" if active else "Activar", TITLES[_system].to_lower()]
	_material.albedo_color = Color(0.9, 0.2, 0.15) if active else Color(0.2, 0.35, 0.4)
