extends TestCase
## Ciclo completo con la escena principal real. El tiempo largo se simula con advance().

const MAIN := preload("res://scenes/main.tscn")

var _main: GameMain
var _save := "user://test_flow_%d.json" % OS.get_process_id()


func before_each() -> void:
	_main = MAIN.instantiate()
	_main.autosave_path = ""
	(_main.get_node("Player") as FirstPersonController).capture_mouse = false
	add_child(_main)
	await _frames(3)


func after_each() -> void:
	remove_child(_main)
	_main.queue_free()
	if FileAccess.file_exists(_save):
		DirAccess.remove_absolute(_save)


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().physics_frame


func _do(target: StringName, action: StringName, params: Dictionary = {}) -> bool:
	return WorldActions.request(Ids.SCIENTIST, target, action, params)


func _toggle(mechanism: StringName, component: StringName) -> bool:
	return _do(PuzzleManager.get_source_target(mechanism, component), Ids.ACTION_TOGGLE)


func _edit(method: StringName, arguments: Array) -> bool:
	return _do(Ids.PUZZLE_DECON, Ids.ACTION_EDIT, {"method": method, "arguments": arguments})


func _get_caught() -> void:
	DreamManager.advance(10000.0)
	await _frames(2)


func _wake() -> void:
	DreamManager.finish_dream(true)
	await _frames(2)


## Solo recoge lo que hay en habitaciones a las que ya se puede llegar.
func _pick(marker: StringName, room: StringName) -> bool:
	for door in FacilityManager.find_path(Ids.ROOM_LAB, room):
		if not FacilityManager.can_pass(door) and not _do(door, Ids.ACTION_OPEN):
			return false
	return _do(marker, Ids.ACTION_PICK_UP)


func _solve_until_sealed() -> void:
	check(not _pick(&"item_security_1", Ids.ROOM_SECURITY), "seguridad cerrada al principio")
	check(_pick(&"item_storage_1", Ids.ROOM_STORAGE), "fusible")
	check(_pick(&"item_storage_2", Ids.ROOM_STORAGE), "cable")
	check(_toggle(Ids.PUZZLE_POWER, &"fuse_main"), "poner fusible")
	check(_toggle(Ids.PUZZLE_POWER, &"switch_main"), "interruptor")
	check(_toggle(Ids.PUZZLE_POWER, &"switch_overload"), "quitar carga")
	check(PuzzleManager.get_output(Ids.PUZZLE_POWER), "hay energía")
	check(_toggle(Ids.PUZZLE_SECURITY, &"sensor_alarm"), "alarma")
	check(_toggle(Ids.PUZZLE_SECURITY, &"switch_request"), "petición")
	PuzzleManager.advance(5.0)
	check(PuzzleManager.get_output(Ids.PUZZLE_SECURITY), "seguridad resuelta")
	check(_pick(&"item_security_1", Ids.ROOM_SECURITY), "relés")
	check(not _main.director.is_sealed(), "aún sin sellar")
	check(_edit(&"add_component", [&"not_seal", &"not"]), "inversor")
	check(_edit(&"add_component", [&"switch_seal", &"switch"]), "interruptor nuevo")
	check(_edit(&"connect_components", [&"switch_seal", &"not_seal"]), "fuente a inversor")
	check(_edit(&"connect_components", [&"not_seal", &"and_door"]), "inversor a cerradura")
	check(_main.director.is_sealed(), "sellada")


func test_new_game_starts_awake_in_lab() -> void:
	check_eq(ConsciousnessManager.get_host(), Ids.SCIENTIST, "host")
	check_eq(ParasiteManager.get_room(), Ids.ROOM_LAB, "habitación")
	check(DreamManager.is_pursuit_running(), "persecución en marcha")
	check(_main.player.is_input_active(), "jugador activo")


func test_takeover_dream_and_wake() -> void:
	_do(Ids.DOOR_LAB, Ids.ACTION_OPEN)
	await _get_caught()
	check_eq(ConsciousnessManager.get_host(), Ids.PARASITE, "parásito al mando")
	check(_main.dream != null and _main.player.dream_mode, "soñando")
	check(_main.player.global_position.y > 200.0, "jugador en el sueño")
	check(_main.player.is_input_active(), "se mueve en el sueño")
	ParasiteManager.advance(7.0)
	await _wake()
	check_eq(ConsciousnessManager.get_host(), Ids.SCIENTIST, "despierto")
	check(_main.dream == null and not _main.player.dream_mode, "fuera del sueño")
	check_eq(_main.level.get_room_at(_main.player.global_position), ParasiteManager.get_room(), "cuerpo movido")
	check(ParasiteManager.get_room() != Ids.ROOM_LAB, "el parásito avanzó")
	check(FacilityManager.is_open(Ids.DOOR_LAB), "la puerta sigue abierta")
	check(DreamManager.is_pursuit_running(), "nueva persecución")


func test_failed_dream_restarts() -> void:
	await _get_caught()
	DreamManager.finish_dream(false)
	await _frames(2)
	check_eq(ConsciousnessManager.get_host(), Ids.PARASITE, "sigue dormido")
	check(not DreamManager.get_active_dream().is_empty() and _main.dream != null, "sueño reiniciado")


func test_sealing_the_door_wins() -> void:
	_solve_until_sealed()
	await _get_caught()
	ParasiteManager.advance(90.0)
	await _wake()
	check_eq(_main.director.get_ending(), &"contained", "final")
	check(_main.hud.document_viewer.visible, "final visible")
	_main.hud.document_viewer.close()
	await _frames(2)
	check_eq(_main.director.get_ending(), &"", "partida nueva")
	check(DreamManager.is_pursuit_running(), "persecución nueva")


func test_parasite_escapes_if_player_sleeps_forever() -> void:
	await _get_caught()
	for _i in 600:
		ParasiteManager.advance(1.0)
		FacilityManager.advance(1.0)
	check_eq(ParasiteManager.get_room(), Ids.ROOM_ISOLATION, "llega")
	check_eq(_main.director.get_ending(), &"escaped", "final")


func test_seal_delays_the_parasite() -> void:
	await _get_caught()
	var open_time := _time_to_cross()
	_main.director.start_new_game()
	await _frames(2)
	_solve_until_sealed()
	await _get_caught()
	check(_time_to_cross() > open_time + 30.0, "el sello retrasa")


func _time_to_cross() -> float:
	var seconds := 0.0
	while seconds < 900.0 and ParasiteManager.get_room() != Ids.ROOM_DECON:
		ParasiteManager.advance(1.0)
		FacilityManager.advance(1.0)
		seconds += 1.0
	check(seconds < 900.0, "cruza en algún momento")
	return seconds


func test_save_while_dreaming_and_load() -> void:
	await _get_caught()
	var dream_id := DreamManager.get_active_dream()
	check_eq(SaveManager.save_game(_save), OK, "guardar")
	await _wake()
	check_eq(SaveManager.load_game(_save), OK, "cargar")
	await _frames(2)
	check_eq(ConsciousnessManager.get_host(), Ids.PARASITE, "host")
	check_eq(DreamManager.get_active_dream(), dream_id, "mismo sueño")
	check(_main.dream != null and _main.player.dream_mode, "en el sueño")


func test_save_restores_player_pose() -> void:
	_main.player.set_pose(Vector3(-8, 0.05, -4), 1.0)
	await _frames(3)
	SaveManager.save_game(_save)
	_main.player.set_pose(Vector3(-2, 0.05, -7), 0.0)
	SaveManager.load_game(_save)
	await _frames(2)
	check(_main.player.global_position.distance_to(Vector3(-8, 0, -4)) < 0.3, "posición")
	check(absf(_main.player.get_pose()["yaw"] - 1.0) < 0.01, "orientación")
