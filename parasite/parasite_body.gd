class_name ParasiteBody
extends Node3D
## Representación opcional del cuerpo mientras lo usa el parásito. Solo visual: no decide nada.

## Posición local del cuerpo en cada habitación; la asigna el nivel.
@export var room_positions: Dictionary[StringName, Vector3] = {}


var _figure := ScientistFigure.new()
var _time := 0.0


func _ready() -> void:
	add_child(_figure)
	EventBus.host_changed.connect(_on_host_changed)
	EventBus.state_restored.connect(refresh)
	GameState.value_changed.connect(_on_value_changed)
	refresh()


func _process(delta: float) -> void:
	if visible:
		_time += delta
		_figure.pose_possessed(_time)


func set_room_positions(positions: Dictionary[StringName, Vector3]) -> void:
	room_positions = positions
	refresh()


func refresh() -> void:
	var room: StringName = ParasiteManager.get_room()
	visible = ConsciousnessManager.get_host() == Ids.PARASITE and room_positions.has(room)
	if visible:
		position = room_positions[room]


func _on_host_changed(_host: StringName, _reason: StringName) -> void:
	refresh()


func _on_value_changed(section: StringName, id: StringName, _value: Variant) -> void:
	if section == GameState.PARASITE and id == ParasiteAI.ROOM:
		refresh()
