extends TestCase
## Cada escena onírica, de principio a fin, con un jugador doble que camina, mira y pulsa.

const WALK_SPEED := 12.0
## Las escenas viven lejos del origen para detectar mezclas de espacio local y global.
const OFFSET := Vector3(200, 50, -80)

var _path := "user://test_dream_scenes_%d.json" % OS.get_process_id()
var _player: CharacterBody3D
var _camera: Camera3D
var _scene: DreamScene
var _completed: Array[bool] = []


func before_each() -> void:
	Engine.time_scale = 2.0
	_player = CharacterBody3D.new()
	_player.collision_layer = DreamScene.LAYER_PLAYER
	_player.collision_mask = DreamScene.LAYER_WORLD
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.8
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.9
	_player.add_child(collider)
	_camera = Camera3D.new()
	_camera.position.y = 1.6
	_player.add_child(_camera)
	add_child(_player)
	_camera.make_current()


func after_each() -> void:
	Engine.time_scale = 1.0
	Input.action_release(&"primary_action")
	DreamManager.set_process(true)
	if is_instance_valid(_scene):
		_scene.free()
	if FileAccess.file_exists(_path):
		DirAccess.remove_absolute(_path)


func _open(dream_id: StringName) -> void:
	check(DreamManager.start_dream(dream_id), "inicio de %s" % dream_id)
	await _instantiate(dream_id)


func _instantiate(dream_id: StringName) -> void:
	_scene = (load(DreamManager.get_scene_path(dream_id)) as PackedScene).instantiate()
	_scene.position = OFFSET
	add_child(_scene)
	_scene.setup(_player)
	_player.global_transform = _scene.get_spawn_transform()
	_scene.completed.connect(func(success: bool) -> void:
		_completed.append(success)
		DreamManager.finish_dream(success))
	await get_tree().physics_frame


func _step(velocity: Vector3) -> void:
	_player.velocity = Vector3(velocity.x, _player.velocity.y - 0.3, velocity.z)
	_player.move_and_slide()
	await get_tree().physics_frame


## Camina con gravedad hacia un punto local. Falla si no llega o no pisa suelo.
func _walk_to(target: Vector3, reach: float = 0.3) -> bool:
	for i in 400:
		var offset := target - _scene.to_local(_player.global_position)
		offset.y = 0.0
		if offset.length() <= reach:
			return _player.is_on_floor()
		await _step(offset.normalized() * minf(WALK_SPEED, offset.length() * 10.0))
	return false


func _wait_completed() -> void:
	for i in 400:
		if not _completed.is_empty():
			return
		await get_tree().physics_frame


## Interactúa como lo haría el jugador: rayo desde la cámara e Interactable.find_on.
func _use(global_target: Vector3) -> bool:
	_camera.look_at(global_target)
	var from := _camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - _camera.global_basis.z * 3.0,
			DreamScene.LAYER_WORLD | DreamScene.LAYER_INTERACTABLE, [_player.get_rid()])
	var hit := _player.get_world_3d().direct_space_state.intersect_ray(query)
	var interactable := Interactable.find_on(hit.get("collider"))
	return interactable != null and interactable.interact(Ids.SCIENTIST)


func _use_when_ready(node: int) -> bool:
	var target: Vector3 = _scene.to_global(_scene.get_node_position(node) + Vector3.UP * 1.5)
	for i in 300:
		if _use(target):
			return true
		await get_tree().physics_frame
	return false


func test_circuit_walkthrough() -> void:
	await _open(Ids.DREAM_CIRCUIT)
	for node: int in [0, 2, 0, 1, 2, 3, 4]:
		var target: Vector3 = _scene.get_node_position(node)
		check(await _walk_to(Vector3.ZERO, 1.0), "vuelve al centro")
		check(await _walk_to(target * 0.8), "llega al nodo %d" % node)
		check(await _use_when_ready(node), "usa el nodo %d" % node)
	check(_scene.puzzle.is_solved(), "resuelto")
	await _wait_completed()
	check_eq(_completed, [true] as Array[bool], "completado una vez")
	check_eq(DreamManager.get_active_dream(), &"", "sueño cerrado")


func _cross(door: int) -> void:
	check(await _walk_to(Vector3(_scene.DOOR_X[door], 0, -4)), "ante la puerta %d" % door)
	var step: int = _scene.puzzle.step
	for i in 200:
		await _step(Vector3.FORWARD * WALK_SPEED)
		if _scene.puzzle.step != step or _scene.puzzle.penalty > 0.0:
			break
	var spawn := _scene.get_spawn_transform().origin
	check(_player.global_position.distance_to(spawn) < 1.0, "vuelve al inicio")


func test_memory_walkthrough_with_world_change() -> void:
	GameState.set_value(GameState.DOORS, Ids.DOOR_DECON, {"open": false})
	await _open(Ids.DREAM_MEMORY)
	var closed_text: String = _scene._replica_label.text
	await _cross(0)
	check(_scene.puzzle.penalty > 0.0, "la mentira cuesta tiempo")
	await get_tree().create_timer(MemoryPuzzle.PENALTY_SECONDS + 0.2).timeout
	await _cross(2)
	check_eq(_scene.puzzle.step, 1, "primer recuerdo")
	GameState.set_value(GameState.DOORS, Ids.DOOR_DECON, {"open": true})
	EventBus.door_changed.emit(Ids.DOOR_DECON)
	check(_scene._replica_label.text != closed_text, "la réplica refleja el mundo")
	check(_scene._leaves[0].scale.x < 0.5, "hojas abiertas")
	await _cross(0)
	check_eq(_scene.puzzle.step, 2, "segundo recuerdo")
	await _cross(1)
	await _wait_completed()
	check_eq(_completed, [true] as Array[bool], "completado una vez")


func test_duel_walkthrough() -> void:
	await _open(Ids.DREAM_DUEL)
	var duel: DuelLogic = _scene.duel
	var hits := [0]
	duel.player_hit.connect(func() -> void: hits[0] += 1)
	for i in 1000:
		if hits[0] > 0:
			break
		await get_tree().physics_frame
	check_eq(hits[0], 1, "quieto, le alcanza")
	check(_player.global_position.distance_to(_scene.get_spawn_transform().origin) < 0.5, "retrocede")
	check_eq(_completed.size(), 0, "sin game over")
	for i in 5000:
		if duel.is_destroyed():
			break
		if duel.state in [DuelLogic.State.WARN, DuelLogic.State.LUNGE]:
			var side := duel.lunge_direction.cross(Vector3.UP)
			await _step(side * 6.0)
		elif duel.state == DuelLogic.State.EXPOSED:
			_camera.look_at(_scene.to_global(duel.position + Vector3.UP * 1.8))
			Input.action_press(&"primary_action")
			await get_tree().physics_frame
			await get_tree().physics_frame
			Input.action_release(&"primary_action")
			await get_tree().physics_frame
		else:
			await _walk_to(Vector3(0, 0, 4), 1.0)
			await get_tree().physics_frame
	check(duel.is_destroyed(), "destruida")
	await _wait_completed()
	check_eq(_completed, [true] as Array[bool], "completado una vez")


func test_duel_light_needs_aim_and_exposure() -> void:
	await _open(Ids.DREAM_DUEL)
	_scene.set_physics_process(false)
	var target: Vector3 = _scene.to_global(_scene.duel.position + Vector3.UP * 1.6)
	_camera.look_at(target)
	check(not _scene.fire(), "acechando no la hiere")
	_scene.duel.state = DuelLogic.State.EXPOSED
	check(not _scene.fire(), "enfriamiento")
	_scene._cooldown = 0.0
	_camera.rotate_y(PI)
	check(not _scene.fire(), "fallo de puntería")
	_scene._cooldown = 0.0
	_camera.look_at(target)
	check(_scene.fire(), "impacto")


func test_fall_returns_to_start() -> void:
	for dream in DreamManager.DREAMS:
		await _open(dream)
		_player.global_position = _scene.to_global(Vector3(30, -20, 0))
		_player.velocity = Vector3.DOWN * 40.0
		await get_tree().physics_frame
		await get_tree().physics_frame
		var spawn := _scene.get_spawn_transform().origin
		check(_player.global_position.is_equal_approx(spawn), "%s: inicio" % dream)
		check_eq(_player.velocity, Vector3.ZERO, "%s: velocidad" % dream)
		DreamManager.finish_dream(false)
		_scene.free()


func test_save_and_load_inside_dream() -> void:
	await _open(Ids.DREAM_CIRCUIT)
	_scene._activate(0)
	_scene._activate(1)
	check_eq(SaveManager.save_game(_path), OK, "guardar")
	_scene._activate(2)
	check_eq(SaveManager.load_game(_path), OK, "cargar en caliente")
	check_eq(_scene.puzzle.lit, 2, "la escena viva se refresca")
	_scene.free()
	GameState.reset()
	check_eq(SaveManager.load_game(_path), OK, "cargar")
	check_eq(DreamManager.get_active_dream(), Ids.DREAM_CIRCUIT, "sueño activo")
	await _instantiate(DreamManager.get_active_dream())
	check_eq(_scene.puzzle.lit, 2, "la escena nueva continúa")
	DreamManager.finish_dream(false)
	_scene.free()
	await _open(Ids.DREAM_CIRCUIT)
	check_eq(_scene.puzzle.lit, 0, "un sueño nuevo empieza de cero")


func test_exit_restores_camera_and_signals() -> void:
	var original := Environment.new()
	_camera.environment = original
	for dream in DreamManager.DREAMS:
		await _open(dream)
		check(_camera.environment != original, "%s: entorno onírico" % dream)
		_scene.free()
		check(_camera.environment == original, "%s: entorno restaurado" % dream)
		DreamManager.finish_dream(false)
	EventBus.door_changed.emit(Ids.DOOR_DECON)
	SaveManager.about_to_save.emit()


func test_pursuit_vision() -> void:
	DreamManager.set_process(false)
	DreamManager.start_pursuit(10.0)
	_scene = (load("res://scenes/dream/dream_pursuit.tscn") as PackedScene).instantiate()
	add_child(_scene)
	_scene.setup(null)
	_scene.completed.connect(func(success: bool) -> void: _completed.append(success))
	_scene.vision_seconds = 1.0
	check(get_viewport().get_camera_3d() == _scene._vision_camera, "cámara propia")
	var far: float = _scene._parasite.position.distance_to(_scene._scientist.position)
	DreamManager.advance(9.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var near: float = _scene._parasite.position.distance_to(_scene._scientist.position)
	check(near < far * 0.5, "se acerca: %.1f -> %.1f" % [far, near])
	await _wait_completed()
	check_eq(_completed, [true] as Array[bool], "la visión termina")
	_scene.free()
	check(get_viewport().get_camera_3d() == _camera, "cámara del jugador restaurada")
