extends Node
## Prueba de extremo a extremo con dos procesos reales por loopback. La lanza tools/test_online.sh:
## godot --headless --path . res://multiplayer/tests/online_e2e.tscn -- --role=host|client --port=N

const MENU := "res://ui/main_menu.tscn"
const LOOPBACK := "127.0.0.1"
## Red de seguridad: el proceso termina solo aunque nadie lo mate.
const WATCHDOG_SECONDS := 55.0
const PURSUIT_SECONDS := 30.0
const HUNT_SPEED := 6.6
const BODY_START := Vector3(-5, 0.05, -3.2)

var _role := ""
var _port := 0
var _failures := 0
var _answers: Array[bool] = []
var _handled: Array[bool] = []
var _task_seconds := -1.0
var _finished: Array[bool] = []
var _raw_answer := ""
var _last_fraction := 0.0


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--role="):
			_role = argument.trim_prefix("--role=")
		elif argument.begins_with("--port="):
			_port = argument.trim_prefix("--port=").to_int()
	get_tree().create_timer(WATCHDOG_SECONDS).timeout.connect(_finish.bind("tiempo agotado"))
	NetworkManager.bind_address = LOOPBACK
	EventBus.parasite_task_started.connect(
			func(_target: StringName, _action: StringName, seconds: float) -> void: _task_seconds = seconds)
	EventBus.parasite_task_finished.connect(
			func(_target: StringName, _action: StringName, ok: bool) -> void: _finished.append(ok))
	Synchronization.action_answered.connect(
			func(_target: StringName, _action: StringName, ok: bool) -> void: _answers.append(ok))
	Synchronization.action_handled.connect(
			func(_target: StringName, _action: StringName, ok: bool) -> void: _handled.append(ok))
	# Fuera de la escena actual para sobrevivir a los cambios de escena.
	await get_tree().process_frame
	get_tree().current_scene = null
	get_tree().change_scene_to_file(MENU)
	await _until(func() -> bool: return _menu() != null, 5.0, "menú")
	if _role == "host":
		await _run_host()
	else:
		await _run_client()
	_finish("")


# --- Anfitrión ---

func _run_host() -> void:
	(_menu().get_node("%Port") as SpinBox).value = _port
	(_menu().get_node("%HostButton") as Button).pressed.emit()
	await _until(func() -> bool: return _main() != null, 10.0, "mundo del anfitrión")
	var main := _main()
	_check(main.autosave_path == SessionManager.AUTOSAVE_PATH, "autoguardado propio del online")
	var save := "user://e2e_%d.json" % OS.get_process_id()
	main.director.autosave_path = save
	# Estado previo a la unión: debe llegar en la instantánea.
	_check(WorldActions.request(Ids.SCIENTIST, &"item_lab_1", Ids.ACTION_PICK_UP), "recoge cable")
	_check(WorldActions.request(Ids.SCIENTIST, Ids.SYSTEM_LOCKDOWN, Ids.ACTION_TOGGLE), "confina")
	main.player.set_pose(BODY_START, PI)
	print("HOST_READY")

	await _until(SessionManager.has_parasite_player, 15.0, "se une el parásito")
	DreamManager.start_pursuit(PURSUIT_SECONDS)
	SessionManager.hunt.reset()
	await _until(func() -> bool: return not _handled.is_empty(), 5.0, "petición sin control")
	_check(_handled == [false], "rechazada sin control del cuerpo")
	_check(not FacilityManager.is_open(Ids.DOOR_LAB), "la puerta no cambia")

	await _until(func() -> bool: return _host_is(Ids.PARASITE), PURSUIT_SECONDS + 3.0, "captura")
	print("INFO captura en fracción de tiempo registrada por el anfitrión: %.2f" % _last_fraction)
	_check(_last_fraction >= DreamHunt.MIN_FRACTION, "no antes del mínimo")
	_check(_last_fraction < 0.95, "capturado por el jugador, no por el tope")
	_check(main.dream != null and main.player.dream_mode, "el científico sueña")

	await _until(func() -> bool: return ParasiteManager.get_room() == Ids.ROOM_CORRIDOR, 30.0, "sale al pasillo")
	_check(FacilityManager.is_open(Ids.DOOR_LAB), "puerta forzada")
	await _seconds(1.5)
	_check(ParasiteManager.get_room() == Ids.ROOM_CORRIDOR, "el teletransporte no cuela")
	var body := SessionManager.get_body_position()
	DreamManager.finish_dream(true)
	await _until(func() -> bool: return _host_is(Ids.SCIENTIST), 5.0, "despertar")
	await _frames(2)
	_check(main.dream == null, "fuera del sueño")
	_check(main.player.global_position.distance_to(body) < 0.5, "el cuerpo sigue donde lo dejó el parásito")
	_check(FileAccess.file_exists(save), "autoguardado del anfitrión")
	DirAccess.remove_absolute(save)

	await _until(func() -> bool: return not SessionManager.has_parasite_player(), 10.0, "el parásito se va")
	_check(not ParasiteManager.ai is ParasitePilot, "vuelve la IA")
	_check(DreamManager.is_pursuit_running() and _main() == main, "la partida continúa")
	var before := DreamManager.get_pursuit_time_fraction()
	await _seconds(0.5)
	_check(DreamManager.get_pursuit_time_fraction() > before, "la persecución avanza sola")

	await _until(SessionManager.has_parasite_player, 10.0, "se vuelve a unir")
	await _seconds(1.0)
	ParasiteManager.destination_reached.emit(Ids.ROOM_ISOLATION)
	await _seconds(1.0)
	_check(main.hud.document_viewer.visible, "final visible")
	main.hud.document_viewer.close()
	await _seconds(1.0)
	_check(main.director.get_ending().is_empty(), "partida nueva")
	(main.get_node("PauseMenu/Center/Box/MenuButton") as Button).pressed.emit()
	await _until(func() -> bool: return _menu() != null, 5.0, "menú del anfitrión")
	_check(not NetworkManager.is_online() and not SessionManager.is_online(), "servidor cerrado")
	await _seconds(0.5)


# --- Cliente ---

func _run_client() -> void:
	_check((await _knock(NetworkManager.PROTOCOL_VERSION + 1)).contains("Versión distinta"), "versión distinta rechazada")
	await _join()
	var main := _main()
	_check(GameState.read_only and not DreamManager.can_process(), "cliente sin simulación propia")
	_check(GameState.get_value(GameState.OBJECTS, &"item_lab_1", {}).get("collected", false), "objeto recogido")
	_check(FacilityManager.is_system_active(Ids.SYSTEM_LOCKDOWN), "confinamiento en la instantánea")
	_check(PuzzleManager.has_mechanism(Ids.PUZZLE_DECON), "mecanismos en la instantánea")
	_check(main.dream is HuntDream and main.player.dream_mode, "empieza en la caza")
	_check((await _knock(NetworkManager.PROTOCOL_VERSION)).contains("completa"), "tercer jugador rechazado")

	# Directo al RPC, saltando la comprobación local.
	_check(not WorldActions.request(Ids.PARASITE, Ids.DOOR_LAB, Ids.ACTION_BYPASS), "rechazo local")
	Synchronization.send_action(Ids.DOOR_LAB, Ids.ACTION_BYPASS, {"actor": Ids.SCIENTIST})
	await _until(func() -> bool: return not _answers.is_empty(), 5.0, "respuesta del anfitrión")
	_check(_answers == [false], "acción rechazada sin control")
	GameState.set_value(GameState.FLAGS, &"intruso", true)
	_check(not GameState.has_value(GameState.FLAGS, &"intruso"), "el cliente no escribe estado")

	await _hunt()
	await _until(func() -> bool: return _host_is(Ids.PARASITE), 5.0, "controla el cuerpo")
	await _frames(3)
	_check(main.dream == null and not main.player.dream_mode, "en el mundo físico")
	_check(main.player.global_position.distance_to(BODY_START) < 0.5, "aparece donde estaba el científico")
	_check(main.player.is_input_active(), "puede moverse")

	await _force_door()
	await _walk_to_corridor()

	# Teletransporte: el anfitrión lo devuelve a su sitio.
	var place := main.player.global_position
	main.player.global_position = FacilityLayout.get_room_center(Ids.ROOM_ISOLATION)
	await _until(func() -> bool: return main.player.global_position.distance_to(place) < 1.0,
			3.0, "posición corregida")

	await _until(func() -> bool: return _host_is(Ids.SCIENTIST), 6.0, "el científico despierta")
	await _frames(3)
	_check(main.dream is HuntDream, "vuelve a la caza")
	_check(not main.player.interaction.active or main.player.dream_mode, "sin mundo físico")

	(main.get_node("PauseMenu/Center/Box/MenuButton") as Button).pressed.emit()
	await _until(func() -> bool: return _menu() != null, 5.0, "menú tras salir")
	_check(not GameState.read_only and DreamManager.can_process(), "sistemas restaurados")
	await _seconds(1.5)
	await _join()
	main = _main()
	await _until(func() -> bool: return main.director.get_ending() == &"escaped", 5.0, "final replicado")
	_check(main.hud.document_viewer.visible, "final visible")
	await _until(func() -> bool: return main.director.get_ending().is_empty(), 5.0, "partida nueva replicada")
	await _frames(2)
	_check(not main.hud.document_viewer.visible and main.dream is HuntDream, "vuelve a cazar")
	await _until(func() -> bool: return _menu() != null, 10.0, "menú al irse el anfitrión")
	_check(_menu() != null and _menu().get_message().contains("Se perdió la conexión"), "mensaje de desconexión")


func _join() -> void:
	(_menu().get_node("%Address") as LineEdit).text = LOOPBACK
	(_menu().get_node("%Port") as SpinBox).value = _port
	(_menu().get_node("%JoinButton") as Button).pressed.emit()
	await _until(func() -> bool: return _main() != null, 10.0, "mundo del cliente")
	await _until(func() -> bool: return GameState.get_value(GameState.FLAGS, GameDirector.STARTED, false),
			5.0, "instantánea")
	await _frames(2)


## Corre un poco más deprisa que la presa y esquiva los obstáculos como haría un jugador.
func _hunt() -> void:
	var main := _main()
	var hunt := SessionManager.hunt
	var saw_obstacle := false
	var radius := DreamHunt.RADIUS
	var deadline := Time.get_ticks_msec() + int((PURSUIT_SECONDS + 3.0) * 1000.0)
	while main.dream is HuntDream and not ConsciousnessManager.is_transitioning \
			and Time.get_ticks_msec() < deadline:
		await get_tree().physics_frame
		if not main.dream is HuntDream:
			break
		var angle := DreamHunt.angle_of(main.dream.to_local(main.player.global_position))
		var gap := wrapf(hunt.prey_angle - angle, -PI, PI)
		var step := HUNT_SPEED / DreamHunt.RADIUS * get_physics_process_delta_time()
		angle += clampf(gap, -step, step)
		radius = move_toward(radius, _free_radius(angle, signf(gap)), 2.0 * get_physics_process_delta_time())
		main.player.global_position = main.dream.to_global(
				DreamHunt.position_at(angle, radius) + Vector3.UP * 0.1)
		saw_obstacle = saw_obstacle or not hunt.obstacles.is_empty()
	_check(ConsciousnessManager.is_transitioning or _host_is(Ids.PARASITE), "captura anunciada")
	_check(saw_obstacle, "el falso científico deja obstáculos")


## Carril libre ante el obstáculo más próximo por delante.
func _free_radius(angle: float, heading: float) -> float:
	var nearest := 12.0
	var result := DreamHunt.RADIUS
	for obstacle in SessionManager.hunt.obstacles:
		var ahead := wrapf(obstacle.x - angle, -PI, PI) * DreamHunt.RADIUS * heading
		if ahead > -1.0 and ahead < nearest:
			nearest = ahead
			result = DreamHunt.RADIUS - obstacle.y
	return result


func _force_door() -> void:
	var main := _main()
	var controls := main.get_node("OnlineLink").find_children("*", "ParasiteControls", true, false)
	if controls.is_empty():
		_check(false, "controles del parásito")
		return
	await _until(func() -> bool: return controls[0].door == Ids.DOOR_LAB, 3.0, "mira la puerta bloqueada")
	var difficulty := WorldActions.get_difficulty(Ids.DOOR_LAB, Ids.ACTION_BYPASS)
	var expected := ParasiteManager.get_task_duration(difficulty, ParasiteManager.get_max_difficulty())
	_finished.clear()
	_task_seconds = -1.0
	var press := InputEventAction.new()
	press.action = &"interact"
	press.pressed = true
	Input.parse_input_event(press)
	await _until(func() -> bool: return _task_seconds > 0.0, 3.0, "empieza a forzar")
	var started := Time.get_ticks_msec()
	_check(is_equal_approx(_task_seconds, expected), "duración anunciada = ParasiteManager")
	await _frames(2)
	_check((main.get_node("OnlineLink").get_child(0) as OnlineHud).is_task_visible(), "progreso visible")
	await _seconds(expected * 0.5)
	_check(not FacilityManager.is_open(Ids.DOOR_LAB), "a mitad sigue cerrada")
	await _until(func() -> bool: return not _finished.is_empty(), expected, "termina de forzar")
	var took := (Time.get_ticks_msec() - started) / 1000.0
	print("INFO bypass dificultad %d: esperado %.1f s, medido %.1f s" % [difficulty, expected, took])
	_check(absf(took - expected) < 1.0, "duración real del bypass")
	await _frames(2)
	_check(_finished == [true] and FacilityManager.is_open(Ids.DOOR_LAB), "puerta abierta en el cliente")


func _walk_to_corridor() -> void:
	await _seconds(0.7)
	Input.action_press(&"move_forward")
	await _until(func() -> bool: return ParasiteManager.get_room() == Ids.ROOM_CORRIDOR, 5.0, "cruza andando")
	Input.action_release(&"move_forward")
	await _seconds(0.4)


## Conexión en bruto, sin el juego detrás. Devuelve la respuesta al saludo.
func _knock(version: int) -> String:
	var api := SceneMultiplayer.new()
	var peer := ENetMultiplayerPeer.new()
	_raw_answer = ""
	peer.create_client(LOOPBACK, _port)
	api.auth_callback = func(_id: int, data: PackedByteArray) -> void:
		_raw_answer = data.get_string_from_utf8()
	var greet := func(id: int) -> void: api.send_auth(id, NetworkManager.make_hello(version))
	api.peer_authenticating.connect(greet)
	api.multiplayer_peer = peer
	var deadline := Time.get_ticks_msec() + 4000
	while _raw_answer.is_empty() and Time.get_ticks_msec() < deadline:
		api.poll()
		await get_tree().process_frame
	api.auth_callback = Callable()
	api.peer_authenticating.disconnect(greet)
	peer.close()
	return _raw_answer


# --- Utilidades ---

func _process(_delta: float) -> void:
	if _role == "host" and DreamManager.is_pursuit_running() and _host_is(Ids.SCIENTIST) \
			and not ConsciousnessManager.is_transitioning:
		_last_fraction = DreamManager.get_pursuit_time_fraction()


func _main() -> GameMain:
	var scene := get_tree().current_scene
	return scene as GameMain if scene != null and scene.is_node_ready() else null


func _menu() -> MainMenu:
	var scene := get_tree().current_scene
	return scene as MainMenu if scene != null and scene.is_node_ready() else null


func _host_is(actor: StringName) -> bool:
	return ConsciousnessManager.get_host() == actor


func _until(condition: Callable, seconds: float, what: String) -> void:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			_check(false, "esperando: " + what)
			_finish("paso bloqueado")
			await get_tree().create_timer(60.0).timeout
			return
		await get_tree().process_frame
	_check(true, what)


func _seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().physics_frame


func _check(condition: bool, what: String) -> void:
	print("%s %s: %s" % ["ok  " if condition else "FAIL", _role, what])
	if not condition:
		_failures += 1


func _finish(problem: String) -> void:
	if not problem.is_empty():
		_failures += 1
		print("FAIL %s: %s" % [_role, problem])
	print("E2E %s failed=%d" % [_role, _failures])
	get_tree().quit(0 if _failures == 0 else 1)
