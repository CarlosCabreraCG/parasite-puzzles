extends TestCase
## Controlador, interacción y manipulación con física real.

const PLAYER := preload("res://scenes/player/player.tscn")
const CRATE := preload("res://scenes/player/movable_crate.tscn")

var _player: FirstPersonController


func before_each() -> void:
	_add_box(Vector3(0, -0.5, 0), Vector3(40, 1, 40))
	_player = PLAYER.instantiate()
	add_child(_player)
	await _frames(5)


func after_each() -> void:
	for action: StringName in [&"move_forward", &"sprint", &"crouch"]:
		Input.action_release(action)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _add_box(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	body.position = at
	add_child(body)
	return body


func _add_crate(at: Vector3) -> MovableObject:
	var crate := CRATE.instantiate() as MovableObject
	crate.object_id = &"test_crate"
	crate.position = at
	add_child(crate)
	return crate


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	get_viewport().push_input(event)


func _walk(frames: int) -> float:
	_player.set_pose(Vector3.ZERO)
	Input.action_press(&"move_forward")
	await _frames(frames)
	Input.action_release(&"move_forward")
	return -_player.global_position.z


func test_walk_sprint_and_crouch_speeds() -> void:
	check(_player.is_on_floor(), "gravedad y suelo")
	var walked := await _walk(30)
	Input.action_press(&"sprint")
	var sprinted := await _walk(30)
	Input.action_release(&"sprint")
	Input.action_press(&"crouch")
	var crouched := await _walk(30)
	check(walked > 1.0, "avanza hacia -Z (%.2f)" % walked)
	check(sprinted > walked * 1.3, "correr (%.2f)" % sprinted)
	check(crouched > 0.3 and crouched < walked * 0.7, "agachado (%.2f)" % crouched)


func test_input_can_be_disabled() -> void:
	_player.input_enabled = false
	check(absf(await _walk(15)) < 0.01, "entrada desactivada")
	_player.input_enabled = true
	var panel := (load("res://ui/pause_menu.tscn") as PackedScene).instantiate() as ModalPanel
	add_child(panel)
	ModalStack.push(panel)
	check(absf(await _walk(15)) < 0.01, "panel abierto")
	ModalStack.pop(panel)
	check(await _walk(15) > 0.2, "panel cerrado")


func test_only_dream_player_moves_when_parasite_controls_body() -> void:
	await ConsciousnessManager.request_switch(Ids.PARASITE, &"test")
	check(absf(await _walk(15)) < 0.01, "cuerpo físico")
	_player.dream_mode = true
	check(await _walk(15) > 0.2, "mundo onírico")


func test_ceiling_prevents_standing() -> void:
	check(_player.set_crouching(true), "agacharse")
	var ceiling := _add_box(Vector3(0, 1.4, 0), Vector3(3, 0.2, 3))
	await _frames(2)
	check(not _player.set_crouching(false), "no cabe de pie")
	check(_player.is_crouching, "sigue agachado")
	ceiling.free()
	await _frames(2)
	check(not _player.is_crouching, "se levanta al quedar libre")


func test_pose() -> void:
	_player.set_pose(Vector3(3, 0, 4), PI / 2.0, -5.0)
	var pose := _player.get_pose()
	check_eq(pose["position"], Vector3(3, 0, 4), "posición")
	check(is_equal_approx(pose["yaw"], PI / 2.0), "yaw")
	check(is_equal_approx(pose["pitch"], -FirstPersonController.MAX_PITCH), "pitch limitado")
	_player.rotate_view(Vector2(0, -100000))
	check(is_equal_approx(_player.get_pose()["pitch"], FirstPersonController.MAX_PITCH), "mirar arriba")


func test_interaction_prompt_and_action() -> void:
	var prompts: Array[String] = []
	_player.interaction.prompt_changed.connect(func(text: String) -> void: prompts.append(text))
	var body := _add_box(Vector3(0, 1.6, -1.5), Vector3.ONE * 0.5)
	var item := PickupItem.new()
	item.target_id = &"test_item"
	item.item_id = Ids.ITEM_CABLE
	body.add_child(item)
	await _frames(3)
	check(_player.interaction.focused == item, "enfoca")
	_press(&"interact")
	await _frames(3)
	check_eq(Inventory.get_amount(Ids.ITEM_CABLE), 1, "recogido")
	check_eq(prompts, ["Recoger", ""] as Array[String], "textos")


func test_dream_mode_ignores_physical_targets() -> void:
	_player.dream_mode = true
	var body := _add_box(Vector3(0, 1.6, -1.5), Vector3.ONE * 0.5)
	var interactable := Interactable.new()
	body.add_child(interactable)
	await ConsciousnessManager.request_switch(Ids.PARASITE, &"test")
	await _frames(3)
	check(_player.interaction.try_interact(), "objeto onírico sin target_id")
	interactable.target_id = &"test_physical"
	check(not _player.interaction.try_interact(), "objeto físico")


func test_walls_block_interaction() -> void:
	var body := _add_box(Vector3(0, 1.6, -2.0), Vector3.ONE * 0.5)
	body.add_child(Interactable.new())
	_add_box(Vector3(0, 1.6, -1.0), Vector3(2, 2, 0.1))
	await _frames(3)
	check(_player.interaction.focused == null, "pared delante")


func test_grab_carry_and_release() -> void:
	var crate := _add_crate(Vector3(0, 1.6, -1.6))
	crate.sleeping = true
	await _frames(1)
	_press(&"primary_action")
	check(_player.manipulation.held == crate, "agarrado")
	_player.rotate_view(Vector2(-PI / 4.0 / _player.mouse_sensitivity, 0))
	await _frames(40)
	check(_player.manipulation.held == crate, "sigue agarrado")
	check(crate.global_position.x < -0.8 and crate.global_position.y > 1.2,
			"sigue la mirada %s" % crate.global_position)
	_press(&"primary_action")
	check(_player.manipulation.held == null, "soltado")
	check_eq(crate.gravity_scale, 1.0, "gravedad restaurada")
	await _frames(60)
	check(crate.global_position.y < 0.5, "cae")


func test_throw_and_forced_release() -> void:
	var crate := _add_crate(Vector3(0, 1.6, -1.6))
	check(_player.manipulation.try_grab(crate), "agarrar")
	_press(&"secondary_action")
	check(_player.manipulation.held == null and crate.linear_velocity.z < -3.0, "lanzado")
	check(_player.manipulation.try_grab(crate), "agarrar otra vez")
	await ConsciousnessManager.request_switch(Ids.PARASITE, &"test")
	check(_player.manipulation.held == null, "el cambio de consciencia lo suelta")
	check(not _player.manipulation.try_grab(crate), "sin control no se agarra")


func test_grab_rejects_invalid_bodies() -> void:
	var crate := _add_crate(Vector3(0, 1.6, -1.6))
	check(not _player.manipulation.try_grab(null), "nulo")
	crate.mass = 500.0
	check(not _player.manipulation.try_grab(crate), "demasiado pesado")
	crate.mass = 10.0
	crate.collision_layer = 1
	check(not _player.manipulation.try_grab(crate), "otra capa")
	crate.collision_layer = 8
	_player.dream_mode = true
	await _frames(1)
	check(not _player.manipulation.try_grab(crate), "en el sueño")
	_player.dream_mode = false
	await _frames(1)
	check(_player.manipulation.try_grab(crate), "válido")
	crate.free()
	check(_player.manipulation.held == null, "objeto liberado")
