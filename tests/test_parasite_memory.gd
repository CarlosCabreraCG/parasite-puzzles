extends TestCase
## Conocimiento y progresión del parásito.

var thoughts: Array[String] = []
var unlocked: Array[StringName] = []


func before_each() -> void:
	ParasiteManager.set_process(false)
	EventBus.notification_requested.connect(_on_thought)
	EventBus.parasite_ability_unlocked.connect(_on_unlocked)


func after_each() -> void:
	EventBus.notification_requested.disconnect(_on_thought)
	EventBus.parasite_ability_unlocked.disconnect(_on_unlocked)
	ParasiteManager.set_facility_provider(FacilityManager)
	ParasiteManager.set_process(true)


func _on_thought(text: String, _seconds: float) -> void:
	thoughts.append(text)


func _on_unlocked(id: StringName) -> void:
	unlocked.append(id)


func _see(target: StringName, action: StringName, times := 1) -> void:
	for index in times:
		EventBus.world_action_performed.emit(Ids.SCIENTIST, target, action, {})


func test_content_is_consistent() -> void:
	var taught: Array = ParasiteMemoryDatabase.RULES.map(
			func(rule: Dictionary) -> StringName: return rule["memory"])
	check_eq(ParasiteManager.memories.get_all().size(), 8, "memorias")
	for memory: MemoryData in ParasiteManager.memories.get_all():
		check(not memory.title.is_empty() and not memory.text.is_empty(), "texto de %s" % memory.id)
		check(taught.has(memory.id), "se puede aprender %s" % memory.id)
	for id: StringName in taught:
		check(ParasiteManager.get_memory_data(id) != null, "regla con recuerdo %s" % id)
	check_eq(ParasiteManager.progression.get_all().size(), 3, "capacidades")
	for ability: ParasiteAbilityData in ParasiteManager.progression.get_all():
		check(not ability.description.is_empty(), "pensamiento de %s" % ability.id)
		check(not ability.required_memories.is_empty(), "requisitos de %s" % ability.id)
		for id in ability.required_memories:
			check(ParasiteManager.get_memory_data(id) != null, "requisito %s" % id)


func test_starts_ignorant() -> void:
	check(ParasiteManager.get_known_memories().is_empty(), "sin recuerdos")
	check(not ParasiteManager.has_ability(Ids.ABILITY_DEVICES), "sin capacidades")
	check_eq(ParasiteManager.get_max_difficulty(), 1, "instinto")


func test_abilities_need_all_memories() -> void:
	ParasiteManager.learn(ParasiteMemoryDatabase.DOORS)
	check(unlocked.is_empty() and thoughts.is_empty(), "incompleta")
	ParasiteManager.learn(ParasiteMemoryDatabase.CORRIDOR)
	ParasiteManager.learn(ParasiteMemoryDatabase.CORRIDOR)
	check_eq(unlocked, [Ids.ABILITY_DEVICES] as Array[StringName], "un solo desbloqueo")
	check_eq(thoughts.size(), 1, "un pensamiento")
	check_eq(ParasiteManager.get_max_difficulty(), 2, "dispositivos")
	ParasiteManager.learn(ParasiteMemoryDatabase.NAME)
	ParasiteManager.learn(ParasiteMemoryDatabase.INVENTORY)
	check_eq(ParasiteManager.get_max_difficulty(), 3, "recuerdos")
	ParasiteManager.learn(ParasiteMemoryDatabase.CIRCUITS)
	ParasiteManager.learn(ParasiteMemoryDatabase.PATTERN)
	check_eq(ParasiteManager.get_max_difficulty(), 4, "circuitos")


func test_unknown_memory_is_rejected() -> void:
	expected_errors = 1
	ParasiteManager.learn(&"memory_missing")
	check(not ParasiteManager.knows(&"memory_missing"), "no se guarda")


func test_learns_from_watching_scientist() -> void:
	_see(Ids.DOOR_LAB, Ids.ACTION_CLOSE, 5)
	check(ParasiteManager.get_known_memories().is_empty(), "acción irrelevante")
	_see(Ids.DOOR_LAB, Ids.ACTION_OPEN)
	check(not ParasiteManager.knows(ParasiteMemoryDatabase.DOORS), "una vez no basta")
	_see(Ids.DOOR_LAB, Ids.ACTION_OPEN)
	check(ParasiteManager.knows(ParasiteMemoryDatabase.DOORS), "aprende mirando")


func test_sharing_is_limited_per_wake() -> void:
	_see(Ids.SYSTEM_LOCKDOWN, Ids.ACTION_TOGGLE)
	_see(Ids.SYSTEM_DECON, Ids.ACTION_TOGGLE)
	_see(Ids.PUZZLE_POWER, &"connect", 10)
	check_eq(ParasiteManager.get_known_memories().size(), 2, "tope por vigilia")
	await ConsciousnessManager.request_switch(Ids.PARASITE, &"test")
	check(ParasiteManager.knows(ParasiteMemoryDatabase.NAME), "recuerdo al tomar el cuerpo")
	await ConsciousnessManager.request_switch(Ids.SCIENTIST, &"test")
	_see(Ids.PUZZLE_POWER, &"connect")
	check(ParasiteManager.has_ability(Ids.ABILITY_CIRCUITS), "nueva vigilia")


func test_knowing_is_not_executing() -> void:
	for memory: MemoryData in ParasiteManager.memories.get_all():
		ParasiteManager.learn(memory.id)
	ParasiteManager.set_facility_provider(null)
	await ConsciousnessManager.request_switch(Ids.PARASITE, &"test")
	ParasiteManager.advance(1000.0)
	check_eq(ParasiteManager.get_room(), Ids.ROOM_LAB, "sin medios no avanza")
