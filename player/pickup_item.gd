class_name PickupItem
extends Interactable
## Hijo de un cuerpo físico. `target_id` es el id estable del objeto en el mundo; `item_id`, lo que
## se obtiene. Al recogerlo oculta el cuerpo en vez de liberarlo, para poder restaurarlo al cargar.

@export var item_id: StringName
@export var amount := 1

var _body: CollisionObject3D
var _layer := 0
var _mask := 0
var _was_frozen := false


func _init() -> void:
	action = Ids.ACTION_PICK_UP
	prompt = "Recoger"


func _ready() -> void:
	if target_id.is_empty() or item_id.is_empty() or amount <= 0:
		push_error("PickupItem mal configurado: %s" % get_path())
		enabled = false
		return
	action = Ids.ACTION_PICK_UP
	_body = get_parent() as CollisionObject3D
	if _body != null:
		_layer = _body.collision_layer
		_mask = _body.collision_mask
	if _body is RigidBody3D:
		_was_frozen = (_body as RigidBody3D).freeze
	WorldActions.register(target_id, Ids.ACTION_PICK_UP, _on_pick_up, 0, _can_pick_up)
	EventBus.state_restored.connect(_refresh)
	_refresh()


func is_collected() -> bool:
	return _get_saved().get("collected", false)


func _can_pick_up(_actor: StringName) -> bool:
	return is_inside_tree() and enabled and not is_collected()


func _on_pick_up(_actor: StringName, _params: Dictionary) -> bool:
	var saved := _get_saved()
	saved["collected"] = true
	GameState.set_value(GameState.OBJECTS, target_id, saved)
	Inventory.add(item_id, amount)
	_refresh()
	return true


func _get_saved() -> Dictionary:
	return GameState.get_value(GameState.OBJECTS, target_id, {})


func _refresh() -> void:
	var present := not is_collected()
	visible = present
	if _body == null:
		return
	_body.visible = present
	_body.collision_layer = _layer if present else 0
	_body.collision_mask = _mask if present else 0
	if _body is RigidBody3D:
		(_body as RigidBody3D).freeze = _was_frozen or not present
