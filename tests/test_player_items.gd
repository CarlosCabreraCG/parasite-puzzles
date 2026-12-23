extends TestCase
## Inventario, objetos recogibles, documentos y persistencia de objetos físicos.

const CRATE := preload("res://scenes/player/movable_crate.tscn")

var _path := "user://test_player_items_%d.json" % OS.get_process_id()


func after_each() -> void:
	if FileAccess.file_exists(_path):
		DirAccess.remove_absolute(_path)


func _make_pickup(id: StringName, body: CollisionObject3D = StaticBody3D.new()) -> PickupItem:
	var item := PickupItem.new()
	item.target_id = id
	item.item_id = Ids.ITEM_FUSE
	item.amount = 2
	body.collision_layer = 4
	body.add_child(item)
	add_child(body)
	return item


func test_inventory_add_and_consume() -> void:
	var events: Array = []
	var listener := func(id: StringName, amount: int) -> void: events.append([id, amount])
	EventBus.item_changed.connect(listener)
	check_eq(Inventory.get_amount(Ids.ITEM_FUSE), 0, "vacío")
	Inventory.add(Ids.ITEM_FUSE, 3)
	Inventory.add(Ids.ITEM_FUSE, 0)
	check(Inventory.consume({Ids.ITEM_FUSE: 2}), "consumir")
	EventBus.item_changed.disconnect(listener)
	check_eq(events, [[Ids.ITEM_FUSE, 3], [Ids.ITEM_FUSE, 1]], "eventos")
	check_eq(GameState.get_value(GameState.INVENTORY, Ids.ITEM_FUSE), 1, "fuente de verdad")


func test_inventory_consume_is_atomic() -> void:
	Inventory.add(Ids.ITEM_FUSE, 3)
	check(not Inventory.consume({Ids.ITEM_FUSE: 1, Ids.ITEM_CABLE: 1}), "falta cable")
	check_eq(Inventory.get_amount(Ids.ITEM_FUSE), 3, "sin descuento parcial")
	check(not Inventory.consume({Ids.ITEM_FUSE: -1}), "coste negativo")
	check(Inventory.consume({}), "coste vacío")
	check(Inventory.consume({"item_fuse": 3}), "clave String")
	check_eq(Inventory.get_items(), {}, "sin objetos a cero")


func test_inventory_rejects_negative_add() -> void:
	expected_errors = 1
	Inventory.add(Ids.ITEM_FUSE, -1)
	check_eq(Inventory.get_amount(Ids.ITEM_FUSE), 0, "sin cambios")


func test_pickup_collects_once() -> void:
	var item := _make_pickup(&"test_fuse")
	var body := item.get_parent() as StaticBody3D
	check(not item.interact(Ids.PARASITE), "quien no controla el cuerpo no recoge")
	check(item.interact(Ids.SCIENTIST), "recoger")
	check(not item.interact(Ids.SCIENTIST), "segunda vez")
	check_eq(Inventory.get_amount(Ids.ITEM_FUSE), 2, "cantidad")
	check(not body.visible and body.collision_layer == 0, "cuerpo retirado")


func test_pickup_works_for_parasite_in_control() -> void:
	_make_pickup(&"test_fuse")
	await ConsciousnessManager.request_switch(Ids.PARASITE, &"test")
	check(WorldActions.request(Ids.PARASITE, &"test_fuse", Ids.ACTION_PICK_UP), "misma acción")
	check_eq(Inventory.get_amount(Ids.ITEM_FUSE), 2, "inventario compartido")


func test_pickup_persists() -> void:
	var item := _make_pickup(&"test_fuse")
	check_eq(SaveManager.save_game(_path), OK, "guardar sin recoger")
	item.interact(Ids.SCIENTIST)
	SaveManager.load_game(_path)
	check((item.get_parent() as Node3D).visible, "reaparece al cargar")
	check_eq((item.get_parent() as StaticBody3D).collision_layer, 4, "capa restaurada")
	check(item.interact(Ids.SCIENTIST), "se puede recoger de nuevo")
	var copy := _make_pickup(&"test_fuse")
	check(copy.is_collected() and not (copy.get_parent() as Node3D).visible, "escena recreada")


func test_pickup_with_bad_setup_is_disabled() -> void:
	expected_errors = 1
	var item := _make_pickup(&"")
	check(not item.interact(Ids.SCIENTIST), "sin id no se recoge")


func test_pickup_and_movable_share_state() -> void:
	var crate := CRATE.instantiate() as MovableObject
	crate.object_id = &"test_box"
	var item := _make_pickup(&"test_box", crate)
	item.interact(Ids.SCIENTIST)
	crate.store_state()
	var saved: Dictionary = GameState.get_value(GameState.OBJECTS, &"test_box", {})
	check(saved.has("transform") and saved.get("collected") == true, "ambas claves")
	check(crate.freeze, "no cae mientras está oculto")


func test_movable_transform_round_trip() -> void:
	var crate := CRATE.instantiate() as MovableObject
	crate.object_id = &"test_crate"
	crate.gravity_scale = 0.0
	crate.position = Vector3(1, 1, 1)
	add_child(crate)
	crate.global_position = Vector3(5, 2, -3)
	check_eq(SaveManager.save_game(_path), OK, "guardar")
	GameState.reset()
	check(crate.global_position.is_equal_approx(Vector3(1, 1, 1)), "posición inicial")
	SaveManager.load_game(_path)
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(crate.global_position.is_equal_approx(Vector3(5, 2, -3)), "posición guardada")

	var copy := CRATE.instantiate() as MovableObject
	copy.object_id = &"test_crate"
	copy.collision_layer = 0
	add_child(copy)
	check(copy.global_position.is_equal_approx(Vector3(5, 2, -3)), "escena recreada")


func test_movable_without_id_reports_error() -> void:
	expected_errors = 1
	add_child(CRATE.instantiate())
	SaveManager.about_to_save.emit()
	check_eq(GameState.get_section(GameState.OBJECTS), {}, "no guarda")


func test_document_is_readable() -> void:
	var body := StaticBody3D.new()
	var document := DocumentInteractable.new()
	document.title = "Informe"
	document.body = "Texto"
	body.add_child(document)
	add_child(body)
	var hud := (load("res://ui/hud.tscn") as PackedScene).instantiate() as Hud
	add_child(hud)
	check(document.interact(Ids.SCIENTIST), "leer")
	check(hud.document_viewer.visible and ModalStack.is_open(), "visor abierto")
	hud.document_viewer.close()
	check(not ModalStack.is_open(), "visor cerrado")
