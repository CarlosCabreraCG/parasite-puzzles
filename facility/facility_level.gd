class_name FacilityLevel
extends Node3D
## Construye el mapa del prototipo a partir de FacilityLayout.

const DOOR_SCENE := preload("res://scenes/facility/door.tscn")
const LAMP_MODEL := preload("res://assets/models/ceiling_lamp.glb")
## modelo -> [escena, caja de colisión apoyada en su origen].
const MODELS := {
	&"lab_table": [preload("res://assets/models/lab_table.glb"), Vector3(3.2, 0.9, 0.8)],
	&"narrow_table": [preload("res://assets/models/narrow_table.glb"), Vector3(1.5, 0.9, 0.4)],
	&"chair": [preload("res://assets/models/chair.glb"), Vector3(0.5, 0.95, 0.55)],
	&"shelf": [preload("res://assets/models/shelf.glb"), Vector3(1.63, 2.0, 0.45)],
	&"electrical_cabinet": [preload("res://assets/models/electrical_cabinet.glb"), Vector3(0.8, 1.9, 0.35)],
	&"containment_chamber": [preload("res://assets/models/containment_chamber.glb"), Vector3(1.2, 2.5, 1.2)],
	&"pipe_run": [preload("res://assets/models/pipe_run.glb"), Vector3.ZERO],
	&"microscope": [preload("res://assets/models/microscope.glb"), Vector3.ZERO],
	&"workstation": [preload("res://assets/models/workstation.glb"), Vector3.ZERO],
	&"glassware": [preload("res://assets/models/glassware.glb"), Vector3.ZERO],
	&"centrifuge": [preload("res://assets/models/centrifuge.glb"), Vector3.ZERO],
}
## [modelo, posición, yaw]: el frente (+Z) mira hacia la sala. Los muebles dejan libres las puertas,
## el centro de cada habitación y el sitio desde el que se usa cada marcador. Las tuberías van a
## 2,86 m, fuera del alcance de cualquier cuerpo, y por eso no chocan. El instrumental tampoco choca:
## va sobre las mesas y apartado de los objetos que se recogen.
const FURNITURE := {
	Ids.ROOM_LAB: [
		[&"lab_table", Vector3(-9.45, 0, -7.35), 90.0],
		[&"workstation", Vector3(-9.55, 0.9, -7.2), 90.0],
		[&"microscope", Vector3(-9.45, 0.9, -8.0), 90.0],
		[&"centrifuge", Vector3(-9.5, 0.9, -8.6), 90.0],
		[&"glassware", Vector3(-9.45, 0.9, -6.35), 90.0],
		[&"glassware", Vector3(-6.0, 0.9, -9.27), 0.0],
		[&"chair", Vector3(-8.45, 0, -7.1), -75.0],
		[&"chair", Vector3(-2.7, 0, -8.8), 215.0],
		[&"shelf", Vector3(-0.35, 0, -5.6), -90.0],
		[&"shelf", Vector3(-0.35, 0, -4.0), -90.0],
		[&"pipe_run", Vector3(-9.9, 2.86, -5.5), 90.0],
	],
	Ids.ROOM_CORRIDOR: [
		[&"pipe_run", Vector3(-1, 2.86, -1.4), 0.0],
		[&"pipe_run", Vector3(-2, 2.86, 1.4), 180.0],
		[&"pipe_run", Vector3(6.5, 2.86, 1.4), 180.0],
	],
	Ids.ROOM_STORAGE: [
		[&"shelf", Vector3(0.35, 0, -6.4), 90.0],
		[&"shelf", Vector3(0.35, 0, -3.2), 90.0],
		[&"shelf", Vector3(7.65, 0, -5.4), -90.0],
		[&"pipe_run", Vector3(4, 2.86, -7.4), 0.0],
	],
	Ids.ROOM_ELECTRICAL: [
		[&"electrical_cabinet", Vector3(-9.72, 0, 3.4), 90.0],
		[&"electrical_cabinet", Vector3(-9.72, 0, 5.5), 90.0],
		[&"electrical_cabinet", Vector3(-8.1, 0, 1.78), 0.0],
		[&"electrical_cabinet", Vector3(-2.28, 0, 3.1), -90.0],
		[&"pipe_run", Vector3(-6, 2.86, 7.4), 180.0],
	],
	Ids.ROOM_SECURITY: [
		[&"workstation", Vector3(1.5, 0.9, 7.2), 180.0],
		[&"workstation", Vector3(2.5, 0.9, 7.2), 180.0],
		[&"chair", Vector3(-0.2, 0, 6.6), 60.0],
		[&"shelf", Vector3(-0.5, 0, 1.85), 0.0],
		[&"pipe_run", Vector3(2, 2.86, 7.4), 180.0],
	],
	Ids.ROOM_ISOLATION: [
		[&"microscope", Vector3(19.65, 0.9, -0.5), -90.0],
		[&"glassware", Vector3(19.65, 0.9, 0.5), -90.0],
		[&"containment_chamber", Vector3(18.95, 0, -2.25), -30.0],
		[&"pipe_run", Vector3(17, 2.86, 2.9), 180.0],
	],
}
const LAMPS: Array[Vector3] = [
	Vector3(-6.6, 3, 0), Vector3(0, 3, 0), Vector3(6.6, 3, 0),
	Vector3(-7.2, 3, -5.5), Vector3(-2.8, 3, -5.5), Vector3(2.4, 3, -4.5), Vector3(5.6, 3, -4.5),
	Vector3(-7.6, 3, 4.5), Vector3(-4.4, 3, 4.5), Vector3(0.4, 3, 4.5), Vector3(3.6, 3, 4.5),
	Vector3(12, 3, 0), Vector3(17, 3, 0),
]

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
		_add_table(body, room_id)
		for data: Array in FURNITURE.get(room_id, []):
			var model: Array = MODELS[data[0]]
			RoomBuilder.add_model(body, data[0], model[0], model[1], data[1], data[2])
		rooms.add_child(body)
	for at in LAMPS:
		var lamp := LAMP_MODEL.instantiate() as Node3D
		lamp.position = at
		lamp.add_to_group(RoomBuilder.CEILING_GROUP)
		rooms.add_child(lamp)


## Viste cada mesa de FacilityLayout con el modelo que mejor le va, estirado hasta su largo y con el
## frente hacia el centro de la sala.
func _add_table(body: StaticBody3D, room_id: StringName) -> void:
	var center: Vector3 = FacilityLayout.TABLES[room_id][0]
	var size: Vector3 = FacilityLayout.TABLES[room_id][1]
	var inward := FacilityLayout.get_room_center(room_id) - center
	var yaw := 0.0 if inward.z > 0.0 else 180.0
	if size.z > size.x:
		yaw = 90.0 if inward.x > 0.0 else -90.0
		size = Vector3(size.z, size.y, size.x)
	var model: Array = MODELS[&"lab_table" if size.z > 0.6 else &"narrow_table"]
	RoomBuilder.add_model(body, "Mesa", model[0], size, center, yaw, size.x / (model[1] as Vector3).x)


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
