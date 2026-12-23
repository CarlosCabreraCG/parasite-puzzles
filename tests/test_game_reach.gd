extends TestCase
## Comprueba con el jugador y el rayo reales que todo lo colocado se puede mirar y usar.

const MAIN := preload("res://scenes/main.tscn")
const STAND_DISTANCES: Array[float] = [0.9, 1.2, 1.6]

var _main: GameMain


func before_each() -> void:
	_main = MAIN.instantiate()
	_main.autosave_path = ""
	(_main.get_node("Player") as FirstPersonController).capture_mouse = false
	add_child(_main)
	for _i in 3:
		await get_tree().physics_frame


func after_each() -> void:
	remove_child(_main)
	_main.queue_free()


func _look_at(marker: Marker3D, target: Vector3, distance: float) -> void:
	var feet := marker.global_position + marker.global_basis.z * distance
	feet.y = 0.02
	var eyes := feet + Vector3.UP * (FirstPersonController.STAND_HEIGHT - FirstPersonController.EYE_OFFSET)
	var direction := (target - eyes).normalized()
	_main.player.set_pose(feet, atan2(-direction.x, -direction.z), asin(direction.y))
	for _i in 3:
		await get_tree().physics_frame
	_main.player.interaction.force_raycast_update()
	_main.player.interaction.refresh()


func _can_focus(marker_name: StringName, height: float) -> bool:
	var marker := _main.level.get_marker(marker_name)
	var target := marker.global_position
	target.y = height
	for distance in STAND_DISTANCES:
		await _look_at(marker, target, distance)
		var focused := _main.player.interaction.focused
		if focused != null and _main.content.is_ancestor_of(focused):
			return true
	return false


func test_everything_placed_is_reachable() -> void:
	for marker: StringName in WorldContent.TERMINALS:
		check(await _can_focus(marker, 1.1), "terminal %s" % marker)
	for marker: StringName in WorldContent.SOURCES:
		check(await _can_focus(marker, WorldContent.SOURCE_HEIGHT), "fuente %s" % marker)
	for marker: StringName in WorldContent.ITEMS:
		check(await _can_focus(marker, 0.97), "objeto %s" % marker)
	for marker: StringName in WorldContent.DOCUMENTS:
		check(await _can_focus(marker, 0.92), "documento %s" % marker)


func test_terminal_opens_panel_and_build_mode_is_offered() -> void:
	check(await _can_focus(&"terminal_puzzle_decon", 1.1), "mira el terminal")
	check_eq(_main.player.interaction.focused_mechanism, Ids.PUZZLE_DECON, "mecanismo enfocado")
	check(_main.player.interaction.try_interact(), "interactúa")
	check(_main.puzzle_panel.visible, "panel abierto")
	check(not _main.player.is_input_active(), "jugador detenido")
	_main.puzzle_panel.close()
	check(_main.player.is_input_active(), "jugador libre")


func test_player_walks_from_lab_to_corridor() -> void:
	WorldActions.request(Ids.SCIENTIST, Ids.DOOR_LAB, Ids.ACTION_OPEN)
	var door := _main.level.get_door_position(Ids.DOOR_LAB)
	_main.player.set_pose(door + Vector3(0, 0.02, -2), PI)
	await get_tree().create_timer(0.8).timeout
	Input.action_press(&"move_forward")
	await get_tree().create_timer(1.3).timeout
	Input.action_release(&"move_forward")
	check_eq(_main.level.get_room_at(_main.player.global_position), Ids.ROOM_CORRIDOR, "cruza la puerta")
	check_eq(ParasiteManager.get_room(), Ids.ROOM_CORRIDOR, "habitación seguida")
