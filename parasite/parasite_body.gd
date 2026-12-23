class_name ParasiteBody
extends Node3D
## Representación opcional del cuerpo mientras lo usa el parásito. Solo visual: no decide nada.

## Posición local del cuerpo en cada habitación; la asigna el nivel.
@export var room_positions: Dictionary[StringName, Vector3] = {}


func _ready() -> void:
	_add_part(CapsuleMesh.new(), Vector3(0.0, 0.7, 0.0), Vector3(0.6, 0.7, 0.6))
	_add_part(SphereMesh.new(), Vector3(0.0, 1.6, 0.1), Vector3(0.35, 0.4, 0.35))
	EventBus.host_changed.connect(_on_host_changed)
	EventBus.state_restored.connect(refresh)
	GameState.value_changed.connect(_on_value_changed)
	refresh()


func set_room_positions(positions: Dictionary[StringName, Vector3]) -> void:
	room_positions = positions
	refresh()


func refresh() -> void:
	var room: StringName = ParasiteManager.get_room()
	visible = ConsciousnessManager.get_host() == Ids.PARASITE and room_positions.has(room)
	if visible:
		position = room_positions[room]


func _add_part(mesh: PrimitiveMesh, offset: Vector3, size: Vector3) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = offset
	part.scale = size
	add_child(part)


func _on_host_changed(_host: StringName, _reason: StringName) -> void:
	refresh()


func _on_value_changed(section: StringName, id: StringName, _value: Variant) -> void:
	if section == GameState.PARASITE and id == ParasiteAI.ROOM:
		refresh()
