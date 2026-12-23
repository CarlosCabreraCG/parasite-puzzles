class_name PuzzleSource
extends StaticBody3D
## Representación física de una fuente. PuzzleManager registra su acción en WorldActions; aquí solo
## se apunta a ella y se refleja el estado. La forma visible depende del tipo de componente.

const _COLOR_ON := Color(0.35, 0.85, 0.45)
const _COLOR_OFF := Color(0.85, 0.35, 0.3)
const _COLOR_MISSING := Color(0.25, 0.25, 0.25)

@export var mechanism_id: StringName:
	set(value):
		mechanism_id = value
		if is_node_ready():
			refresh()
@export var component_id: StringName:
	set(value):
		component_id = value
		if is_node_ready():
			refresh()

var _lamp_material := StandardMaterial3D.new()

@onready var _interactable: Interactable = $Interactable
@onready var _lamp: MeshInstance3D = $Lamp
@onready var _label: Label3D = $Label
@onready var _lever: Node3D = $Lever
@onready var _wheel: Node3D = $Wheel
@onready var _socket: Node3D = $Socket
@onready var _fuse: Node3D = $Socket/Fuse
@onready var _reader: Node3D = $Reader
@onready var _dial: Node3D = $Dial
@onready var _dial_ring: Node3D = $Dial/Ring


func _ready() -> void:
	_lamp.material_override = _lamp_material
	PuzzleManager.mechanism_changed.connect(_on_mechanism_changed)
	EventBus.state_restored.connect(refresh)
	refresh()


func get_target_id() -> StringName:
	return PuzzleManager.get_source_target(mechanism_id, component_id)


func refresh() -> void:
	var mechanism := PuzzleManager.get_mechanism(mechanism_id)
	var component: Dictionary = mechanism.get("components", {}).get(component_id, {})
	var type: StringName = component.get("type", &"")
	var available := PuzzleTypes.is_source(type)
	var active: bool = available and component["active"]
	_interactable.target_id = get_target_id()
	_interactable.enabled = available
	_show_shape(type, active)
	if not available:
		_label.text = "Sin conexión"
		_lamp_material.albedo_color = _COLOR_MISSING
		return
	_label.text = component.get("label", PuzzleTypes.get_data(type).display_name)
	if type == PuzzleTypes.DIAL:
		var value: int = component["value"]
		_dial_ring.rotation_degrees.z = 360.0 * value / PuzzleTypes.SYMBOLS.size()
		_label.text += "\n" + PuzzleTypes.SYMBOLS[value]
		# La rueda no delata si su símbolo es el correcto: solo la cerradura completa lo hace.
		_interactable.prompt = "%s: girar" % component.get("label", "Rueda de símbolos")
		_lamp_material.albedo_color = _COLOR_MISSING
		return
	_interactable.prompt = "%s: %s" % [_label.text, _get_verb(type, active)]
	_lamp_material.albedo_color = _COLOR_ON if active else _COLOR_OFF


func _show_shape(type: StringName, active: bool) -> void:
	_lever.visible = type == PuzzleTypes.SWITCH
	_wheel.visible = type == PuzzleTypes.VALVE
	_socket.visible = type == PuzzleTypes.FUSE
	_reader.visible = type == PuzzleTypes.SENSOR
	_dial.visible = type == PuzzleTypes.DIAL
	_lever.rotation_degrees.x = -40.0 if active else 40.0
	_wheel.rotation_degrees.z = 90.0 if active else 0.0
	_fuse.visible = active


func _get_verb(type: StringName, active: bool) -> String:
	match type:
		PuzzleTypes.VALVE:
			return "cerrar" if active else "abrir"
		PuzzleTypes.FUSE:
			return "extraer" if active else "colocar"
	return "desactivar" if active else "activar"


func _on_mechanism_changed(id: StringName) -> void:
	if id == mechanism_id:
		refresh()
