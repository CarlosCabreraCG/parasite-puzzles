extends TestCase
## Hud, panel de construcción y menú de pausa.

const MECHANISM := &"test_mechanism"

var _path := "user://test_player_ui_%d.json" % OS.get_process_id()


## Doble mínimo del contrato público de PuzzleManager.
class FakePuzzleManager extends Node:
	var calls: Array = []

	func has_mechanism(id: StringName) -> bool:
		return GameState.has_value(GameState.MECHANISMS, id)

	func get_output(id: StringName) -> bool:
		var state: Dictionary = GameState.get_value(GameState.MECHANISMS, id)
		return state["components"][state["output"]]["active"]

	func set_input(id: StringName, component_id: StringName, active: bool) -> bool:
		calls.append([&"set_input", component_id, active])
		var state: Dictionary = GameState.get_value(GameState.MECHANISMS, id)
		state["components"][component_id]["active"] = active
		GameState.set_value(GameState.MECHANISMS, id, state)
		return true

	func add_component(id: StringName, component_id: StringName, type: StringName) -> bool:
		calls.append([&"add_component", component_id, type])
		var state: Dictionary = GameState.get_value(GameState.MECHANISMS, id)
		state["components"][component_id] = {"type": type, "active": false}
		GameState.set_value(GameState.MECHANISMS, id, state)
		return true

	func remove_component(id: StringName, component_id: StringName) -> bool:
		var state: Dictionary = GameState.get_value(GameState.MECHANISMS, id)
		state["components"].erase(component_id)
		GameState.set_value(GameState.MECHANISMS, id, state)
		return true

	func connect_components(id: StringName, from: StringName, to: StringName) -> bool:
		if from == to:
			return false
		var state: Dictionary = GameState.get_value(GameState.MECHANISMS, id)
		state["connections"].append([from, to])
		GameState.set_value(GameState.MECHANISMS, id, state)
		return true

	func disconnect_components(id: StringName, from: StringName, to: StringName) -> bool:
		var state: Dictionary = GameState.get_value(GameState.MECHANISMS, id)
		state["connections"].erase([from, to])
		GameState.set_value(GameState.MECHANISMS, id, state)
		return true


func after_each() -> void:
	get_tree().paused = false
	if FileAccess.file_exists(_path):
		DirAccess.remove_absolute(_path)


func _add(path: String) -> Node:
	var node := (load(path) as PackedScene).instantiate()
	add_child(node)
	return node


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	get_viewport().push_input(event)


func _open_panel() -> PuzzlePanel:
	GameState.set_value(GameState.MECHANISMS, MECHANISM, {
		"components": {
			&"switch_1": {"type": &"switch", "active": false},
			&"lamp": {"type": &"or", "active": false},
		},
		"connections": [[&"switch_1", &"lamp"]],
		"output": &"lamp",
	})
	var panel := _add("res://ui/puzzle_panel.tscn") as PuzzlePanel
	panel.manager = FakePuzzleManager.new()
	panel.add_child(panel.manager)
	check(panel.open(MECHANISM), "abrir")
	return panel


func test_hud_shows_player_prompts() -> void:
	var hud := _add("res://ui/hud.tscn") as Hud
	var player := _add("res://scenes/player/player.tscn") as FirstPersonController
	hud.bind_player(player)
	player.interaction.prompt_changed.emit("Abrir")
	check_eq((hud.get_node("%Prompt") as Label).text, "[E] Abrir", "texto")
	player.free()
	check_eq((hud.get_node("%Prompt") as Label).text, "", "sin jugador")
	hud.bind_player(null)


func test_hud_objective_and_notifications() -> void:
	var hud := _add("res://ui/hud.tscn") as Hud
	var label := hud.get_node("%Objective") as Label
	EventBus.objective_changed.emit(Ids.OBJECTIVE_SEAL_DECON, &"active")
	check_eq(label.text, "Sella la puerta de descontaminación", "activo")
	EventBus.objective_changed.emit(Ids.OBJECTIVE_SEAL_DECON, &"completed")
	check_eq(label.text, "", "completado")
	GameState.from_dict({GameState.OBJECTIVES: {Ids.OBJECTIVE_SEAL_DECON: &"active"}})
	check(not label.text.is_empty(), "restaurado")
	for i in 6:
		EventBus.notification_requested.emit("Aviso %d" % i, 0.1)
	check_eq(hud.get_node("%Notifications").get_child_count(), Hud.MAX_NOTIFICATIONS, "límite")
	await get_tree().create_timer(0.8).timeout
	check_eq(hud.get_node("%Notifications").get_child_count(), 0, "caducan")


func test_hud_presence_is_only_felt_awake() -> void:
	var hud := _add("res://ui/hud.tscn") as Hud
	var whisper := hud.get_node("%Whisper") as Label
	var vignette := hud.get_node("%Vignette") as TextureRect
	EventBus.pursuit_changed.emit(0.1)
	check(whisper.text.is_empty() and vignette.modulate.a == 0.0, "lejos")
	EventBus.pursuit_changed.emit(0.95)
	check(not whisper.text.is_empty() and vignette.modulate.a > 0.5, "cerca")
	await ConsciousnessManager.request_switch(Ids.PARASITE, &"test")
	check(whisper.text.is_empty() and vignette.modulate.a == 0.0, "soñando")


func test_hud_fades_during_host_change() -> void:
	var hud := _add("res://ui/hud.tscn") as Hud
	var fade := hud.get_node("%Fade") as ColorRect
	hud.show_document("a", "b")
	ConsciousnessManager.transition_seconds = 0.3
	ConsciousnessManager.request_switch(Ids.PARASITE, &"test")
	check(not hud.document_viewer.visible, "cierra paneles")
	await EventBus.host_changed
	check(fade.modulate.a > 0.9, "a negro")
	await get_tree().create_timer(1.0).timeout
	check(fade.modulate.a < 0.05, "vuelve")


func test_inventory_panel_toggles() -> void:
	var hud := _add("res://ui/hud.tscn") as Hud
	hud.bind_player(_add("res://scenes/player/player.tscn") as FirstPersonController)
	_press(&"inventory")
	check(hud.inventory_panel.visible, "abre")
	Inventory.add(Ids.ITEM_RELAY, 2)
	check_eq((hud.get_node("%InventoryList") as Label).text, "Relé  x2", "contenido")
	_press(&"inventory")
	check(not hud.inventory_panel.visible and not ModalStack.is_open(), "cierra")


func test_panel_edits_through_manager() -> void:
	var panel := _open_panel()
	var rows := panel.get_node("%Components") as VBoxContainer
	check(ModalStack.is_open(), "bloquea al jugador")
	check_eq(rows.get_child_count(), 2, "componentes")
	var id := panel.add_component(&"switch")
	check_eq(id, &"switch_2", "id nuevo")
	check_eq(rows.get_child_count(), 3, "fila añadida")
	check(panel.connect_nodes(id, &"lamp"), "conectar")
	check_eq(panel.get_node("%Connections").get_child_count(), 2, "conexiones")
	check(panel.disconnect_nodes(id, &"lamp"), "desconectar")
	check(panel.remove_component(id), "quitar")
	check_eq(rows.get_child_count(), 2, "fila retirada")
	check(not panel.connect_nodes(&"lamp", &"lamp"), "rechazo")
	check(not (panel.get_node("%Message") as Label).text.is_empty(), "aviso de rechazo")
	panel.close()
	check(not ModalStack.is_open(), "libera al jugador")
	check(not panel.set_input(&"switch_1", true), "cerrado no modifica")


func test_panel_toggle_keeps_rows() -> void:
	var panel := _open_panel()
	var toggle := panel.get_node("%Components").get_child(0).get_child(1) as CheckButton
	toggle.button_pressed = true
	check_eq((panel.manager as FakePuzzleManager).calls, [[&"set_input", &"switch_1", true]], "llamada")
	await get_tree().process_frame
	check(is_instance_valid(toggle) and toggle.is_inside_tree(), "no recrea filas")
	check(toggle.button_pressed, "estado reflejado")


func test_panel_requires_control_of_body() -> void:
	var panel := _open_panel()
	await ConsciousnessManager.request_switch(Ids.PARASITE, &"test")
	check(not panel.visible, "se cierra al perder el control")
	check(not panel.open(MECHANISM), "sin control")
	check(panel.open(MECHANISM, true), "mecanismo onírico")
	panel.close()
	check(not panel.open(&"nope", true), "mecanismo inexistente")


func test_panel_with_real_manager_does_not_crash() -> void:
	var panel := _add("res://ui/puzzle_panel.tscn") as PuzzlePanel
	check(not panel.open(&"nope"), "id desconocido")


func test_pause_menu_saves_and_loads() -> void:
	var menu := _add("res://ui/pause_menu.tscn") as PauseMenu
	menu.save_path = _path
	_press(&"pause")
	check(menu.visible and get_tree().paused, "pausa")
	check((menu.get_node("%LoadButton") as Button).disabled, "nada que cargar")
	Inventory.add(Ids.ITEM_FUSE, 1)
	check_eq(menu.save(), OK, "guardar")
	Inventory.add(Ids.ITEM_FUSE, 5)
	check_eq(menu.load_saved(), OK, "cargar")
	check_eq(Inventory.get_amount(Ids.ITEM_FUSE), 1, "estado cargado")
	check(not menu.visible and not get_tree().paused, "reanuda")


func test_pause_closes_top_panel_first() -> void:
	var menu := _add("res://ui/pause_menu.tscn") as PauseMenu
	var panel := _open_panel()
	_press(&"pause")
	check(not panel.visible and not menu.visible, "cierra el panel")
	_press(&"pause")
	check(menu.visible, "ahora pausa")
	_press(&"pause")
	check(not menu.visible and not get_tree().paused, "continúa")
	_press(&"pause")
	menu.free()
	check(not get_tree().paused and not ModalStack.is_open(), "liberado sin dejar la pausa")
