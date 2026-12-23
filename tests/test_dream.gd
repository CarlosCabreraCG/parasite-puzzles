extends TestCase
## Lógica pura del sueño, persecución y guardado.

var _path := "user://test_dream_%d.json" % OS.get_process_id()
var _progress: Array[float] = []
var _caught := 0
var _finished: Array = []


func before_each() -> void:
	DreamManager.set_process(false)
	EventBus.pursuit_changed.connect(_on_progress)
	EventBus.subconscious_caught.connect(_on_caught)
	EventBus.dream_finished.connect(_on_finished)


func after_each() -> void:
	EventBus.pursuit_changed.disconnect(_on_progress)
	EventBus.subconscious_caught.disconnect(_on_caught)
	EventBus.dream_finished.disconnect(_on_finished)
	DreamManager.set_process(true)
	if FileAccess.file_exists(_path):
		DirAccess.remove_absolute(_path)


func _on_progress(progress: float) -> void:
	_progress.append(progress)


func _on_caught() -> void:
	_caught += 1


func _on_finished(dream_id: StringName, success: bool) -> void:
	_finished.append([dream_id, success])


func test_dream_lifecycle() -> void:
	check(not DreamManager.start_dream(&"dream_nope"), "sueño desconocido")
	check(not DreamManager.start_dream(&"dream_pursuit"), "la visión no es un sueño")
	DreamManager.finish_dream(true)
	check_eq(_finished.size(), 0, "sin sueño no hay fin")
	check(DreamManager.start_dream(Ids.DREAM_MEMORY), "inicio")
	check(not DreamManager.start_dream(Ids.DREAM_DUEL), "solo uno a la vez")
	check_eq(DreamManager.get_active_dream(), Ids.DREAM_MEMORY, "activo")
	DreamManager.finish_dream(false)
	DreamManager.finish_dream(true)
	check_eq(_finished, [[Ids.DREAM_MEMORY, false]], "un único final")
	check_eq(DreamManager.get_active_dream(), &"", "sin sueño")
	check_eq(ConsciousnessManager.get_host(), Ids.SCIENTIST, "no cambia de consciencia")


func test_choose_dream() -> void:
	var duels := 0
	for count in 6:
		var dream := DreamManager.choose_dream(count)
		check_eq(DreamManager.choose_dream(count), dream, "determinista")
		check(ResourceLoader.exists(DreamManager.get_scene_path(dream)), "escena de %s" % dream)
		duels += 1 if dream == Ids.DREAM_DUEL else 0
	check(DreamManager.choose_dream(0) != Ids.DREAM_DUEL, "empieza con puzle (base 0)")
	check(DreamManager.choose_dream(1) != Ids.DREAM_DUEL, "empieza con puzle (base 1)")
	check_eq(duels, 2, "duelo ocasional")
	check_eq(DreamManager.choose_dream(-3), DreamManager.choose_dream(0), "negativo")


func test_pursuit_catches_once_on_time() -> void:
	DreamManager.start_pursuit(10.0)
	for i in 99:
		DreamManager.advance(0.1)
	check_eq(_caught, 0, "aún no")
	check(DreamManager.get_pursuit_progress() < 1.0, "progreso < 1")
	for i in 20:
		DreamManager.advance(0.1)
	check_eq(_caught, 1, "una captura")
	check_eq(DreamManager.get_pursuit_progress(), 1.0, "progreso final")
	check_eq(_progress[-1], 1.0, "última emisión")
	check_eq(ConsciousnessManager.get_host(), Ids.SCIENTIST, "no cambia de consciencia")


func test_pursuit_emits_moderately_and_grows() -> void:
	DreamManager.start_pursuit(100.0)
	for i in 6010:
		DreamManager.advance(1.0 / 60.0)
	check(_progress.size() <= 102 and _progress.size() > 50, "emisiones: %d" % _progress.size())
	for i in _progress.size() - 1:
		if _progress[i + 1] <= _progress[i]:
			check(false, "debe crecer")


func test_pursuit_delay_is_exact() -> void:
	DreamManager.delay_pursuit(5.0)
	DreamManager.start_pursuit(10.0)
	DreamManager.advance(4.0)
	var before := DreamManager.get_pursuit_progress()
	DreamManager.delay_pursuit(3.0)
	DreamManager.delay_pursuit(-9.0)
	DreamManager.advance(3.0)
	check_eq(DreamManager.get_pursuit_progress(), before, "detenida")
	DreamManager.advance(5.5)
	check_eq(_caught, 0, "retrasada")
	DreamManager.advance(0.6)
	check_eq(_caught, 1, "captura tras el retraso")


func test_pursuit_only_while_scientist_awake() -> void:
	DreamManager.start_pursuit(10.0)
	DreamManager.advance(2.0)
	var before := DreamManager.get_pursuit_progress()
	ConsciousnessManager.transition_seconds = 0.05
	ConsciousnessManager.request_switch(Ids.PARASITE, &"test")
	DreamManager.advance(50.0)
	check_eq(DreamManager.get_pursuit_progress(), before, "transición")
	await EventBus.host_changed
	DreamManager.advance(50.0)
	check_eq(DreamManager.get_pursuit_progress(), before, "parásito despierto")
	check_eq(_caught, 0, "sin captura")


func test_pursuit_stop_and_invalid() -> void:
	expected_errors = 1
	DreamManager.start_pursuit(0.0)
	check(not DreamManager.is_pursuit_running(), "duración inválida")
	DreamManager.start_pursuit(5.0)
	DreamManager.advance(2.0)
	DreamManager.stop_pursuit()
	DreamManager.advance(50.0)
	check_eq(DreamManager.get_pursuit_progress(), 0.0, "detenida")
	check_eq(_caught, 0, "sin captura")


func test_distractions_speed_up_and_are_step_independent() -> void:
	var coarse := DreamPursuit.new()
	var fine := DreamPursuit.new()
	coarse.start(82.0)
	fine.start(82.0)
	coarse.advance(20.0)
	for i in 200:
		fine.advance(0.1)
	check(is_equal_approx(coarse.get_progress(), fine.get_progress()), "independiente del paso")
	check(is_equal_approx(coarse.get_progress(), 0.2), "ritmo base")
	check(not coarse.is_distracted(), "concentrado")
	coarse.advance(5.5)
	check(coarse.is_distracted(), "desconcentrado")
	var before := coarse.get_progress()
	coarse.advance(1.0)
	check(absf(coarse.get_progress() - before - 0.025) < 0.0001, "2,5 veces más rápido")


func test_distraction_notifies_once() -> void:
	var texts: Array[String] = []
	var listener := func(text: String, _seconds: float) -> void: texts.append(text)
	EventBus.notification_requested.connect(listener)
	DreamManager.start_pursuit(10.0)
	for i in 110:
		DreamManager.advance(0.1)
	EventBus.notification_requested.disconnect(listener)
	check_eq(texts.size(), DreamPursuit.DISTRACTIONS.size(), "avisos")


func test_save_keeps_exact_pursuit_without_frame_writes() -> void:
	DreamManager.start_pursuit(10.0)
	DreamManager.start_dream(Ids.DREAM_DUEL)
	var writes := [0]
	var listener := func(_s: StringName, _i: StringName, _v: Variant) -> void: writes[0] += 1
	GameState.value_changed.connect(listener)
	for i in 37:
		DreamManager.advance(0.1)
	GameState.value_changed.disconnect(listener)
	check_eq(writes[0], 0, "sin escrituras por frame")
	var before := DreamManager.get_pursuit_progress()
	check_eq(SaveManager.save_game(_path), OK, "guardar")
	GameState.reset()
	check_eq(DreamManager.get_pursuit_progress(), 0.0, "reinicio")
	check_eq(SaveManager.load_game(_path), OK, "cargar")
	check(absf(DreamManager.get_pursuit_progress() - before) < 1e-9, "progreso exacto salvo redondeo JSON")
	check_eq(DreamManager.get_active_dream(), Ids.DREAM_DUEL, "sueño activo")
	DreamManager.advance(6.2)
	check_eq(_caught, 0, "aún no")
	DreamManager.advance(0.2)
	check_eq(_caught, 1, "continúa tras cargar")
