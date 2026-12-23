class_name PuzzleTerminal
extends StaticBody3D
## Panel de un mecanismo. No dibuja la interfaz: avisa de que el científico quiere abrirla.

signal panel_requested(mechanism_id: StringName)

const _COLOR_ON := Color(0.35, 0.85, 0.45)
const _COLOR_OFF := Color(0.85, 0.35, 0.3)

@export var mechanism_id: StringName:
	set(value):
		mechanism_id = value
		if is_node_ready():
			refresh()
@export var title := "Panel de control"

@onready var _interactable: Interactable = $Interactable
@onready var _label: Label3D = $Label


func _ready() -> void:
	_interactable.interacted.connect(_on_interacted)
	PuzzleManager.mechanism_changed.connect(_on_mechanism_changed)
	EventBus.state_restored.connect(refresh)
	refresh()


func refresh() -> void:
	var available := PuzzleManager.has_mechanism(mechanism_id)
	var active := PuzzleManager.get_output(mechanism_id)
	_interactable.enabled = available
	_interactable.prompt = "Usar: %s" % title
	_label.text = "%s\n%s" % [title, _get_status(available, active)]
	_label.modulate = _COLOR_ON if active else _COLOR_OFF


func _get_status(available: bool, active: bool) -> String:
	if not available:
		return "SIN CONEXIÓN"
	return "SALIDA ACTIVA" if active else "SALIDA INACTIVA"


func _on_interacted(actor: StringName) -> void:
	if actor == Ids.SCIENTIST and ConsciousnessManager.can_act(actor):
		panel_requested.emit(mechanism_id)


func _on_mechanism_changed(id: StringName) -> void:
	if id == mechanism_id:
		refresh()
