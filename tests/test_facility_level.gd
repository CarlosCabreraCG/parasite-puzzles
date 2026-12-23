extends TestCase
## Nivel, puertas físicas y paso de una cápsula del tamaño del jugador.

const LEVEL := preload("res://scenes/facility/facility_level.tscn")
const CAPSULE_RADIUS := 0.4
const CAPSULE_HEIGHT := 1.8

var _level: FacilityLevel


func before_each() -> void:
	_level = LEVEL.instantiate()
	_level.position = Vector3(30, 5, -12)
	add_child(_level)
	await _settle()


func after_each() -> void:
	_level.queue_free()
	for id: StringName in FacilityLayout.DOORS:
		FacilityManager.unregister_door(id)


func _settle() -> void:
	await get_tree().create_timer(FacilityDoor.SLIDE_SECONDS + 0.15).timeout
	await get_tree().physics_frame
	await get_tree().physics_frame


func _capsule() -> CapsuleShape3D:
	var capsule := CapsuleShape3D.new()
	capsule.radius = CAPSULE_RADIUS
	capsule.height = CAPSULE_HEIGHT
	return capsule


func _query(at: Vector3) -> PhysicsShapeQueryParameters3D:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _capsule()
	query.transform.origin = at + Vector3.UP * (CAPSULE_HEIGHT * 0.5 + 0.02)
	query.collision_mask = 1
	return query


## Fracción del recorrido de 2 m que la cápsula completa a través de la puerta.
func _cross(door_id: StringName, from_inside: bool) -> float:
	var door := _level.get_door(door_id)
	var side := -1.0 if from_inside else 1.0
	var start := door.to_global(Vector3(0, 0, side))
	var query := _query(start)
	query.motion = door.to_global(Vector3(0, 0, -side)) - start
	var space := _level.get_world_3d().direct_space_state
	check(space.intersect_shape(query, 1).is_empty(), "salida libre en %s" % door_id)
	return space.cast_motion(query)[0]


func test_doors_block_and_let_pass() -> void:
	for id: StringName in FacilityLayout.DOORS:
		for inside: bool in [false, true]:
			check(_cross(id, inside) < 0.5, "%s cerrada bloquea" % id)
		FacilityManager.set_locked(id, true)
		check(WorldActions.request(Ids.SCIENTIST, id, Ids.ACTION_BYPASS), "forzar %s" % id)
	await _settle()
	for id: StringName in FacilityLayout.DOORS:
		for inside: bool in [false, true]:
			check_eq(_cross(id, inside), 1.0, "%s abierta deja pasar" % id)
		WorldActions.request(Ids.SCIENTIST, id, Ids.ACTION_CLOSE)
	await _settle()
	for id: StringName in FacilityLayout.DOORS:
		check(_cross(id, false) < 0.5, "%s vuelve a bloquear" % id)


func test_door_waits_for_occupant() -> void:
	var door := _level.get_door(Ids.DOOR_LAB)
	WorldActions.request(Ids.SCIENTIST, Ids.DOOR_LAB, Ids.ACTION_OPEN)
	await _settle()
	var occupant := CharacterBody3D.new()
	occupant.collision_layer = 2
	var collision := CollisionShape3D.new()
	collision.shape = _capsule()
	occupant.add_child(collision)
	occupant.position = _level.get_door_position(Ids.DOOR_LAB) + Vector3.UP * 0.95
	add_child(occupant)
	await get_tree().physics_frame
	WorldActions.request(Ids.SCIENTIST, Ids.DOOR_LAB, Ids.ACTION_CLOSE)
	await _settle()
	check(door.is_passable(), "no aplasta")
	occupant.position.z += 1.0
	await _settle()
	check(not door.is_passable(), "cierra al quedar libre")
	occupant.queue_free()


func test_interactables_follow_state() -> void:
	var door := _level.get_door(Ids.DOOR_LAB)
	var panel := Interactable.find_on(door.get_node("PanelBack"))
	var lever := Interactable.find_on(door.get_node("Lever"))
	check_eq(panel.get_interaction_text(), "Abrir puerta", "cerrada")
	check(not lever.can_interact(Ids.SCIENTIST), "palanca en reposo")
	check(panel.interact(Ids.SCIENTIST), "abrir")
	check_eq(panel.get_interaction_text(), "Cerrar puerta", "abierta")
	check(panel.interact(Ids.SCIENTIST), "cerrar")
	FacilityManager.set_system_active(Ids.SYSTEM_LOCKDOWN, true)
	check_eq(panel.get_interaction_text(), "Bloqueada: confinamiento activo", "bloqueada")
	check(not panel.interact(Ids.SCIENTIST), "no abre")
	check(lever.interact(Ids.SCIENTIST), "palanca")
	check(FacilityManager.is_open(Ids.DOOR_LAB), "abierta por palanca")
	PrototypePuzzles.create_all()
	_set_power(true)
	var decon := Interactable.find_on(_level.get_door(Ids.DOOR_DECON).get_node("Blocker"))
	check_eq(decon.get_interaction_text(), "Bloqueada: confinamiento activo", "esclusa confinada")
	FacilityManager.set_system_active(Ids.SYSTEM_LOCKDOWN, false)
	check_eq(decon.get_interaction_text(), "Bloqueada por su mecanismo", "el motivo se actualiza")
	_set_power(false)
	var isolation := Interactable.find_on(_level.get_door(Ids.DOOR_ISOLATION).get_node("Blocker"))
	check_eq(isolation.get_interaction_text(), "Sin energía", "sin energía")


func _set_power(on: bool) -> void:
	PuzzleManager.set_input(Ids.PUZZLE_POWER, &"fuse_main", on)
	PuzzleManager.set_input(Ids.PUZZLE_POWER, &"switch_main", on)
	PuzzleManager.set_input(Ids.PUZZLE_POWER, &"switch_overload", not on)


## Un rayo desde el interior de cada sala debe alcanzar la palanca y el panel.
func test_controls_are_reachable() -> void:
	var space := _level.get_world_3d().direct_space_state
	for id: StringName in FacilityLayout.DOORS:
		var door := _level.get_door(id)
		for control: String in ["Lever", "PanelBack", "PanelFront"]:
			var side := 1.2 if control == "PanelFront" else -1.2
			var target := (door.get_node(control) as Node3D).global_position
			var query := PhysicsRayQueryParameters3D.create(door.to_global(Vector3(0, 1.6, side)), target)
			check(space.intersect_ray(query).get("collider") == door.get_node(control),
					"%s de %s" % [control, id])
	for panel: SystemPanel in _level.get_node("SystemPanels").get_children():
		var query := PhysicsRayQueryParameters3D.create(
				panel.to_global(Vector3(0, 0.2, 1.2)), panel.global_position)
		check(space.intersect_ray(query).get("collider") == panel, "panel %s" % panel.name)


func test_queries_use_global_positions() -> void:
	for room: StringName in FacilityLayout.ROOMS:
		check_eq(_level.get_room_at(_level.get_room_center(room)), room, "centro")
		for marker_name in _level.get_marker_names(room):
			check_eq(_level.get_room_at(_level.get_marker(marker_name).global_position), room, marker_name)
	check_eq(_level.get_room_at(Vector3.ZERO), &"", "fuera")
	check_eq(_level.get_room_at(_level.get_spawn_transform().origin), Ids.ROOM_LAB, "despertar")
	for id: StringName in FacilityLayout.DOORS:
		check(_level.get_door(id).global_position.is_equal_approx(_level.get_door_position(id)), id)
	var space := _level.get_world_3d().direct_space_state
	check(space.intersect_shape(_query(_level.get_spawn_transform().origin), 1).is_empty(), "sitio libre")


func test_restored_state_moves_door() -> void:
	var saved := GameState.to_dict()
	saved[GameState.DOORS][Ids.DOOR_STORAGE]["open"] = true
	GameState.from_dict(saved)
	await _settle()
	check(_level.get_door(Ids.DOOR_STORAGE).is_passable(), "abierta al cargar")
