extends TestCase
## Lógica de mecanismos: compuertas, temporizadores, reglas de construcción, dificultad y guardado.

const ID := &"test_mechanism"

var _path := "user://test_puzzles_%d.json" % OS.get_process_id()
var _outputs: Array[bool] = []
var _original_inventory: Script


## Sustituto mínimo mientras el módulo de inventario no esté integrado.
class FakeInventory extends Node:
	func consume(cost: Dictionary) -> bool:
		for id: StringName in cost:
			if GameState.get_value(GameState.INVENTORY, id, 0) < cost[id]:
				return false
		for id: StringName in cost:
			add(id, -cost[id])
		return true

	func add(id: StringName, amount: int) -> void:
		GameState.set_value(GameState.INVENTORY, id, GameState.get_value(GameState.INVENTORY, id, 0) + amount)


func before_each() -> void:
	_original_inventory = Inventory.get_script()
	EventBus.mechanism_output_changed.connect(_on_output)
	_set_stock(20)


func after_each() -> void:
	EventBus.mechanism_output_changed.disconnect(_on_output)
	if Inventory.get_script() != _original_inventory:
		Inventory.set_script(_original_inventory)
	if FileAccess.file_exists(_path):
		DirAccess.remove_absolute(_path)


func _on_output(id: StringName, active: bool) -> void:
	if id == ID:
		_outputs.append(active)


func _set_stock(amount: int) -> void:
	for item: StringName in [Ids.ITEM_FUSE, Ids.ITEM_CABLE, Ids.ITEM_RELAY, Ids.ITEM_KEYCARD, Ids.ITEM_GEAR]:
		GameState.set_value(GameState.INVENTORY, item, amount)


func _stock(item: StringName) -> int:
	return GameState.get_value(GameState.INVENTORY, item, 0)


## Fuentes s0..sN conectadas a una única compuerta "gate", que es la salida.
func _gate(type: StringName, sources: int, extra: Dictionary = {}) -> Dictionary:
	var components := {&"gate": {"type": type, "active": false}}
	var connections: Array = []
	for i in sources:
		var id := StringName("s%d" % i)
		components[id] = {"type": PuzzleTypes.SWITCH, "active": false}
		connections.append([id, &"gate"])
	var definition := {"components": components, "connections": connections, "output": &"gate",
			"allowed_types": PuzzleTypes.ALL, "max_components": 12, "locked_components": [],
			"base_difficulty": 1}
	definition.merge(extra, true)
	return definition


func _create(definition: Dictionary) -> void:
	check(PuzzleManager.create_mechanism(ID, definition), "crear: " + PuzzleManager.get_last_error())


func _advance_in_steps(seconds: float) -> void:
	for i in roundi(seconds * 10.0):
		PuzzleManager.advance(0.1)


func test_truth_tables() -> void:
	var tables := {
		PuzzleTypes.AND: [false, false, false, true],
		PuzzleTypes.OR: [false, true, true, true],
		PuzzleTypes.XOR: [false, true, true, false],
	}
	for type: StringName in tables:
		GameState.reset()
		_create(_gate(type, 2))
		for i in 4:
			PuzzleManager.set_input(ID, &"s0", i & 1 == 1)
			PuzzleManager.set_input(ID, &"s1", i & 2 == 2)
			check_eq(PuzzleManager.get_output(ID), tables[type][i], "%s %d" % [type, i])
	for type: StringName in [PuzzleTypes.NOT, PuzzleTypes.RELAY]:
		GameState.reset()
		_create(_gate(type, 1))
		check_eq(PuzzleManager.get_output(ID), type == PuzzleTypes.NOT, "%s 0" % type)
		PuzzleManager.set_input(ID, &"s0", true)
		check_eq(PuzzleManager.get_output(ID), type == PuzzleTypes.RELAY, "%s 1" % type)


func test_gates_without_inputs_are_false() -> void:
	for type in PuzzleTypes.ALL:
		if not PuzzleTypes.is_source(type):
			check(not PuzzleEvaluator.evaluate_type(type, 0, 0), String(type))


func test_every_source_type_drives_output() -> void:
	for type in PuzzleTypes.SOURCES:
		GameState.reset()
		_create({"components": {&"a": {"type": type}, &"r": {"type": PuzzleTypes.RELAY}},
				"connections": [[&"a", &"r"]], "output": &"r"})
		check(PuzzleManager.set_input(ID, &"a", true), "entrada %s" % type)
		check(PuzzleManager.get_output(ID), "salida %s" % type)


func test_output_signal_only_on_change() -> void:
	_create(_gate(PuzzleTypes.AND, 2))
	PuzzleManager.set_input(ID, &"s0", true)
	PuzzleManager.set_input(ID, &"s1", true)
	PuzzleManager.set_input(ID, &"s1", true)
	PuzzleManager.set_input(ID, &"s0", false)
	check_eq(_outputs, [true, false] as Array[bool], "emisiones")
	check(not PuzzleManager.set_input(ID, &"gate", true), "solo las fuentes admiten entrada")
	check(not PuzzleManager.set_input(&"nope", &"s0", true), "mecanismo inexistente")


func test_timer_needs_continuous_input() -> void:
	var definition := _gate(PuzzleTypes.TIMER, 1)
	definition["components"][&"gate"]["duration"] = 2.0
	_create(definition)
	PuzzleManager.advance(10.0)
	check(not PuzzleManager.get_output(ID), "sin entrada no cuenta")
	PuzzleManager.set_input(ID, &"s0", true)
	_advance_in_steps(1.9)
	check(not PuzzleManager.get_output(ID), "antes del plazo")
	PuzzleManager.set_input(ID, &"s0", false)
	PuzzleManager.set_input(ID, &"s0", true)
	_advance_in_steps(1.9)
	check(not PuzzleManager.get_output(ID), "se reinicia al perder la entrada")
	_advance_in_steps(0.1)
	check(PuzzleManager.get_output(ID), "vence")
	PuzzleManager.set_input(ID, &"s0", false)
	check(not PuzzleManager.get_output(ID), "se apaga al instante")


func test_chained_timers_share_a_long_step() -> void:
	var definition := {
		"components": {&"a": {"type": PuzzleTypes.SWITCH}, &"t1": {"type": PuzzleTypes.TIMER, "duration": 3.0},
				&"t2": {"type": PuzzleTypes.TIMER, "duration": 3.0}},
		"connections": [[&"a", &"t1"], [&"t1", &"t2"]], "output": &"t2",
	}
	_create(definition)
	PuzzleManager.set_input(ID, &"a", true)
	PuzzleManager.advance(5.0)
	check(PuzzleManager.is_component_active(ID, &"t1"), "primero")
	check(not PuzzleManager.get_output(ID), "segundo pendiente")
	PuzzleManager.advance(1.0)
	check(PuzzleManager.get_output(ID), "segundo")


func test_counting_does_not_write_every_step() -> void:
	_create(_gate(PuzzleTypes.TIMER, 1))
	PuzzleManager.set_input(ID, &"s0", true)
	var writes := [0]
	var listener := func(_s: StringName, _i: StringName, _v: Variant) -> void: writes[0] += 1
	GameState.value_changed.connect(listener)
	_advance_in_steps(4.0)
	check_eq(writes[0], 0, "escrituras contando")
	_advance_in_steps(5.0)
	check_eq(writes[0], 1, "escrituras al vencer")
	GameState.value_changed.disconnect(listener)


func test_cycles_and_bad_connections_are_rejected() -> void:
	_create(_gate(PuzzleTypes.OR, 1))
	check(PuzzleManager.add_component(ID, &"r1", PuzzleTypes.RELAY), "r1")
	check(PuzzleManager.add_component(ID, &"r2", PuzzleTypes.RELAY), "r2")
	check(PuzzleManager.connect_components(ID, &"r1", &"r2"), "r1-r2")
	var before := PuzzleManager.get_mechanism(ID)
	check(not PuzzleManager.connect_components(ID, &"r2", &"r1"), "ciclo")
	check(not PuzzleManager.connect_components(ID, &"gate", &"gate"), "bucle propio")
	check(not PuzzleManager.connect_components(ID, &"r1", &"r2"), "duplicada")
	check(not PuzzleManager.connect_components(ID, &"r1", &"nope"), "destino inexistente")
	check(not PuzzleManager.disconnect_components(ID, &"r2", &"gate"), "no conectados")
	check_eq(PuzzleManager.get_mechanism(ID), before, "estado intacto")


func test_connection_limits() -> void:
	_create(_gate(PuzzleTypes.OR, 5))
	check(PuzzleManager.add_component(ID, &"extra", PuzzleTypes.SWITCH), "extra")
	check(not PuzzleManager.connect_components(ID, &"extra", &"gate"), "entradas de OR")
	check(not PuzzleManager.connect_components(ID, &"extra", &"s0"), "las fuentes no tienen entradas")
	for i in 3:
		var id := StringName("r%d" % i)
		check(PuzzleManager.add_component(ID, id, PuzzleTypes.RELAY), "relé")
		check(PuzzleManager.connect_components(ID, &"extra", id), "salida %d" % i)
	check(PuzzleManager.add_component(ID, &"r3", PuzzleTypes.RELAY), "relé")
	check(not PuzzleManager.connect_components(ID, &"extra", &"r3"), "salidas de la fuente")


func test_component_rules() -> void:
	_create(_gate(PuzzleTypes.AND, 2, {"allowed_types": [PuzzleTypes.RELAY], "max_components": 4,
			"locked_components": [&"s0", &"s1"]}))
	check(not PuzzleManager.add_component(ID, &"x", PuzzleTypes.NOT), "tipo no permitido")
	check(not PuzzleManager.add_component(ID, &"s0", PuzzleTypes.RELAY), "id repetido")
	check(PuzzleManager.add_component(ID, &"r0", PuzzleTypes.RELAY), "permitido")
	check(not PuzzleManager.add_component(ID, &"r1", PuzzleTypes.RELAY), "máximo")
	check(not PuzzleManager.remove_component(ID, &"s0"), "bloqueado")
	check(not PuzzleManager.remove_component(ID, &"gate"), "la salida no se quita")
	check(PuzzleManager.remove_component(ID, &"r0"), "quitar")
	check(not PuzzleManager.remove_component(ID, &"r0"), "ya no existe")


func test_source_count_is_limited() -> void:
	_create(_gate(PuzzleTypes.OR, 1))
	for i in PuzzleValidator.MAX_SOURCES - 1:
		check(PuzzleManager.add_component(ID, StringName("x%d" % i), PuzzleTypes.SWITCH), "entrada %d" % i)
	check(not PuzzleManager.add_component(ID, &"last", PuzzleTypes.SWITCH), "exceso")


func test_locked_wiring_cannot_be_cut() -> void:
	_create(_gate(PuzzleTypes.AND, 2, {"locked_components": [&"s0", &"gate"]}))
	check(not PuzzleManager.disconnect_components(ID, &"s0", &"gate"), "cableado fijo")
	check(PuzzleManager.disconnect_components(ID, &"s1", &"gate"), "cableado libre")


func test_player_cannot_make_it_unsolvable() -> void:
	_create(_gate(PuzzleTypes.AND, 1))
	check(not PuzzleManager.disconnect_components(ID, &"s0", &"gate"), "salida sin entradas")
	check(not PuzzleManager.remove_component(ID, &"s0"), "única fuente")
	check(PuzzleManager.add_component(ID, &"n", PuzzleTypes.NOT), "NOT")
	check(not PuzzleManager.connect_components(ID, &"n", &"gate"), "NOT sin entrada deja la salida muerta")
	check(PuzzleManager.connect_components(ID, &"s0", &"n"), "fuente a NOT")
	check(not PuzzleManager.connect_components(ID, &"n", &"gate"), "A y no A")
	check(PuzzleManager.add_component(ID, &"t", PuzzleTypes.TIMER), "temporizador")
	check(PuzzleManager.disconnect_components(ID, &"s0", &"n"), "soltar NOT")
	check(PuzzleManager.connect_components(ID, &"s0", &"t"), "fuente a temporizador")
	check(PuzzleManager.connect_components(ID, &"t", &"n"), "temporizador a NOT")
	check(not PuzzleManager.connect_components(ID, &"n", &"gate"), "un pulso transitorio no es solución")


func test_random_edits_stay_solvable() -> void:
	_create(_gate(PuzzleTypes.AND, 2))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var accepted := 0
	for step in 400:
		var ids: Array = PuzzleManager.get_mechanism(ID)["components"].keys()
		var a: StringName = ids[rng.randi() % ids.size()]
		var b: StringName = ids[rng.randi() % ids.size()]
		var done := false
		match rng.randi() % 5:
			0:
				done = PuzzleManager.add_component(ID, StringName("c%d" % step),
						PuzzleTypes.ALL[rng.randi() % PuzzleTypes.ALL.size()])
			1:
				done = PuzzleManager.remove_component(ID, a)
			2, 3:
				done = PuzzleManager.connect_components(ID, a, b)
			4:
				done = PuzzleManager.disconnect_components(ID, a, b)
		if done:
			accepted += 1
			var steps: Variant = PuzzleSolver.find_steps(PuzzleManager.get_mechanism(ID))
			check(steps != null, "sin solución en el paso %d" % step)
			PuzzleManager.advance(100.0)
			for source: StringName in (steps if steps != null else []):
				PuzzleManager.set_input(ID, source, not PuzzleManager.is_component_active(ID, source))
				PuzzleManager.advance(100.0)
			if not PuzzleManager.get_output(ID):
				check(false, "sin salida en el paso %d" % step)
				return
	check(accepted > 40, "ediciones aceptadas: %d" % accepted)


func test_invalid_definitions_are_rejected() -> void:
	check(not PuzzleManager.create_mechanism(ID, {}), "vacía")
	check(not PuzzleManager.create_mechanism(&"", _gate(PuzzleTypes.OR, 1)), "sin id")
	check(not PuzzleManager.create_mechanism(ID, _gate(PuzzleTypes.OR, 0)), "sin solución")
	check(not PuzzleManager.create_mechanism(ID, _gate(&"magic", 1)), "tipo desconocido")
	check(not PuzzleManager.create_mechanism(ID, _gate(PuzzleTypes.OR, 1, {"output": &"nope"})), "sin salida")
	check(not PuzzleManager.has_mechanism(ID), "no se guarda")


func test_costs_and_refunds() -> void:
	if not Inventory.has_method("consume"):
		Inventory.set_script(FakeInventory)
	_create(_gate(PuzzleTypes.OR, 1))
	_set_stock(1)
	check(PuzzleManager.add_component(ID, &"a", PuzzleTypes.AND), "con materiales")
	check_eq(_stock(Ids.ITEM_RELAY), 0, "relé gastado")
	check_eq(_stock(Ids.ITEM_CABLE), 0, "cable gastado")
	check(not PuzzleManager.add_component(ID, &"b", PuzzleTypes.NOT), "sin materiales")
	check(not PuzzleManager.get_mechanism(ID)["components"].has(&"b"), "no se añade")
	check(not PuzzleManager.add_component(ID, &"a", PuzzleTypes.FUSE), "id repetido")
	check_eq(_stock(Ids.ITEM_FUSE), 1, "un rechazo no cobra")
	check(PuzzleManager.remove_component(ID, &"a"), "quitar")
	check_eq(_stock(Ids.ITEM_RELAY), 1, "relé devuelto")
	check_eq(_stock(Ids.ITEM_CABLE), 1, "cable devuelto")


func test_component_data() -> void:
	for type in PuzzleTypes.ALL:
		var data := PuzzleTypes.get_data(type)
		check(data != null and data.id == type, "datos de %s" % type)
		check(not data.item_cost.is_empty(), "coste de %s" % type)
		check_eq(data.max_inputs == 0, PuzzleTypes.is_source(type), "entradas de %s" % type)
	check(PuzzleTypes.get_data(&"nope") == null, "tipo inexistente")


func test_difficulty_grows_with_construction() -> void:
	_create(_gate(PuzzleTypes.AND, 2))
	check_eq(PuzzleManager.get_difficulty(ID), 1, "base")
	var target := PuzzleManager.get_source_target(ID, &"s0")
	check_eq(WorldActions.get_difficulty(target, Ids.ACTION_TOGGLE), 1, "acción base")
	PuzzleManager.add_component(ID, &"x", PuzzleTypes.SWITCH)
	check_eq(PuzzleManager.get_difficulty(ID), 1, "una pieza suelta no complica")
	PuzzleManager.connect_components(ID, &"x", &"gate")
	check_eq(PuzzleManager.get_difficulty(ID), 2, "una condición")
	var previous := 2
	for step: Array in [[&"y", PuzzleTypes.SWITCH, &""], [&"n", PuzzleTypes.NOT, &"y"],
			[&"t", PuzzleTypes.TIMER, &"n"]]:
		check(PuzzleManager.add_component(ID, step[0], step[1]), "añadir")
		if step[2] != &"":
			check(PuzzleManager.connect_components(ID, step[2], step[0]), "conectar")
		check(PuzzleManager.get_difficulty(ID) >= previous, "monótona")
	check(PuzzleManager.connect_components(ID, &"t", &"gate"), "conectar a la salida")
	check_eq(PuzzleManager.get_difficulty(ID), 5, "tope")
	check_eq(WorldActions.get_difficulty(target, Ids.ACTION_TOGGLE), 5, "acción actualizada")
	check_eq(PuzzleManager.get_difficulty(&"nope"), 0, "inexistente")


func test_saved_format() -> void:
	_create(_gate(PuzzleTypes.OR, 1))
	PuzzleManager.set_input(ID, &"s0", true)
	var saved: Dictionary = GameState.get_value(GameState.MECHANISMS, ID)
	check_eq(saved["components"][&"s0"], {"type": &"switch", "active": true}, "fuente")
	check_eq(saved["components"][&"gate"], {"type": &"or", "active": true}, "compuerta")
	check_eq(saved["connections"], [[&"s0", &"gate"]], "conexiones")
	check_eq(saved["output"], &"gate", "salida")


func test_save_and_load_keeps_construction_and_timers() -> void:
	var definition := _gate(PuzzleTypes.AND, 1)
	_create(definition)
	PuzzleManager.add_component(ID, &"t", PuzzleTypes.TIMER)
	PuzzleManager.connect_components(ID, &"s0", &"t")
	PuzzleManager.connect_components(ID, &"t", &"gate")
	PuzzleManager.set_input(ID, &"s0", true)
	_advance_in_steps(3.0)
	var difficulty := PuzzleManager.get_difficulty(ID)
	check_eq(SaveManager.save_game(_path), OK, "guardar")
	var target := PuzzleManager.get_source_target(ID, &"s0")
	GameState.reset()
	check(not PuzzleManager.has_mechanism(ID), "vacío")
	check(not WorldActions.is_available(Ids.SCIENTIST, target, Ids.ACTION_TOGGLE), "acción retirada")
	check_eq(SaveManager.load_game(_path), OK, "cargar")
	check(PuzzleManager.create_mechanism(ID, definition), "crear sobre lo guardado")
	check(PuzzleManager.get_mechanism(ID)["components"].has(&"t"), "conserva lo construido")
	check_eq(PuzzleManager.get_difficulty(ID), difficulty, "dificultad")
	_advance_in_steps(1.9)
	check(not PuzzleManager.get_output(ID), "aún contando")
	_advance_in_steps(0.1)
	check(PuzzleManager.get_output(ID), "reanuda desde 3 s")
	check(WorldActions.request(Ids.SCIENTIST, target, Ids.ACTION_TOGGLE), "acción restaurada")
	check(not PuzzleManager.get_output(ID), "conmutada")
