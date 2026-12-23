extends TestCase
## IA del parásito con un doble de la instalación.


class FakeFacility extends RefCounted:
	var rooms: Dictionary = {}
	var open: Dictionary = {}
	var locked: Dictionary = {}
	var calls: Array[String] = []
	var refuse := false
	## Las acciones tienen éxito pero la puerta sigue sin poder cruzarse.
	var useless := false

	func add_door(id: StringName, a: StringName, b: StringName, start_locked := false, difficulty := 0) -> void:
		rooms[id] = [a, b]
		open[id] = false
		locked[id] = start_locked
		WorldActions.register(id, Ids.ACTION_OPEN, _act.bind(id, "open"), 0,
				func(_actor: StringName) -> bool: return not locked[id] and not open[id])
		WorldActions.register(id, Ids.ACTION_BYPASS, _act.bind(id, "bypass"), difficulty,
				func(_actor: StringName) -> bool: return locked[id])

	func _act(_actor: StringName, _params: Dictionary, id: StringName, action: String) -> bool:
		calls.append("%s/%s" % [id, action])
		if refuse:
			return false
		if not useless:
			open[id] = true
			locked[id] = false
		return true

	func can_pass(id: StringName) -> bool:
		return open.get(id, false)

	func is_locked(id: StringName) -> bool:
		return locked.get(id, false)

	func get_rooms_of(id: StringName) -> Array[StringName]:
		var result: Array[StringName] = []
		result.assign(rooms.get(id, []))
		return result

	func find_path(from: StringName, to: StringName) -> Array[StringName]:
		var queue: Array = [[from, []]]
		var seen := [from]
		var result: Array[StringName] = []
		while not queue.is_empty():
			var item: Array = queue.pop_front()
			if item[0] == to:
				result.assign(item[1])
				return result
			for id: StringName in rooms:
				if not rooms[id].has(item[0]):
					continue
				var other: StringName = rooms[id][1] if rooms[id][0] == item[0] else rooms[id][0]
				if not seen.has(other):
					seen.append(other)
					queue.append([other, item[1] + [id]])
		return result


var facility: FakeFacility
var started: Array = []
var finished: Array = []
var thoughts: Array[String] = []
var _path := "user://test_parasite_%d.json" % OS.get_process_id()


func before_each() -> void:
	ParasiteManager.set_process(false)
	facility = FakeFacility.new()
	ParasiteManager.set_facility_provider(facility)
	EventBus.parasite_task_started.connect(_on_started)
	EventBus.parasite_task_finished.connect(_on_finished)
	EventBus.notification_requested.connect(_on_thought)


func after_each() -> void:
	EventBus.parasite_task_started.disconnect(_on_started)
	EventBus.parasite_task_finished.disconnect(_on_finished)
	EventBus.notification_requested.disconnect(_on_thought)
	for id: StringName in facility.rooms:
		WorldActions.unregister(id)
	ParasiteManager.set_facility_provider(FacilityManager)
	ParasiteManager.set_process(true)
	if FileAccess.file_exists(_path):
		DirAccess.remove_absolute(_path)


func _on_started(target: StringName, action: StringName, duration: float) -> void:
	started.append([target, action, duration])


func _on_finished(target: StringName, action: StringName, success: bool) -> void:
	finished.append([target, action, success])


func _on_thought(text: String, _seconds: float) -> void:
	thoughts.append(text)


func _build(decon_difficulty := 4) -> void:
	facility.add_door(Ids.DOOR_LAB, Ids.ROOM_LAB, Ids.ROOM_CORRIDOR)
	facility.add_door(Ids.DOOR_STORAGE, Ids.ROOM_CORRIDOR, Ids.ROOM_STORAGE)
	facility.add_door(Ids.DOOR_DECON, Ids.ROOM_CORRIDOR, Ids.ROOM_DECON, true, decon_difficulty)
	facility.add_door(Ids.DOOR_ISOLATION, Ids.ROOM_DECON, Ids.ROOM_ISOLATION)


func _possess() -> void:
	await ConsciousnessManager.request_switch(Ids.PARASITE, &"test")


func _wake() -> void:
	await ConsciousnessManager.request_switch(Ids.SCIENTIST, &"test")


func _status(key: String) -> Variant:
	return ParasiteManager.get_status()[key]


func test_duration_grows_with_difficulty() -> void:
	for ability in 6:
		for level in range(1, 6):
			check(ParasiteManager.get_task_duration(level, ability)
					> ParasiteManager.get_task_duration(level - 1, ability), "crece %d/%d" % [level, ability])
	check_eq(ParasiteManager.get_task_duration(0, 5), 5.0, "mínimo")
	check_eq(ParasiteManager.get_task_duration(5, 5), 90.0, "máximo")
	check_eq(ParasiteManager.get_task_duration(4, 1), 90.0, "sin capacidad")
	check_eq(ParasiteManager.get_task_duration(4, 4, true), 30.0, "ya resuelta")


func test_reaches_isolation() -> void:
	_build()
	var arrivals: Array = []
	var listener := func(room: StringName) -> void: arrivals.append(room)
	ParasiteManager.destination_reached.connect(listener)
	await _possess()
	for second in 200:
		ParasiteManager.advance(1.0)
	ParasiteManager.destination_reached.disconnect(listener)
	check_eq(facility.calls, ["door_lab/open", "door_decon/bypass", "door_isolation/open"] as Array[String], "acciones")
	check_eq(ParasiteManager.get_room(), Ids.ROOM_ISOLATION, "habitación")
	check_eq(arrivals, [Ids.ROOM_ISOLATION], "llegada única")
	check_eq(started.size(), 3, "tareas")
	check_eq(int(_status("state")), int(ParasiteAI.State.IDLE), "reposo")
	check(ParasiteManager.has_ability(Ids.ABILITY_DEVICES), "aprende al actuar")


func test_difficult_door_delays_more() -> void:
	_build(5)
	await _possess()
	ParasiteManager.advance(5.0 + 6.0 + 1.0)
	check_eq(started.back(), [Ids.DOOR_DECON, Ids.ACTION_BYPASS, 135.0], "supera su capacidad")
	ParasiteManager.advance(133.0)
	check(not facility.can_pass(Ids.DOOR_DECON), "todavía cerrada")
	ParasiteManager.advance(1.5)
	check(facility.can_pass(Ids.DOOR_DECON), "abierta")


func test_moving_takes_time() -> void:
	_build()
	await _possess()
	ParasiteManager.advance(5.5)
	check_eq(ParasiteManager.get_room(), Ids.ROOM_LAB, "cruzando")
	ParasiteManager.advance(6.0)
	check_eq(ParasiteManager.get_room(), Ids.ROOM_CORRIDOR, "al otro lado")


func test_door_closed_while_crossing() -> void:
	_build()
	await _possess()
	ParasiteManager.advance(6.0)
	facility.open[Ids.DOOR_LAB] = false
	ParasiteManager.advance(6.0)
	check_eq(ParasiteManager.get_room(), Ids.ROOM_LAB, "no atraviesa puertas cerradas")
	ParasiteManager.advance(17.5)
	check_eq(ParasiteManager.get_room(), Ids.ROOM_CORRIDOR, "vuelve a abrir y cruza")


func test_does_nothing_asleep() -> void:
	_build()
	ParasiteManager.advance(500.0)
	check(facility.calls.is_empty() and started.is_empty(), "sin acciones")
	check_eq(ParasiteManager.get_room(), Ids.ROOM_LAB, "no se mueve")


func test_interruption_keeps_half_the_work() -> void:
	_build()
	await _possess()
	ParasiteManager.advance(11.0 + 40.0)
	check_eq(started.back()[2], 90.0, "duración completa")
	ConsciousnessManager.transition_seconds = 0.05
	ConsciousnessManager.request_switch(Ids.SCIENTIST, &"test")
	check_eq(finished.back(), [Ids.DOOR_DECON, Ids.ACTION_BYPASS, false], "interrumpida al iniciar el cambio")
	ParasiteManager.advance(500.0)
	await EventBus.host_changed
	ParasiteManager.advance(500.0)
	check(not facility.can_pass(Ids.DOOR_DECON), "nada se completa después")
	await get_tree().process_frame
	ConsciousnessManager.transition_seconds = 0.0
	await _possess()
	ParasiteManager.advance(0.1)
	check(absf(started.back()[2] - 70.0) < 0.01, "conserva 20 de 40 segundos")


func test_solved_difficulty_is_faster() -> void:
	_build()
	await _possess()
	ParasiteManager.advance(11.0 + 90.0 + 1.0)
	await _wake()
	facility.open[Ids.DOOR_DECON] = false
	facility.locked[Ids.DOOR_DECON] = true
	await _possess()
	ParasiteManager.advance(0.1)
	check_eq(started.back()[2], 45.0, "misma dificultad")
	await _wake()
	WorldActions.set_difficulty(Ids.DOOR_DECON, Ids.ACTION_BYPASS, 5)
	await _possess()
	ParasiteManager.advance(0.1)
	check(started.back()[2] > 130.0, "puzle distinto")


func test_no_route_gives_up_and_recovers() -> void:
	facility.add_door(Ids.DOOR_LAB, Ids.ROOM_LAB, Ids.ROOM_CORRIDOR)
	await _possess()
	thoughts.clear()
	ParasiteManager.advance(5000.0)
	check_eq(_status("blocked"), true, "se rinde")
	check_eq(thoughts.size(), 1, "lo comunica una vez")
	check_eq(ParasiteManager.get_activity_log().back()["kind"], &"blocked", "indicio")
	_build()
	EventBus.door_changed.emit(Ids.DOOR_DECON)
	ParasiteManager.advance(1.0)
	check_eq(int(_status("state")), int(ParasiteAI.State.WORK), "reintenta al cambiar algo")


func test_missing_facility_is_safe() -> void:
	ParasiteManager.set_facility_provider(null)
	await _possess()
	ParasiteManager.advance(5000.0)
	check_eq(_status("blocked"), true, "se rinde")


func test_refused_action_has_limit() -> void:
	_build()
	facility.refuse = true
	await _possess()
	ParasiteManager.advance(5000.0)
	check_eq(facility.calls.size(), 1 + ParasiteTiming.MAX_RETRIES, "intentos")
	check_eq(finished[0], [Ids.DOOR_LAB, Ids.ACTION_OPEN, false], "fallo comunicado")
	check_eq(_status("blocked"), true, "se rinde")


func test_useless_success_does_not_loop() -> void:
	_build()
	facility.useless = true
	await _possess()
	ParasiteManager.advance(50000.0)
	check_eq(facility.calls.size(),
			ParasiteTiming.MAX_WORKS_PER_DOOR * (1 + ParasiteTiming.MAX_RETRIES), "intentos")
	check_eq(_status("blocked"), true, "se rinde")


func test_goal_detour_then_main_route() -> void:
	_build()
	ParasiteManager.set_goal(Ids.DOOR_STORAGE)
	await _possess()
	ParasiteManager.advance(23.0)
	check_eq(ParasiteManager.get_room(), Ids.ROOM_STORAGE, "desvío")
	ParasiteManager.advance(200.0)
	check_eq(ParasiteManager.get_room(), Ids.ROOM_ISOLATION, "retoma la meta")


func test_unknown_goal_falls_back() -> void:
	_build()
	ParasiteManager.set_goal(&"door_missing")
	await _possess()
	ParasiteManager.advance(500.0)
	check_eq(ParasiteManager.get_room(), Ids.ROOM_ISOLATION, "vuelve a la ruta principal")


func test_body_room_follows_scientist() -> void:
	_build()
	check(ParasiteManager.set_room(Ids.ROOM_CORRIDOR), "despierto")
	await _possess()
	check(not ParasiteManager.set_room(Ids.ROOM_LAB), "la IA mueve el cuerpo")
	ParasiteManager.advance(0.1)
	check_eq(started.back()[0], Ids.DOOR_DECON, "parte de donde estaba el cuerpo")


func test_save_and_load_continue_task() -> void:
	_build()
	await _possess()
	ParasiteManager.advance(11.0 + 40.0)
	check_eq(SaveManager.save_game(_path), OK, "guardar")
	ParasiteManager.advance(20.0)
	GameState.reset()
	check_eq(ParasiteManager.get_room(), Ids.ROOM_LAB, "reinicio")
	check_eq(SaveManager.load_game(_path), OK, "cargar")
	check_eq(ParasiteManager.get_room(), Ids.ROOM_CORRIDOR, "habitación")
	check(absf(_status("remaining") - 50.0) < 0.01, "tiempo restante")
	check(ParasiteManager.has_ability(Ids.ABILITY_DEVICES), "capacidades")
	check(not ParasiteManager.get_activity_log().is_empty(), "indicios")
	ParasiteManager.advance(49.0)
	check(not facility.can_pass(Ids.DOOR_DECON), "aún no")
	ParasiteManager.advance(1.5)
	check(facility.can_pass(Ids.DOOR_DECON), "termina la tarea cargada")


func test_does_not_write_every_frame() -> void:
	_build()
	await _possess()
	ParasiteManager.advance(0.1)
	var writes := [0]
	var listener := func(_s: StringName, _i: StringName, _v: Variant) -> void: writes[0] += 1
	GameState.value_changed.connect(listener)
	for frame in 100:
		ParasiteManager.advance(0.016)
	GameState.value_changed.disconnect(listener)
	check_eq(writes[0], 0, "escrituras")


func test_activity_log_is_bounded() -> void:
	for index in 50:
		ParasiteActivityLog.add(&"moved", Ids.ROOM_LAB, "{place} " + str(index))
	var entries: Array[Dictionary] = ParasiteManager.get_activity_log()
	check_eq(entries.size(), ParasiteActivityLog.MAX_ENTRIES, "límite")
	check_eq(entries.back()["text"], "el laboratorio 49", "conserva lo último")
	ParasiteManager.clear_activity_log()
	check(ParasiteManager.get_activity_log().is_empty(), "limpieza")


func test_body_follows_state() -> void:
	_build()
	var body := ParasiteBody.new()
	add_child(body)
	body.set_room_positions({Ids.ROOM_LAB: Vector3.ONE, Ids.ROOM_CORRIDOR: Vector3(4, 0, 0)})
	check(not body.visible, "oculto con el científico")
	await _possess()
	check(body.visible and body.position == Vector3.ONE, "laboratorio")
	ParasiteManager.advance(11.5)
	check_eq(body.position, Vector3(4, 0, 0), "pasillo")
