extends TestCase
## Lógica de FacilityManager sin escenas.

const DOOR := &"test_door"
const DOOR_B := &"test_door_b"
const MECHANISM := &"test_mechanism"
const POWER := &"test_power"


class FakePuzzles:
	extends RefCounted
	var output := false
	var difficulty := 0

	func has_mechanism(id: StringName) -> bool:
		return id == MECHANISM

	func get_output(_id: StringName) -> bool:
		return output

	func get_difficulty(_id: StringName) -> int:
		return difficulty


func after_each() -> void:
	FacilityManager.mechanism_source = PuzzleManager
	for id: StringName in [DOOR, DOOR_B] + FacilityLayout.DOORS.keys():
		FacilityManager.unregister_door(id)


func _register(extra: Dictionary = {}, id: StringName = DOOR) -> void:
	var config := {"rooms": [&"a", &"b"], "difficulty": 1}
	config.merge(extra, true)
	FacilityManager.register_door(id, config)


func _request(id: StringName, action: StringName, actor: StringName = Ids.SCIENTIST) -> bool:
	return WorldActions.request(actor, id, action)


func _announce(id: StringName, active: bool) -> void:
	EventBus.mechanism_output_changed.emit(id, active)


func test_open_and_close() -> void:
	var changes: Array[StringName] = []
	var listener := func(id: StringName) -> void: changes.append(id)
	EventBus.door_changed.connect(listener)
	_register()
	check(not FacilityManager.can_pass(DOOR), "empieza cerrada")
	check(not _request(DOOR, Ids.ACTION_CLOSE), "cerrar cerrada")
	check(not _request(DOOR, Ids.ACTION_BYPASS), "bypass innecesario")
	check(_request(DOOR, Ids.ACTION_OPEN), "abrir")
	check(FacilityManager.can_pass(DOOR), "abierta")
	check(not _request(DOOR, Ids.ACTION_OPEN), "abrir abierta")
	check(_request(DOOR, Ids.ACTION_CLOSE), "cerrar")
	EventBus.door_changed.disconnect(listener)
	check_eq(changes, [DOOR, DOOR] as Array[StringName], "señales")


func test_locking_closes_and_blocks() -> void:
	_register()
	_request(DOOR, Ids.ACTION_OPEN)
	FacilityManager.set_locked(DOOR, true)
	check(FacilityManager.is_locked(DOOR) and not FacilityManager.is_open(DOOR), "cerrada y bloqueada")
	check(not _request(DOOR, Ids.ACTION_OPEN), "no abre")
	FacilityManager.set_locked(DOOR, false)
	check(_request(DOOR, Ids.ACTION_OPEN), "abre al desbloquear")


func test_mechanism_signal_drives_lock() -> void:
	_register({"mechanism": MECHANISM})
	check(FacilityManager.is_locked(DOOR), "bloqueada sin salida")
	_announce(MECHANISM, true)
	check(not FacilityManager.is_locked(DOOR), "libre con salida")
	_request(DOOR, Ids.ACTION_OPEN)
	_announce(MECHANISM, false)
	check(FacilityManager.is_locked(DOOR) and not FacilityManager.is_open(DOOR), "se sella")


func test_mechanism_source_output_and_difficulty() -> void:
	var puzzles := FakePuzzles.new()
	puzzles.difficulty = 4
	FacilityManager.mechanism_source = puzzles
	_register({"mechanism": MECHANISM, "difficulty": 2})
	check_eq(WorldActions.get_difficulty(DOOR, Ids.ACTION_BYPASS), 4, "manda el mecanismo")
	puzzles.output = true
	puzzles.difficulty = 1
	GameState.set_value(GameState.MECHANISMS, MECHANISM, {"x": 1})
	check_eq(WorldActions.get_difficulty(DOOR, Ids.ACTION_BYPASS), 2, "manda la configurada")
	await get_tree().process_frame
	check(not FacilityManager.is_locked(DOOR), "salida leída de la fuente")


func test_parasite_bypass_keeps_mechanism() -> void:
	var puzzles := FakePuzzles.new()
	FacilityManager.mechanism_source = puzzles
	_register({"mechanism": MECHANISM})
	GameState.set_value(GameState.MECHANISMS, MECHANISM, {"x": 1})
	await get_tree().process_frame
	check(not _request(DOOR, Ids.ACTION_BYPASS, Ids.PARASITE), "parásito dormido")
	await ConsciousnessManager.request_switch(Ids.PARASITE, &"test")
	check(_request(DOOR, Ids.ACTION_BYPASS, Ids.PARASITE), "bypass")
	check(FacilityManager.can_pass(DOOR) and FacilityManager.is_locked(DOOR), "abierta y aún bloqueada")
	check_eq(GameState.get_value(GameState.MECHANISMS, MECHANISM), {"x": 1}, "mecanismo intacto")
	check(not puzzles.output, "salida intacta")
	check(_request(DOOR, Ids.ACTION_CLOSE, Ids.PARASITE), "cerrar")
	check(not _request(DOOR, Ids.ACTION_OPEN, Ids.PARASITE), "vuelve a estar bloqueada")


func test_power() -> void:
	_register({"power": POWER})
	_register({"power": POWER, "manual": true}, DOOR_B)
	check(not FacilityManager.is_powered(DOOR), "sin energía")
	check(not _request(DOOR, Ids.ACTION_OPEN), "no abre sin energía")
	check(_request(DOOR_B, Ids.ACTION_OPEN), "manual abre sin energía")
	_announce(POWER, true)
	check(_request(DOOR, Ids.ACTION_OPEN), "abre con energía")
	_announce(POWER, false)
	check(FacilityManager.is_open(DOOR), "el corte no la mueve")


func test_registering_again_keeps_state() -> void:
	var saved := {"open": true, "locked": true, "powered": true}
	GameState.set_value(GameState.DOORS, DOOR, saved)
	_register({"mechanism": MECHANISM})
	check_eq(GameState.get_value(GameState.DOORS, DOOR), saved, "estado previo")
	GameState.set_value(GameState.DOORS, DOOR, {"open": true, "locked": false, "powered": true})
	_register({"mechanism": MECHANISM})
	check(FacilityManager.is_open(DOOR), "abierta aunque el mecanismo aún no exista")


func test_restore_and_reset() -> void:
	_register()
	_request(DOOR, Ids.ACTION_OPEN)
	FacilityManager.set_system_active(Ids.SYSTEM_DECON, true)
	var saved := GameState.to_dict()
	GameState.reset()
	check(GameState.has_value(GameState.DOORS, DOOR), "recreada tras reset")
	check(not FacilityManager.is_open(DOOR), "cerrada tras reset")
	check(not FacilityManager.is_system_active(Ids.SYSTEM_DECON), "sistema inactivo tras reset")
	GameState.from_dict(saved)
	check(FacilityManager.is_open(DOOR), "abierta tras cargar")
	check(FacilityManager.is_system_active(Ids.SYSTEM_DECON), "sistema activo tras cargar")


func test_find_path() -> void:
	FacilityLayout.register_all_doors()
	check_eq(FacilityManager.find_path(Ids.ROOM_LAB, Ids.ROOM_ISOLATION),
			[Ids.DOOR_LAB, Ids.DOOR_DECON, Ids.DOOR_ISOLATION] as Array[StringName], "camino largo")
	check_eq(FacilityManager.find_path(Ids.ROOM_LAB, Ids.ROOM_LAB), [] as Array[StringName], "misma")
	check_eq(FacilityManager.find_path(Ids.ROOM_LAB, &"nada"), [] as Array[StringName], "inexistente")
	check_eq(FacilityManager.get_rooms_of(Ids.DOOR_LAB),
			[Ids.ROOM_CORRIDOR, Ids.ROOM_LAB] as Array[StringName], "habitaciones")


func test_lockdown_is_always_recoverable() -> void:
	FacilityLayout.register_all_doors()
	_request(Ids.DOOR_LAB, Ids.ACTION_OPEN)
	check(_request(Ids.SYSTEM_LOCKDOWN, Ids.ACTION_TOGGLE), "activar")
	for door: StringName in FacilityLayout.DOORS:
		var manual := door == Ids.DOOR_ELECTRICAL
		check_eq(FacilityManager.is_locked(door), not manual, "bloqueo de %s" % door)
		check(not FacilityManager.is_open(door), "%s cerrada" % door)
		check(_request(door, Ids.ACTION_OPEN if manual else Ids.ACTION_BYPASS), "salida por %s" % door)
	check(_request(Ids.SYSTEM_LOCKDOWN, Ids.ACTION_TOGGLE), "desactivar")
	check(not FacilityManager.is_locked(Ids.DOOR_LAB), "laboratorio libre")
	check(FacilityManager.is_locked(Ids.DOOR_DECON), "el mecanismo sigue bloqueando")


func test_lockdown_closes_bypassed_doors() -> void:
	_register({"mechanism": MECHANISM})
	_request(DOOR, Ids.ACTION_BYPASS)
	_request(Ids.SYSTEM_LOCKDOWN, Ids.ACTION_TOGGLE)
	check(not FacilityManager.is_open(DOOR), "cerrada")


func test_decon_requires_cycle() -> void:
	_register({"airlock": true})
	_register({"airlock": true}, DOOR_B)
	_request(DOOR_B, Ids.ACTION_OPEN)
	_request(Ids.SYSTEM_DECON, Ids.ACTION_TOGGLE)
	check(not FacilityManager.is_open(DOOR_B), "activar cierra las esclusas")
	check(_request(DOOR, Ids.ACTION_OPEN), "inicia ciclo")
	check(not FacilityManager.is_open(DOOR), "aún cerrada")
	check_eq(FacilityManager.get_lock_reason(DOOR_B), FacilityManager.LOCK_CYCLE, "la otra espera")
	FacilityManager.advance(AirlockCycle.DURATION * 0.5)
	var saved := GameState.to_dict()
	GameState.reset()
	GameState.from_dict(saved)
	check(not FacilityManager.is_open(DOOR), "a medio ciclo")
	FacilityManager.advance(AirlockCycle.DURATION * 0.5 + 0.1)
	check(FacilityManager.is_open(DOOR), "abre al terminar, también tras cargar")
	check(_request(DOOR_B, Ids.ACTION_OPEN), "ciclo de la otra")
	check(not FacilityManager.is_open(DOOR), "nunca dos abiertas")
	check(_request(DOOR_B, Ids.ACTION_BYPASS), "bypass interrumpe el ciclo")
	check(FacilityManager.is_open(DOOR_B) and not AirlockCycle.is_running(), "abierta sin ciclo")


func test_decon_cycle_respects_other_locks() -> void:
	_register({"airlock": true, "mechanism": MECHANISM})
	_announce(MECHANISM, true)
	_request(Ids.SYSTEM_DECON, Ids.ACTION_TOGGLE)
	_request(DOOR, Ids.ACTION_OPEN)
	_announce(MECHANISM, false)
	FacilityManager.advance(AirlockCycle.DURATION + 0.1)
	check(not FacilityManager.is_open(DOOR) and FacilityManager.is_locked(DOOR), "sigue sellada")


func test_invalid_registration() -> void:
	expected_errors = 2
	FacilityManager.register_door(DOOR, {})
	FacilityManager.set_locked(DOOR, true)
	check(not FacilityManager.has_door(DOOR), "rechazada")


func test_every_room_belongs_to_one_sector() -> void:
	var owners := {}
	for file in ResourceLoader.list_directory("res://resources/sectors"):
		var sector := load("res://resources/sectors/" + file) as SectorData
		check_eq(String(sector.id), file.get_basename(), "id")
		for room in sector.rooms:
			check(FacilityLayout.ROOMS.has(room) and not owners.has(room), "%s una vez" % room)
			owners[room] = sector.id
	for room: StringName in FacilityLayout.ROOMS:
		check(owners.has(room), "sector de %s" % room)
