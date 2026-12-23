extends Node3D
## Prueba manual. 1-6: abrir, cerrar o forzar cada puerta. 7: confinamiento. 8: descontaminación.
## C: alternar cámara cenital e interior.

@onready var _level: FacilityLevel = $FacilityLevel
@onready var _top_camera: Camera3D = $TopCamera
@onready var _inside_camera: Camera3D = $InsideCamera


func _ready() -> void:
	_inside_camera.global_transform = _level.get_spawn_transform().translated(Vector3.UP * 1.65)
	_level.set_ceilings_visible(false)


func toggle_camera() -> void:
	var use_inside := _top_camera.current
	(_inside_camera if use_inside else _top_camera).make_current()
	_level.set_ceilings_visible(use_inside)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	var host := ConsciousnessManager.get_host()
	var index := key.keycode - KEY_1
	if index >= 0 and index < FacilityLayout.DOORS.size():
		var door: StringName = FacilityLayout.DOORS.keys()[index]
		for action: StringName in [Ids.ACTION_CLOSE, Ids.ACTION_OPEN, Ids.ACTION_BYPASS]:
			if WorldActions.request(host, door, action):
				return
	elif key.keycode == KEY_7:
		WorldActions.request(host, Ids.SYSTEM_LOCKDOWN, Ids.ACTION_TOGGLE)
	elif key.keycode == KEY_8:
		WorldActions.request(host, Ids.SYSTEM_DECON, Ids.ACTION_TOGGLE)
	elif key.keycode == KEY_C:
		toggle_camera()
