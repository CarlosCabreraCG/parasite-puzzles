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


func test_panel_offers_and_engraves_dials() -> void:
	var panel: PuzzlePanel = PANEL.instantiate()
	add_child(panel)
	Inventory.add(Ids.ITEM_GEAR, 1)
	Inventory.add(Ids.ITEM_CABLE, 1)
	check(panel.open(Ids.PUZZLE_DECON), "abre")
	var types := panel.get_node("%TypeOption") as OptionButton
	check_eq(types.item_count, PuzzleTypes.BUILDABLE.size(), "solo piezas instalables")
	var dial := panel.add_component(PuzzleTypes.DIAL)
	check(not dial.is_empty(), "añade la rueda")
	check(panel.set_input(dial, true), "gira")
	check(not PuzzleManager.is_component_active(Ids.PUZZLE_DECON, dial), "aún no es la clave")
	check(panel.engrave(dial), "graba")
	check(PuzzleManager.is_component_active(Ids.PUZZLE_DECON, dial), "clave nueva")
	panel.close()
	check(panel.open(Ids.PUZZLE_ARCHIVE), "mecanismo cerrado")
	check_eq(types.item_count, 0, "no admite piezas")
	PuzzleManager.turn_dial(Ids.PUZZLE_ARCHIVE, &"dial_first")
	await get_tree().process_frame
	await get_tree().process_frame
	for row in panel.get_node("%Components").get_children():
		if (row.get_child(0) as Label).text.begins_with("Primera"):
			check((row.get_child(0) as Label).text.contains("Ojo"), "muestra el símbolo")
			check(not (row.get_child(1) as CheckButton).button_pressed, "no delata el acierto")
	panel.close()
