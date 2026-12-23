extends TestCase

const TARGET := &"test_target"

var _calls := 0
var _path := "user://test_core_%d.json" % OS.get_process_id()


func after_each() -> void:
	WorldActions.unregister(TARGET)
	if FileAccess.file_exists(_path):
		DirAccess.remove_absolute(_path)


func _handler(_actor: StringName, _params: Dictionary) -> bool:
	_calls += 1
	return true


func test_state_returns_copies() -> void:
	GameState.set_value(GameState.FLAGS, &"list", [1])
	GameState.get_value(GameState.FLAGS, &"list").append(2)
	check_eq(GameState.get_value(GameState.FLAGS, &"list"), [1], "copia")


func test_state_emits_only_on_change() -> void:
	var count := [0]
	var listener := func(_s: StringName, _i: StringName, _v: Variant) -> void: count[0] += 1
	GameState.value_changed.connect(listener)
	GameState.set_value(GameState.FLAGS, &"a", 1)
	GameState.set_value(GameState.FLAGS, &"a", 1)
	GameState.value_changed.disconnect(listener)
	check_eq(count[0], 1, "emisiones")


func test_unknown_section_is_rejected() -> void:
	expected_errors = 1
	GameState.set_value(&"nope", &"a", 1)
	check(not GameState.has_value(&"nope", &"a"), "no debe guardarse")


func test_switch_keeps_world_state() -> void:
	GameState.set_value(GameState.DOORS, Ids.DOOR_LAB, {"open": true})
	check(await ConsciousnessManager.request_switch(Ids.PARASITE, &"test"), "cambio aceptado")
	check_eq(ConsciousnessManager.get_host(), Ids.PARASITE, "host")
	check_eq(GameState.get_value(GameState.DOORS, Ids.DOOR_LAB), {"open": true}, "puerta")
	check(not await ConsciousnessManager.request_switch(Ids.PARASITE, &"test"), "mismo host")


func test_transition_blocks_actions_and_saving() -> void:
	WorldActions.register(TARGET, &"use", _handler)
	ConsciousnessManager.transition_seconds = 0.05
	ConsciousnessManager.request_switch(Ids.PARASITE, &"test")
	check(not WorldActions.request(Ids.SCIENTIST, TARGET, &"use"), "acción bloqueada")
	check_eq(SaveManager.save_game(_path), ERR_BUSY, "guardado bloqueado")
	await EventBus.host_changed
	check(WorldActions.request(Ids.PARASITE, TARGET, &"use"), "acción tras transición")


func test_restore_cancels_transition() -> void:
	ConsciousnessManager.transition_seconds = 0.05
	ConsciousnessManager.request_switch(Ids.PARASITE, &"test")
	GameState.reset()
	await get_tree().create_timer(0.12).timeout
	check_eq(ConsciousnessManager.get_host(), Ids.SCIENTIST, "host tras cancelar")
	check(not ConsciousnessManager.is_transitioning, "sin transición")


func test_only_host_can_act() -> void:
	WorldActions.register(TARGET, &"use", _handler, 3)
	check(not WorldActions.request(Ids.PARASITE, TARGET, &"use"), "parásito dormido")
	check(WorldActions.request(Ids.SCIENTIST, TARGET, &"use"), "científico despierto")
	check(not WorldActions.request(Ids.SCIENTIST, TARGET, &"other"), "acción inexistente")
	check_eq(_calls, 1, "llamadas")
	check_eq(WorldActions.get_difficulty(TARGET, &"use"), 3, "dificultad")


func test_condition_blocks_action() -> void:
	WorldActions.register(TARGET, &"use", _handler, 0, func(_a: StringName) -> bool: return false)
	check(not WorldActions.request(Ids.SCIENTIST, TARGET, &"use"), "condición")
	check_eq(_calls, 0, "llamadas")


func test_save_round_trip_keeps_types() -> void:
	var transform := Transform3D(Basis.IDENTITY, Vector3(1, 2.5, -3))
	GameState.set_value(GameState.OBJECTS, &"crate", {"transform": transform, "count": 2, "id": &"x"})
	check_eq(SaveManager.save_game(_path), OK, "guardar")
	check_eq(SaveManager.save_game(_path), OK, "sobrescribir")
	GameState.reset()
	check_eq(SaveManager.load_game(_path), OK, "cargar")
	var crate: Dictionary = GameState.get_value(GameState.OBJECTS, &"crate", {})
	check_eq(crate.get("transform"), transform, "transform")
	check_eq(crate.get("count"), 2, "entero")
	check_eq(crate.get("id"), &"x", "StringName")


func test_corrupt_save_keeps_state() -> void:
	var file := FileAccess.open(_path, FileAccess.WRITE)
	file.store_string("{roto")
	file.close()
	GameState.set_value(GameState.FLAGS, &"a", 1)
	check_eq(SaveManager.load_game(_path), ERR_FILE_CORRUPT, "corrupto")
	check_eq(GameState.get_value(GameState.FLAGS, &"a"), 1, "estado intacto")


func test_interactable_routes_through_world_actions() -> void:
	var body := StaticBody3D.new()
	var interactable := Interactable.new()
	interactable.target_id = TARGET
	interactable.action = &"use"
	body.add_child(interactable)
	add_child(body)
	WorldActions.register(TARGET, &"use", _handler)
	check(Interactable.find_on(body) == interactable, "detección")
	check(Interactable.find_on(null) == null, "nulo")
	check(interactable.interact(Ids.SCIENTIST), "interacción")
	check(not interactable.interact(Ids.PARASITE), "no host")
	check_eq(_calls, 1, "llamadas")
