class_name DocumentInteractable
extends Interactable
## Documento legible. Lo muestra cualquier nodo del grupo "document_viewer" (el Hud).

signal document_opened(title: String, body: String)

const VIEWER_GROUP := &"document_viewer"

@export var title := "Documento"
@export_multiline var body := ""


func _init() -> void:
	prompt = "Leer"


func interact(actor: StringName) -> bool:
	if not super.interact(actor):
		return false
	document_opened.emit(title, body)
	get_tree().call_group(VIEWER_GROUP, &"show_document", title, body)
	return true
