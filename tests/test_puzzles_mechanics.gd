extends TestCase
## Mecánicas de orden, acoplamiento, símbolos y peso, y los puzles que las usan.

const ID := &"test_mechanism"


func before_each() -> void:
	for item: StringName in [Ids.ITEM_FUSE, Ids.ITEM_CABLE, Ids.ITEM_RELAY, Ids.ITEM_KEYCARD, Ids.ITEM_GEAR]:
		GameState.set_value(GameState.INVENTORY, item, 20)


func _gate(type: StringName, sources: int) -> void:
	var components := {&"gate": {"type": type}}
	var connections: Array = []
	for i in sources:
		var id := StringName("s%d" % i)
		components[id] = {"type": PuzzleTypes.SWITCH}
		connections.append([id, &"gate"])
	check(PuzzleManager.create_mechanism(ID, {"components": components, "connections": connections,
			"output": &"gate"}), "crear: " + PuzzleManager.get_last_error())


func _toggle(mechanism: StringName, component: StringName) -> bool:
	return WorldActions.request(Ids.SCIENTIST, PuzzleManager.get_source_target(mechanism, component),
			Ids.ACTION_TOGGLE)


func _press(components: Array, mechanism: StringName = ID) -> void:
	for component: StringName in components:
		check(_toggle(mechanism, component), "acciona %s" % component)


func test_sequencer_only_accepts_connection_order() -> void:
	_gate(PuzzleTypes.SEQUENCER, 3)
	_press([&"s0", &"s1", &"s2"])
	check(PuzzleManager.get_output(ID), "orden correcto")
	_press([&"s1"])
	check(not PuzzleManager.get_output(ID), "apagar una rompe la secuencia")
	_press([&"s1"])
	check(not PuzzleManager.get_output(ID), "la siguiente también hay que repetirla")
	_press([&"s2", &"s2"])
	check(PuzzleManager.get_output(ID), "retomada desde donde se rompió")
	_press([&"s0", &"s1", &"s2"])
	_press([&"s1", &"s0", &"s2"])
	check(not PuzzleManager.get_output(ID), "todas activas en mal orden")


func test_balance_needs_exactly_two() -> void:
	_gate(PuzzleTypes.BALANCE, 3)
	var expected := [false, false, false, true, false, true, true, false]
	for i in 8:
		for bit in 3:
			PuzzleManager.set_input(ID, StringName("s%d" % bit), (i >> bit) & 1 == 1)
		check_eq(PuzzleManager.get_output(ID), expected[i], "combinación %d" % i)


func test_gear_moves_both_and_rejects_other_sources() -> void:
	_gate(PuzzleTypes.AND, 2)
	check(PuzzleManager.add_component(ID, &"g", PuzzleTypes.GEAR), "engranaje")
	check(PuzzleManager.connect_components(ID, &"s0", &"g"), "primera")
	_press([&"s0"])
	check(not PuzzleManager.is_component_active(ID, &"s1"), "con una sola pieza no arrastra")
	check(not PuzzleManager.connect_components(ID, &"s1", &"g"), "una activa y otra no: sin solución")
	_press([&"s0"])
	var before := PuzzleManager.get_difficulty(ID)
	check(PuzzleManager.connect_components(ID, &"s1", &"g"), "segunda")
	check(PuzzleManager.get_difficulty(ID) > before, "más difícil")
	_press([&"s1"])
	check(PuzzleManager.get_output(ID), "se mueven juntas")
	check(PuzzleManager.add_component(ID, &"f", PuzzleTypes.FUSE), "fusible")
	check(PuzzleManager.add_component(ID, &"g2", PuzzleTypes.GEAR), "otro engranaje")
	check(not PuzzleManager.connect_components(ID, &"f", &"g2"), "un fusible no se acopla")


func test_dial_is_engraved_by_the_player() -> void:
	_gate(PuzzleTypes.AND, 1)
	check(PuzzleManager.add_component(ID, &"d", PuzzleTypes.DIAL), "rueda")
	check(PuzzleManager.connect_components(ID, &"d", &"gate"), "conectar")
	_press([&"d", &"d", &"s0"])
	var edit := {"method": &"engrave_component", "arguments": [&"d"]}
	check(WorldActions.request(Ids.SCIENTIST, ID, Ids.ACTION_EDIT, edit), "grabar")
	check(PuzzleManager.get_output(ID), "la clave es la que mostraba")
	_press([&"d"])
	check(not PuzzleManager.get_output(ID), "un paso más la cierra")
	for i in PuzzleTypes.SYMBOLS.size() - 1:
		check(not PuzzleManager.get_output(ID), "símbolo equivocado %d" % i)
		_press([&"d"])
	check(PuzzleManager.get_output(ID), "vuelta completa")
	check(not PuzzleManager.engrave_component(ID, &"s0"), "un interruptor no se graba")
	check(PrototypePuzzles.create_all(), "instalación")
	check(not PuzzleManager.engrave_component(Ids.PUZZLE_ARCHIVE, &"dial_first"), "clave fija")


func test_physical_sources_cannot_be_used_by_hand() -> void:
	check(PrototypePuzzles.create_all(), "instalación")
	check(not _toggle(Ids.PUZZLE_OPTICS, &"beam_receiver"), "receptor")
	check(not _toggle(Ids.PUZZLE_WEIGHTS, &"plate_north"), "plato")
	check(not PuzzleManager.add_component(Ids.PUZZLE_DECON, &"p", PuzzleTypes.PLATE), "no se instala")


func test_every_installation_puzzle_has_a_solution_that_works() -> void:
	check(PrototypePuzzles.create_all(), "instalación: " + PuzzleManager.get_last_error())
	for id: StringName in PrototypePuzzles.get_definitions():
		var steps: Variant = PuzzleSolver.find_steps(PuzzleManager.get_mechanism(id))
		check(steps != null and not steps.is_empty(), "%s tiene pasos" % id)
		for source: StringName in (steps if steps != null else []):
			PuzzleManager.set_input(id, source, not PuzzleManager.is_component_active(id, source))
			PuzzleManager.advance(10.0)
		check(PuzzleManager.get_output(id), "%s resuelto" % id)


func test_cooling_and_rods_as_documented() -> void:
	check(PrototypePuzzles.create_all(), "instalación")
	_press([&"valve_purge", &"valve_intake", &"valve_exchanger", &"valve_return"], Ids.PUZZLE_COOLING)
	check(PuzzleManager.get_output(Ids.PUZZLE_COOLING), "arranque en frío")
	_press([&"rod_1", &"rod_3"], Ids.PUZZLE_CORE)
	check(PuzzleManager.get_output(Ids.PUZZLE_CORE), "barras")
	_press([&"dial_first"], Ids.PUZZLE_ARCHIVE)
	_press([&"dial_second", &"dial_second", &"dial_second"], Ids.PUZZLE_ARCHIVE)
	check(not PuzzleManager.get_output(Ids.PUZZLE_ARCHIVE), "faltan símbolos")
	_press([&"dial_third", &"dial_third", &"dial_third", &"dial_third", &"dial_third"], Ids.PUZZLE_ARCHIVE)
	check(PuzzleManager.get_output(Ids.PUZZLE_ARCHIVE), "Ojo, Raíz, Luna")


## Otra forma de sellar: sin relés, acoplando la válvula de la propia puerta.
func test_gear_seals_decon() -> void:
	check(PrototypePuzzles.create_all(), "instalación")
	var id := Ids.PUZZLE_DECON
	check(PuzzleManager.add_component(id, &"x", PuzzleTypes.SWITCH), "interruptor")
	check(PuzzleManager.add_component(id, &"g", PuzzleTypes.GEAR), "engranaje")
	check(PuzzleManager.connect_components(id, &"valve_pressure", &"g"), "válvula")
	check(PuzzleManager.connect_components(id, &"x", &"g"), "acoplar")
	check(PuzzleManager.get_difficulty(id) >= GameDirector.SEAL_DIFFICULTY, "sellada")


func test_progress_survives_saving() -> void:
	var path := "user://test_mechanics_%d.json" % OS.get_process_id()
	_gate(PuzzleTypes.SEQUENCER, 3)
	_press([&"s0", &"s1"])
	check_eq(SaveManager.save_game(path), OK, "guardar")
	GameState.reset()
	check_eq(SaveManager.load_game(path), OK, "cargar")
	DirAccess.remove_absolute(path)
	_press([&"s2"])
	check(PuzzleManager.get_output(ID), "la secuencia continúa")


## El peor caso (todas las fuentes y sin solución) no debe notarse al construir.
func test_solver_is_fast_enough() -> void:
	var components := {&"seq": {"type": PuzzleTypes.SEQUENCER}, &"n": {"type": PuzzleTypes.NOT},
			&"gate": {"type": PuzzleTypes.AND}}
	var connections: Array = [[&"seq", &"gate"], [&"s0", &"n"], [&"n", &"gate"]]
	for i in 8:
		var id := StringName("s%d" % i)
		components[id] = {"type": PuzzleTypes.SWITCH}
		connections.append([id, &"seq" if i < 4 else &"gate"])
	var definition := {"components": components, "connections": connections, "output": &"gate"}
	var start := Time.get_ticks_msec()
	check(not PuzzleSolver.is_solvable(PuzzleDefinition.normalize(definition)), "contradicción detectada")
	var spent := Time.get_ticks_msec() - start
	print("solver: %d ms" % spent)
	check(spent < 400, "tarda %d ms" % spent)
