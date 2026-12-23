class_name InteractionSystem
extends RayCast3D
## Detecta el Interactable al que mira la cámara. El comportamiento es de cada objeto.

## Texto vacío cuando no hay nada con lo que interactuar.
signal prompt_changed(text: String)
signal interacted(interactable: Interactable)
## Mecanismo modificable que se está mirando; vacío si no hay ninguno.
signal mechanism_focus_changed(mechanism_id: StringName)
## Se pide abrir el modo construcción (acción "build_mode").
signal build_requested(mechanism_id: StringName)

var actor: StringName = Ids.SCIENTIST
var dream_mode := false
var active := true
var focused: Interactable
var focused_mechanism: StringName

var _prompt := ""


func _physics_process(_delta: float) -> void:
	refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event.is_action_pressed(&"interact"):
		if try_interact():
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"build_mode") and not focused_mechanism.is_empty():
		build_requested.emit(focused_mechanism)
		get_viewport().set_input_as_handled()


func refresh() -> void:
	var collider := get_target()
	var candidate := Interactable.find_on(collider) if active else null
	focused = candidate if _is_usable(candidate) else null
	var text := focused.get_interaction_text() if focused != null else ""
	if text != _prompt:
		_prompt = text
		prompt_changed.emit(text)
	var mechanism := _find_mechanism(collider, candidate)
	if mechanism != focused_mechanism:
		focused_mechanism = mechanism
		mechanism_focus_changed.emit(mechanism)


func try_interact() -> bool:
	refresh()
	var target := focused
	if not active or target == null or not target.interact(actor):
		return false
	interacted.emit(target)
	refresh()
	return true


func get_target() -> Node:
	return get_collider() as Node if is_colliding() else null


func _is_usable(candidate: Interactable) -> bool:
	if candidate == null or (dream_mode and not candidate.target_id.is_empty()):
		return false
	return candidate.can_interact(actor)


## Un objeto señala su mecanismo con una propiedad `mechanism_id` o usando el id como target_id.
func _find_mechanism(collider: Node, candidate: Interactable) -> StringName:
	if not active or dream_mode or collider == null or not PuzzleManager.has_method(&"has_mechanism"):
		return &""
	var ids: Array = [collider.get(&"mechanism_id")]
	if candidate != null:
		ids.append_array([candidate.get(&"mechanism_id"), candidate.target_id])
	for id: Variant in ids:
		if (id is StringName or id is String) and not id.is_empty() \
				and PuzzleManager.call(&"has_mechanism", StringName(id)):
			return StringName(id)
	return &""
