class_name FacilityLevel
extends Node3D
## Construye el mapa del prototipo a partir de FacilityLayout.

const DOOR_SCENE := preload("res://scenes/facility/door.tscn")

var _doors: Dictionary = {}
var _markers: Dictionary = {}


func _ready() -> void:
	_build_rooms()
	_build_doors()
	_build_markers()
	_build_system_panels()


## Centro de la planta, a ras de suelo.
func get_room_center(room_id: StringName) -> Vector3:
	return to_global(FacilityLayout.get_room_center(room_id))


## Centro del hueco, a ras de suelo.
func get_door_position(door_id: StringName) -> Vector3:
	return to_global(FacilityLayout.DOORS[door_id]["position"])


## Vacío si la posición está fuera de la instalación.
func get_room_at(world_position: Vector3) -> StringName:
	return FacilityLayout.get_room_at(to_local(world_position))


func get_spawn_transform() -> Transform3D:
	return get_marker(&"player_spawn").global_transform


func get_door(door_id: StringName) -> FacilityDoor:
	return _doors.get(door_id)


func get_marker(marker_name: StringName) -> Marker3D:
	return _markers.get(marker_name)


func get_marker_names(room_id: StringName) -> Array[StringName]:
	var names: Array[StringName] = []
	for marker_name: String in FacilityLayout.MARKERS.get(room_id, {}):
		names.append(StringName(marker_name))
	return names


func set_ceilings_visible(ceilings_visible: bool) -> void:
	for ceiling: Node3D in get_tree().get_nodes_in_group(RoomBuilder.CEILING_GROUP):
		if is_ancestor_of(ceiling):
			ceiling.visible = ceilings_visible


func _build_rooms() -> void:
	var rooms := _add_group("Rooms", self)
	for room_id: StringName in FacilityLayout.ROOMS:
		var openings: Array[Vector3] = []
		for door: Dictionary in FacilityLayout.DOORS.values():
			if room_id in door["rooms"]:
				openings.append(door["position"])
		var body := RoomBuilder.build_room(room_id, FacilityLayout.ROOMS[room_id], openings)
		var table_center: Vector3 = FacilityLayout.TABLES[room_id][0]
		var table_size: Vector3 = FacilityLayout.TABLES[room_id][1]
		RoomBuilder.add_box(body, "Mesa", table_size, table_center + Vector3.UP * table_size.y * 0.5,
				Color(0.4, 0.4, 0.42))
		rooms.add_child(body)


func _build_doors() -> void:
	var doors := _add_group("Doors", self)
	for door_id: StringName in FacilityLayout.DOORS:
		var data: Dictionary = FacilityLayout.DOORS[door_id]
		var door := DOOR_SCENE.instantiate() as FacilityDoor
		door.name = door_id
		door.door_id = door_id
		door.position = data["position"]
		door.rotation_degrees.y = data["yaw"]
		door.add_child(RoomBuilder.create_label(
				FacilityLayout.ROOMS[data["rooms"][1]]["name"], Vector3(0, 2.6, 0.11), 0.0))
		door.add_child(RoomBuilder.create_label(
				FacilityLayout.ROOMS[data["rooms"][0]]["name"], Vector3(0, 2.6, -0.11), 180.0))
		doors.add_child(door)
		_doors[door_id] = door


func _build_markers() -> void:
	var root := _add_group("Markers", self)
	_add_marker(root, "player_spawn", FacilityLayout.SPAWN_POSITION, FacilityLayout.SPAWN_YAW)
	for room_id: StringName in FacilityLayout.MARKERS:
		var group := _add_group(room_id, root)
		for marker_name: String in FacilityLayout.MARKERS[room_id]:
			var data: Array = FacilityLayout.MARKERS[room_id][marker_name]
			_add_marker(group, marker_name, data[0], data[1])


func _build_system_panels() -> void:
	var panels := _add_group("SystemPanels", self)
	for data: Array in FacilityLayout.SYSTEM_PANELS:
		var panel := SystemPanel.create(data[0])
		panel.position = data[1]
		panel.rotation_degrees.y = data[2]
		panels.add_child(panel, true)


func _add_marker(parent: Node3D, marker_name: String, at: Vector3, yaw: float) -> void:
	var marker := Marker3D.new()
	marker.name = marker_name
	marker.position = at
	marker.rotation_degrees.y = yaw
	parent.add_child(marker)
	_markers[StringName(marker_name)] = marker


func _add_group(group_name: String, parent: Node3D) -> Node3D:
	var group := Node3D.new()
	group.name = group_name
	parent.add_child(group)
	return group
