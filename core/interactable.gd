class_name Interactable
extends Node3D
## Componente que se añade como hijo de un cuerpo físico. La detección vive en InteractionSystem.
## Con target_id, la interacción pasa por WorldActions; sin él, solo emite `interacted`.

signal interacted(actor: StringName)

@export var target_id: StringName
@export var action: StringName = &"toggle"
@export var prompt := "Interactuar"
@export var enabled := true


func can_interact(actor: StringName) -> bool:
	if not enabled:
		return false
	return target_id.is_empty() or WorldActions.is_available(actor, target_id, action)


func interact(actor: StringName) -> bool:
	if not can_interact(actor):
		return false
	if not target_id.is_empty() and not WorldActions.request(actor, target_id, action):
		return false
	interacted.emit(actor)
	return true


func get_interaction_text() -> String:
	return prompt


## Busca el componente en el propio nodo impactado o entre sus hijos directos.
static func find_on(node: Node) -> Interactable:
	if node == null or node is Interactable:
		return node as Interactable
	for child in node.get_children():
		if child is Interactable:
			return child
	return null
