extends TestCase
## Puzles físicos en la escena principal: luz, peso y consecuencias en puertas y persecución.

const MAIN := preload("res://scenes/main.tscn")

var _main: GameMain


func before_each() -> void:
	_main = MAIN.instantiate()
	_main.autosave_path = ""
	(_main.get_node("Player") as FirstPersonController).capture_mouse = false
	add_child(_main)
	await _frames(20)


func after_each() -> void:
	remove_child(_main)
	_main.queue_free()


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().physics_frame


func _crate(id: StringName) -> MovableObject:
	for child in _main.content.get_children():
		if child is MovableObject and child.object_id == id:
			return child
	return null


func _put(id: StringName, at: Vector3) -> void:
	var crate := _crate(id)
	crate.global_transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.31)
	crate.linear_velocity = Vector3.ZERO
	crate.sleeping = false
	await _frames(20)


func _turn(mirror: StringName, times: int) -> void:
	for _i in times:
		check(WorldActions.request(Ids.SCIENTIST, mirror, Ids.ACTION_TOGGLE), "gira %s" % mirror)


func test_light_opens_the_specimen_room() -> void:
	check(FacilityManager.is_locked(Ids.DOOR_SPECIMENS), "cerrada al principio")
	_turn(&"mirror_test_1", 3)
	_turn(&"mirror_test_2", 2)
	_turn(&"mirror_test_3", 1)
	await _frames(10)
	check(not PuzzleManager.get_output(Ids.PUZZLE_OPTICS), "una caja corta el haz")
	await _put(&"crate_test_1", Vector3(-14, 0, 0))
	await _put(&"crate_test_2", Vector3(-15, 0, 1.5))
	check(PuzzleManager.get_output(Ids.PUZZLE_OPTICS), "llega la luz")
	check(not FacilityManager.is_locked(Ids.DOOR_SPECIMENS), "abre")
	await _put(&"crate_test_2", Vector3(-15, 0, 3.5))
	check(FacilityManager.is_locked(Ids.DOOR_SPECIMENS), "volver a taparlo cierra")
	GameState.reset()
	await _frames(10)
	check(not PuzzleManager.get_output(Ids.PUZZLE_OPTICS), "los espejos vuelven a su sitio")


func test_weights_open_the_back_of_the_archive() -> void:
	check(PuzzleManager.is_component_active(Ids.PUZZLE_WEIGHTS, &"plate_middle"), "caja en el centro")
	await _put(&"crate_specimens_1", FacilityLayout.PLATES[&"plate_north"])
	check(not PuzzleManager.get_output(Ids.PUZZLE_WEIGHTS), "falta un peso")
	await _put(&"crate_specimens_2", FacilityLayout.PLATES[&"plate_south"])
	check(PuzzleManager.get_output(Ids.PUZZLE_WEIGHTS), "equilibrada")
	check(not FacilityManager.is_locked(Ids.DOOR_ARCHIVE_BACK), "abre")
	_main.player.set_pose(FacilityLayout.PLATES[&"plate_middle"] + Vector3.UP * 0.05, 0.0)
	await _frames(20)
	check(not PuzzleManager.get_output(Ids.PUZZLE_WEIGHTS), "el cuerpo también pesa")


func test_calming_the_core_holds_the_parasite_once() -> void:
	DreamManager.advance(40.0)
	var progress := DreamManager.get_pursuit_time_fraction()
	for rod: StringName in [&"rod_1", &"rod_3"]:
		PuzzleManager.set_input(Ids.PUZZLE_CORE, rod, not PuzzleManager.is_component_active(Ids.PUZZLE_CORE, rod))
	check(PuzzleManager.get_output(Ids.PUZZLE_CORE), "barras insertadas")
	check(not FacilityManager.is_locked(Ids.DOOR_BREAK_BACK), "libera la puerta trasera")
	DreamManager.advance(GameDirector.CORE_CALM_SECONDS - 5.0)
	check(DreamManager.get_pursuit_time_fraction() < progress + 0.03, "la persecución se detiene")
	DreamManager.advance(10.0)
	progress = DreamManager.get_pursuit_time_fraction()
	PuzzleManager.set_input(Ids.PUZZLE_CORE, &"rod_1", false)
	PuzzleManager.set_input(Ids.PUZZLE_CORE, &"rod_1", true)
	DreamManager.advance(5.0)
	check(DreamManager.get_pursuit_time_fraction() > progress + 0.03, "solo una vez")


## Toda sala nueva se alcanza y ninguna acorta el camino del parásito.
func test_new_rooms_are_connected() -> void:
	for room: StringName in FacilityLayout.ROOMS:
		if room != Ids.ROOM_LAB:
			check(not FacilityManager.find_path(Ids.ROOM_LAB, room).is_empty(), "camino a %s" % room)
	for room: StringName in FacilityLayout.ROOMS:
		if not room in [Ids.ROOM_DECON, Ids.ROOM_ISOLATION]:
			check(FacilityManager.find_path(room, Ids.ROOM_ISOLATION).has(Ids.DOOR_DECON),
					"%s pasa por descontaminación" % room)
