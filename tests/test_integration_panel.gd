extends TestCase

const PANEL := preload("res://ui/puzzle_panel.tscn")


func before_each() -> void:
	PrototypePuzzles.create_all()


func test_panel_edits_real_puzzle_through_world_actions() -> void:
	var panel: PuzzlePanel = PANEL.instantiate()
	add_child(panel)
	var seen: Array[StringName] = []
	var listener := func(_a: StringName, target: StringName, _x: StringName, _p: Dictionary) -> void:
		seen.append(target)
	EventBus.world_action_performed.connect(listener)
	Inventory.add(Ids.ITEM_FUSE, 5)
	Inventory.add(Ids.ITEM_CABLE, 5)
	Inventory.add(Ids.ITEM_RELAY, 5)
	check(panel.open(Ids.PUZZLE_DECON), "abre")
	var before := PuzzleManager.get_difficulty(Ids.PUZZLE_DECON)
	var added := panel.add_component(PuzzleTypes.SWITCH)
	check(not added.is_empty(), "añade")
	check(panel.connect_nodes(added, &"and_door"), "conecta")
	check(PuzzleManager.get_difficulty(Ids.PUZZLE_DECON) > before, "sube la dificultad")
	check(panel.set_input(added, true), "conmuta")
	check(PuzzleManager.is_component_active(Ids.PUZZLE_DECON, added), "queda activo")
	check(not panel.remove_component(&"fuse_power"), "pieza fija")
	panel.close()
	EventBus.world_action_performed.disconnect(listener)
	check_eq(seen.size(), 3, "acciones observables por el parásito")


func test_edit_rejects_bad_params() -> void:
	for params: Dictionary in [{}, {"method": &"queue_free", "arguments": []},
			{"method": &"add_component", "arguments": [1, 2]},
			{"method": &"add_component", "arguments": [&"x"]}]:
		check(not WorldActions.request(Ids.SCIENTIST, Ids.PUZZLE_DECON, Ids.ACTION_EDIT, params), str(params))
