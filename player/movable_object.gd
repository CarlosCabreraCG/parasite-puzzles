class_name MovableObject
extends RigidBody3D
## Objeto físico cuya posición se guarda en GameState.OBJECTS[object_id]["transform"].

const ACTION_MOVE := &"move"

@export var object_id: StringName

var _initial_transform: Transform3D


func _ready() -> void:
	_initial_transform = global_transform
	if object_id.is_empty():
		push_error("MovableObject sin object_id: %s" % get_path())
		return
	WorldActions.register(object_id, ACTION_MOVE, _on_move_requested, 0,
			func(_actor: StringName) -> bool: return is_inside_tree())
	SaveManager.about_to_save.connect(store_state)
	EventBus.state_restored.connect(restore_state)
	sleeping_state_changed.connect(_on_sleeping_state_changed)
	if _get_saved().has("transform"):
		restore_state()


## Llamar antes de liberar la escena si no se guarda la partida.
func store_state() -> void:
	if not is_inside_tree():
		return
	var saved := _get_saved()
	saved["transform"] = global_transform
	GameState.set_value(GameState.OBJECTS, object_id, saved)


## Sin datos guardados vuelve a su posición inicial.
func restore_state() -> void:
	if not is_inside_tree():
		return
	global_transform = _get_saved().get("transform", _initial_transform)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	sleeping = false


func _get_saved() -> Dictionary:
	return GameState.get_value(GameState.OBJECTS, object_id, {})


func _on_move_requested(_actor: StringName, _params: Dictionary) -> bool:
	return true


func _on_sleeping_state_changed() -> void:
	if sleeping:
		store_state()
