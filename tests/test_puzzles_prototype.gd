extends TestCase
## Puzles del prototipo y sus escenas físicas.

const TERMINAL := preload("res://scenes/puzzles/puzzle_terminal.tscn")
const SOURCE := preload("res://scenes/puzzles/puzzle_source.tscn")


func before_each() -> void:
	for item: StringName in [Ids.ITEM_FUSE, Ids.ITEM_CABLE, Ids.ITEM_RELAY, Ids.ITEM_KEYCARD]:
		GameState.set_value(GameState.INVENTORY, item, 20)
	check(PrototypePuzzles.create_all(), "crear prototipo: " + PuzzleManager.get_last_error())


func _toggle(actor: StringName, mechanism: StringName, component: StringName) -> bool:
	return WorldActions.request(actor, PuzzleManager.get_source_target(mechanism, component),
			Ids.ACTION_TOGGLE)


func _add_source(mechanism: StringName, component: StringName) -> PuzzleSource:
	var source := SOURCE.instantiate() as PuzzleSource
	source.mechanism_id = mechanism
	source.component_id = component
	add_child(source)
	return source


func test_all_start_inactive() -> void:
	for id: StringName in PrototypePuzzles.get_definitions():
		check(not PuzzleManager.get_output(id), String(id))


func test_power() -> void:
	_toggle(Ids.SCIENTIST, Ids.PUZZLE_POWER, &"fuse_main")
	_toggle(Ids.SCIENTIST, Ids.PUZZLE_POWER, &"switch_main")
	check(not PuzzleManager.get_output(Ids.PUZZLE_POWER), "con sobrecarga")
	_toggle(Ids.SCIENTIST, Ids.PUZZLE_POWER, &"switch_overload")
	check(PuzzleManager.get_output(Ids.PUZZLE_POWER), "energía")


func test_security() -> void:
	_toggle(Ids.SCIENTIST, Ids.PUZZLE_SECURITY, &"switch_request")
	PuzzleManager.advance(5.0)
	check(not PuzzleManager.get_output(Ids.PUZZLE_SECURITY), "alarma activa")
	_toggle(Ids.SCIENTIST, Ids.PUZZLE_SECURITY, &"sensor_alarm")
	check(PuzzleManager.get_output(Ids.PUZZLE_SECURITY), "retardo vencido y alarma apagada")


func test_decon_sealed_by_scientist_and_beaten_by_parasite() -> void:
	var id := Ids.PUZZLE_DECON
	for source: StringName in [&"fuse_power", &"valve_pressure", &"sensor_auth"]:
		check(_toggle(Ids.SCIENTIST, id, source), String(source))
	check(PuzzleManager.get_output(id), "abierta")
	var difficulty := PuzzleManager.get_difficulty(id)
	check(PuzzleManager.add_component(id, &"seal", PuzzleTypes.SWITCH), "sello")
	check(PuzzleManager.connect_components(id, &"seal", &"and_door"), "conectar sello")
	check(not PuzzleManager.get_output(id), "sellada")
	check(PuzzleManager.get_difficulty(id) > difficulty, "más difícil")
	check(not _toggle(Ids.PARASITE, id, &"seal"), "el parásito no controla el cuerpo")
	await ConsciousnessManager.request_switch(Ids.PARASITE, &"test")
	check(_toggle(Ids.PARASITE, id, &"seal"), "el parásito usa la fuente añadida")
	check(PuzzleManager.get_output(id), "superada")


func test_real_time_drives_timers() -> void:
	PuzzleManager.create_mechanism(&"quick", {"components": {&"a": {"type": &"switch", "active": true},
			&"t": {"type": &"timer", "duration": 0.1}}, "connections": [[&"a", &"t"]], "output": &"t"})
	await get_tree().create_timer(0.4).timeout
	check(PuzzleManager.get_output(&"quick"), "_process avanza los temporizadores")
	check(not PuzzleManager.is_processing(), "no procesa sin temporizadores en marcha")


func test_source_scene_reflects_and_changes_state() -> void:
	var source := _add_source(Ids.PUZZLE_POWER, &"fuse_main")
	var interactable := Interactable.find_on(source)
	var fuse := source.get_node("Socket/Fuse") as Node3D
	check(source.collision_layer & 4 != 0, "capa interactable")
	check(source.get_node("Socket").visible and not fuse.visible, "zócalo vacío")
	check(interactable.interact(Ids.SCIENTIST), "interacción")
	check(PuzzleManager.is_component_active(Ids.PUZZLE_POWER, &"fuse_main"), "estado")
	check(fuse.visible, "fusible colocado")
	check_eq(interactable.get_interaction_text(), "Fusible principal: extraer", "texto")
	GameState.reset()
	check(not interactable.can_interact(Ids.SCIENTIST), "sin mecanismo")
	check(PrototypePuzzles.create_all(), "recrear")
	check(interactable.can_interact(Ids.SCIENTIST) and not fuse.visible, "estado inicial")


func test_source_scene_shapes() -> void:
	check(_add_source(Ids.PUZZLE_POWER, &"switch_main").get_node("Lever").visible, "palanca")
	check(_add_source(Ids.PUZZLE_DECON, &"valve_pressure").get_node("Wheel").visible, "válvula")
	check(_add_source(Ids.PUZZLE_DECON, &"sensor_auth").get_node("Reader").visible, "lector")


func test_terminal_scene_requests_panel() -> void:
	var terminal := TERMINAL.instantiate() as PuzzleTerminal
	terminal.mechanism_id = Ids.PUZZLE_DECON
	add_child(terminal)
	var requested: Array[StringName] = []
	terminal.panel_requested.connect(func(id: StringName) -> void: requested.append(id))
	var interactable := Interactable.find_on(terminal)
	check(interactable.interact(Ids.SCIENTIST), "interacción")
	check_eq(requested, [Ids.PUZZLE_DECON] as Array[StringName], "señal")
	interactable.interact(Ids.PARASITE)
	check_eq(requested.size(), 1, "el parásito no abre el panel")
	terminal.mechanism_id = &"nope"
	check(not interactable.can_interact(Ids.SCIENTIST), "sin mecanismo")
