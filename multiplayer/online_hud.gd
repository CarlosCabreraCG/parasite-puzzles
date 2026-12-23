class_name OnlineHud
extends CanvasLayer
## Avisos propios de la partida online: estado, indicación de forzar y progreso del trabajo.
## La barra solo ilustra: el tiempo lo mide el anfitrión.

var _status := Label.new()
var _prompt := Label.new()
var _task_text := Label.new()
var _bar := ProgressBar.new()
var _elapsed := 0.0


func _init() -> void:
	layer = 5
	_place(_status, 0.03, 0.09)
	_place(_prompt, 0.58, 0.63)
	_place(_task_text, 0.66, 0.7)
	_place(_bar, 0.71, 0.74, 0.35)
	for label: Label in [_status, _prompt, _task_text]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bar.step = 0.0
	hide_task()


func _process(delta: float) -> void:
	if _bar.visible:
		_elapsed += delta
		_bar.value = minf(_elapsed, _bar.max_value)


func set_status(text: String) -> void:
	_status.text = text


func get_status() -> String:
	return _status.text


func set_prompt(text: String) -> void:
	_prompt.text = "" if text.is_empty() else "[E] " + text


func show_task(text: String, duration: float) -> void:
	_elapsed = 0.0
	_task_text.text = text
	_bar.max_value = maxf(duration, 0.1)
	_bar.value = 0.0
	_task_text.show()
	_bar.show()


func hide_task() -> void:
	_task_text.hide()
	_bar.hide()


func is_task_visible() -> bool:
	return _bar.visible


func _place(control: Control, top: float, bottom: float, side: float = 0.2) -> void:
	control.anchor_left = side
	control.anchor_right = 1.0 - side
	control.anchor_top = top
	control.anchor_bottom = bottom
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(control)
