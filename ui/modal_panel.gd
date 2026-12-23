class_name ModalPanel
extends CanvasLayer
## Base de los paneles que capturan la entrada. La acción "pause" cierra el que esté encima.

signal opened
signal closed

## Se cierra al cambiar de consciencia o al restaurar el estado.
@export var close_on_world_change := true


func _ready() -> void:
	visible = false
	_apply_background()
	if close_on_world_change:
		EventBus.state_restored.connect(close)
		EventBus.host_change_started.connect(
				func(_from: StringName, _to: StringName, _reason: StringName) -> void: close())


## Fondo casi opaco: los textos deben leerse sobre cualquier escena.
func _apply_background() -> void:
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.07, 0.08, 0.1, 0.96)
	background.set_corner_radius_all(4)
	background.set_content_margin_all(16.0)
	for panel: PanelContainer in find_children("*", "PanelContainer"):
		panel.add_theme_stylebox_override(&"panel", background)


func _exit_tree() -> void:
	ModalStack.pop(self)


func _input(event: InputEvent) -> void:
	if ModalStack.is_top(self) and _is_close_event(event):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if not visible:
		return
	visible = false
	ModalStack.pop(self)
	closed.emit()


func _show_modal() -> void:
	if visible:
		return
	visible = true
	ModalStack.push(self)
	opened.emit()


func _is_close_event(event: InputEvent) -> bool:
	return event.is_action_pressed(&"pause")
