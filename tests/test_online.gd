extends TestCase
## Reglas del modo online en el anfitrión, sin red. La red real se prueba con tools/test_online.sh.

const NEAR_LAB_DOOR := Vector3(-5, 0.05, -3.0)
const CORRIDOR := Vector3(-5, 0.05, 0)

var _arrived: Array[StringName] = []
var _caught := 0


func before_each() -> void:
	FacilityLayout.register_all_doors()
	PrototypePuzzles.create_all()
	SessionManager.role = SessionManager.Role.HOST
	SessionManager.attach_parasite()
	ParasiteManager.destination_reached.connect(_on_arrived)
	EventBus.subconscious_caught.connect(_on_caught)


func after_each() -> void:
	ParasiteManager.destination_reached.disconnect(_on_arrived)
	EventBus.subconscious_caught.disconnect(_on_caught)
	SessionManager.end_session()
	for door: StringName in FacilityLayout.DOORS:
		FacilityManager.unregister_door(door)


func _on_arrived(room: StringName) -> void:
	_arrived.append(room)


func _on_caught() -> void:
	_caught += 1


func _take_body(position: Vector3 = NEAR_LAB_DOOR) -> void:
	BodyPose.store({"position": position, "yaw": 0.0, "pitch": 0.0})
	ConsciousnessManager.request_switch(Ids.PARASITE, &"test")


func _advance(seconds: float) -> void:
	for _i in roundi(seconds * 10.0):
		SessionManager.advance(0.1)
		ParasiteManager.advance(0.1)


func test_hello_is_checked() -> void:
	check_eq(NetworkManager.check_hello(NetworkManager.make_hello(), false), "", "válido")
	check(NetworkManager.check_hello(NetworkManager.make_hello(), true) != "", "completa")
	check(NetworkManager.check_hello(NetworkManager.make_hello(99), false).contains("99"), "versión")
	check(NetworkManager.check_hello(PackedByteArray(), false) != "", "vacío")
	var long := PackedByteArray()
	long.resize(500)
	check(NetworkManager.check_hello(long, false) != "", "largo")


func test_request_check_limits_types_and_sizes() -> void:
	check(RequestCheck.is_id(&"door_lab"), "id")
	check(not RequestCheck.is_id(""), "vacío")
	check(not RequestCheck.is_id("x".repeat(65)), "largo")
	check(not RequestCheck.is_id(3), "número")
	check(RequestCheck.is_params({"method": &"a", "arguments": ["b", 1, 0.5]}), "parámetros")
	check(not RequestCheck.is_params([]), "no diccionario")
	check(not RequestCheck.is_params({"a": self}), "objeto")
	check(not RequestCheck.is_params({"a": INF}), "infinito")
	check(not RequestCheck.is_params({"a": range(9)}), "demasiados")
	check(not RequestCheck.is_params({"a": [[["hondo"]]]}), "demasiado hondo")


func test_client_state_is_read_only() -> void:
	GameState.set_value(GameState.FLAGS, &"a", 1)
	GameState.read_only = true
	GameState.set_value(GameState.FLAGS, &"a", 2)
	check_eq(GameState.get_value(GameState.FLAGS, &"a"), 1, "no escribe")
	GameState.apply_remote(GameState.FLAGS, &"a", 3)
	check_eq(GameState.get_value(GameState.FLAGS, &"a"), 3, "aplica lo remoto")
	check_eq(SaveManager.save_game("user://no_debe_existir.json"), ERR_UNAUTHORIZED, "guardar")
	check_eq(SaveManager.load_game("user://no_debe_existir.json"), ERR_UNAUTHORIZED, "cargar")
	GameState.read_only = false


func test_client_requests_are_forwarded_not_executed() -> void:
	var sent: Array = []
	WorldActions.forwarder = func(target: StringName, action: StringName, _params: Dictionary) -> bool:
		sent.append([target, action])
		return true
	check(not WorldActions.request(Ids.PARASITE, Ids.DOOR_LAB, Ids.ACTION_OPEN), "sin control no se envía")
	await _take_body()
	check(WorldActions.request(Ids.PARASITE, Ids.DOOR_LAB, Ids.ACTION_OPEN), "enviada")
	check_eq(sent, [[Ids.DOOR_LAB, Ids.ACTION_OPEN]], "una petición")
	check(not FacilityManager.is_open(Ids.DOOR_LAB), "no se ejecuta aquí")


func test_only_the_parasite_in_control_acts() -> void:
	check(not SessionManager.perform_parasite_action(Ids.DOOR_LAB, Ids.ACTION_OPEN), "sin control")
	await _take_body()
	check(not SessionManager.perform_parasite_action(Ids.DOOR_LAB, &"explode"), "acción inexistente")
	check(not SessionManager.perform_parasite_action(&"door_none", Ids.ACTION_OPEN), "puerta inexistente")
	check(not SessionManager.perform_parasite_action(Ids.DOOR_STORAGE, Ids.ACTION_OPEN), "puerta lejana")
	check(not SessionManager.perform_parasite_action(Ids.SYSTEM_LOCKDOWN, Ids.ACTION_TOGGLE), "sistema")
	check(SessionManager.perform_parasite_action(Ids.DOOR_LAB, Ids.ACTION_OPEN), "puerta propia")
	check(FacilityManager.is_open(Ids.DOOR_LAB), "abierta")
	check(not SessionManager.perform_parasite_action(Ids.DOOR_LAB, Ids.ACTION_CLOSE), "cerrar no")


func test_bypass_lasts_what_parasite_manager_says() -> void:
	FacilityManager.set_system_active(Ids.SYSTEM_LOCKDOWN, true)
	await _take_body()
	var expected := ParasiteManager.get_task_duration(
			WorldActions.get_difficulty(Ids.DOOR_LAB, Ids.ACTION_BYPASS), ParasiteManager.get_max_difficulty())
	check(SessionManager.perform_parasite_action(Ids.DOOR_LAB, Ids.ACTION_BYPASS), "empieza")
	check_eq(ParasiteManager.get_status()["duration"], expected, "duración")
	check(not SessionManager.perform_parasite_action(Ids.DOOR_LAB, Ids.ACTION_BYPASS), "no se acumula")
	_advance(expected - 0.5)
	check(not FacilityManager.is_open(Ids.DOOR_LAB), "aún cerrada")
	_advance(1.0)
	check(FacilityManager.is_open(Ids.DOOR_LAB), "forzada")
	check(not ParasiteManager.get_activity_log().is_empty(), "deja indicios")


func test_walking_away_interrupts_the_bypass() -> void:
	FacilityManager.set_system_active(Ids.SYSTEM_LOCKDOWN, true)
	await _take_body()
	SessionManager.perform_parasite_action(Ids.DOOR_LAB, Ids.ACTION_BYPASS)
	_advance(1.0)
	check(SessionManager.move_body(Vector3(-5, 0.05, -7), 0.0, 0.0), "se aleja")
	_advance(60.0)
	check(not FacilityManager.is_open(Ids.DOOR_LAB), "no se fuerza a distancia")


func test_body_moves_only_through_open_doors() -> void:
	await _take_body()
	_advance(1.0)
	check(not SessionManager.move_body(Vector3(NAN, 0, 0), 0.0, 0.0), "no finita")
	check(not SessionManager.move_body(Vector3(0, 50, 0), 0.0, 0.0), "fuera")
	check(not SessionManager.move_body(FacilityLayout.get_room_center(Ids.ROOM_ISOLATION), 0.0, 0.0), "salto")
	check(not SessionManager.move_body(CORRIDOR, 0.0, 0.0), "puerta cerrada")
	check_eq(SessionManager.get_body_position().z, NEAR_LAB_DOOR.z, "no se movió")
	SessionManager.perform_parasite_action(Ids.DOOR_LAB, Ids.ACTION_OPEN)
	check(SessionManager.move_body(CORRIDOR, 0.0, 0.0), "puerta abierta")
	check_eq(ParasiteManager.get_room(), Ids.ROOM_CORRIDOR, "habitación")


func test_reaching_isolation_wins() -> void:
	await _take_body()
	for door: StringName in [Ids.DOOR_LAB, Ids.DOOR_DECON, Ids.DOOR_ISOLATION]:
		var state: Dictionary = GameState.get_value(GameState.DOORS, door)
		state["open"] = true
		GameState.set_value(GameState.DOORS, door, state)
	for point: Vector3 in [CORRIDOR, Vector3(2, 0, 0), Vector3(9, 0, 0), Vector3(12, 0, 0), Vector3(16, 0, 0)]:
		_advance(2.0)
		check(SessionManager.move_body(point, 0.0, 0.0), "avanza a %s" % point)
	check_eq(_arrived, [Ids.ROOM_ISOLATION] as Array[StringName], "llega una vez")


func test_waking_returns_the_body_where_the_parasite_left_it() -> void:
	await _take_body()
	_advance(1.0)
	SessionManager.move_body(Vector3(-8, 0.0, -4), 1.0, 0.0)
	await ConsciousnessManager.request_switch(Ids.SCIENTIST, &"test")
	var pose := BodyPose.resolve()
	check(pose["position"].distance_to(Vector3(-8, 0, -4)) < 0.1, "posición")
	check_eq(pose["yaw"], 1.0, "orientación")


func test_hunt_has_minimum_and_maximum() -> void:
	DreamManager.start_pursuit(20.0)
	var hunt := SessionManager.hunt
	hunt.reset()
	hunt.hunter = DreamHunt.position_at(hunt.prey_angle)
	SessionManager.advance(0.1)
	check_eq(_caught, 0, "antes del mínimo se escabulle")
	check(absf(hunt.get_gap()) > 10.0, "toma distancia")
	DreamManager.advance(20.0 * DreamHunt.MIN_FRACTION + 0.1)
	hunt.hunter = DreamHunt.position_at(hunt.prey_angle)
	SessionManager.advance(0.1)
	check_eq(_caught, 1, "alcanzado")
	check(not DreamManager.is_pursuit_running(), "persecución terminada")
	DreamManager.start_pursuit(20.0)
	hunt.reset()
	for _i in 210:
		SessionManager.advance(0.1)
		DreamManager.advance(0.1)
	check_eq(_caught, 2, "tope máximo aunque el parásito no se mueva")


func test_hunter_position_is_validated() -> void:
	var hunt := DreamHunt.new()
	check(hunt.move_hunter(DreamHunt.START_POSITION + Vector3(0, 0, -1)), "paso normal")
	check(not hunt.move_hunter(DreamHunt.position_at(PI)), "salto")
	check(not hunt.move_hunter(Vector3.ZERO), "fuera del anillo")
	check(not hunt.move_hunter(Vector3(INF, 0, 0)), "no finita")
	var angle := DreamHunt.angle_of(hunt.hunter)
	hunt.obstacles.append(Vector2(angle, 1.0))
	check(not hunt.move_hunter(DreamHunt.position_at(angle, DreamHunt.RADIUS + 1.5)), "dentro de un obstáculo")


func test_hunt_travels_packed() -> void:
	var hunt := DreamHunt.new()
	for _i in 200:
		hunt.advance(0.1, false, false)
	check(not hunt.obstacles.is_empty() and hunt.obstacles.size() <= DreamHunt.MAX_OBSTACLES, "obstáculos")
	var copy := DreamHunt.new()
	copy.unpack(hunt.pack())
	check(is_equal_approx(copy.prey_angle, hunt.prey_angle), "ángulo")
	check_eq(copy.obstacles.size(), hunt.obstacles.size(), "número de obstáculos")
	copy.unpack(PackedFloat32Array([1.0, 2.0]))
	check(is_equal_approx(copy.prey_angle, hunt.prey_angle), "paquete corto ignorado")


func test_ai_takes_over_when_the_parasite_leaves() -> void:
	await _take_body()
	ParasiteManager.advance(60.0)
	check_eq(ParasiteManager.get_room(), Ids.ROOM_LAB, "con jugador, la IA no actúa")
	SessionManager.detach_parasite()
	ParasiteManager.advance(60.0)
	check(ParasiteManager.get_room() != Ids.ROOM_LAB, "sin jugador, sigue la IA")


func test_end_session_restores_single_player() -> void:
	SessionManager.end_session()
	check(not SessionManager.is_online() and not ParasiteManager.ai is ParasitePilot, "modo individual")
	check(WorldActions.policy.is_null() and WorldActions.forwarder.is_null(), "sin filtros")
	check(DreamManager.can_process() and not GameState.read_only, "relojes en marcha")
