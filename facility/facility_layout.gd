class_name FacilityLayout
extends RefCounted
## Datos del mapa del prototipo. Coordenadas locales al nivel, en metros; suelo en y = 0.

const WALL_HEIGHT := 3.0
const DOOR_WIDTH := 1.4
const DOOR_HEIGHT := 2.2

## rect: planta en XZ.
const ROOMS := {
	Ids.ROOM_CORRIDOR: {"name": "Pasillo", "rect": Rect2(-10, -1.5, 20, 3), "color": Color(0.55, 0.55, 0.58)},
	Ids.ROOM_LAB: {"name": "Laboratorio", "rect": Rect2(-10, -9.5, 10, 8), "color": Color(0.45, 0.62, 0.72)},
	Ids.ROOM_STORAGE: {"name": "Almacén", "rect": Rect2(0, -7.5, 8, 6), "color": Color(0.62, 0.5, 0.36)},
	Ids.ROOM_ELECTRICAL: {"name": "Sala eléctrica", "rect": Rect2(-10, 1.5, 8, 6), "color": Color(0.7, 0.64, 0.3)},
	Ids.ROOM_SECURITY: {"name": "Seguridad", "rect": Rect2(-2, 1.5, 8, 6), "color": Color(0.65, 0.4, 0.4)},
	Ids.ROOM_DECON: {"name": "Descontaminación", "rect": Rect2(10, -2, 4, 4), "color": Color(0.4, 0.66, 0.5)},
	Ids.ROOM_ISOLATION: {"name": "Aislamiento", "rect": Rect2(14, -3, 6, 6), "color": Color(0.56, 0.44, 0.68)},
}

## rooms[1] es el lado interior: allí está la palanca de emergencia. yaw orienta -Z hacia ese lado.
## El resto de claves son la config de FacilityManager.register_door.
const DOORS := {
	Ids.DOOR_LAB: {
		"position": Vector3(-5, 0, -1.5), "yaw": 0.0,
		"rooms": [Ids.ROOM_CORRIDOR, Ids.ROOM_LAB], "difficulty": 1,
	},
	Ids.DOOR_STORAGE: {
		"position": Vector3(4, 0, -1.5), "yaw": 0.0,
		"rooms": [Ids.ROOM_CORRIDOR, Ids.ROOM_STORAGE], "difficulty": 1,
	},
	Ids.DOOR_ELECTRICAL: {
		"position": Vector3(-6, 0, 1.5), "yaw": 180.0,
		"rooms": [Ids.ROOM_CORRIDOR, Ids.ROOM_ELECTRICAL], "difficulty": 1, "manual": true,
	},
	Ids.DOOR_SECURITY: {
		"position": Vector3(2, 0, 1.5), "yaw": 180.0,
		"rooms": [Ids.ROOM_CORRIDOR, Ids.ROOM_SECURITY], "difficulty": 2,
		"mechanism": Ids.PUZZLE_SECURITY, "power": Ids.PUZZLE_POWER,
	},
	Ids.DOOR_DECON: {
		"position": Vector3(10, 0, 0), "yaw": -90.0,
		"rooms": [Ids.ROOM_CORRIDOR, Ids.ROOM_DECON], "difficulty": 2,
		"mechanism": Ids.PUZZLE_DECON, "power": Ids.PUZZLE_POWER, "airlock": true,
	},
	Ids.DOOR_ISOLATION: {
		"position": Vector3(14, 0, 0), "yaw": -90.0,
		"rooms": [Ids.ROOM_DECON, Ids.ROOM_ISOLATION], "difficulty": 3,
		"power": Ids.PUZZLE_POWER, "airlock": true,
	},
}

## nombre -> [posición, yaw]. El eje +Z del marcador apunta hacia el interior de la habitación.
const MARKERS := {
	Ids.ROOM_LAB: {
		"terminal_lab": [Vector3(-9.9, 1.4, -5), 90.0],
		"source_lab": [Vector3(-0.6, 0, -8.8), -90.0],
		"item_lab_1": [Vector3(-6, 0.9, -9), 0.0],
		"item_lab_2": [Vector3(-5, 0.9, -9), 0.0],
		"document_lab": [Vector3(-4, 0.9, -9), 0.0],
		"crate_lab": [Vector3(-1.2, 0, -2.6), 0.0],
	},
	Ids.ROOM_CORRIDOR: {
		"terminal_corridor": [Vector3(-9.9, 1.4, 0), 90.0],
		"terminal_puzzle_security": [Vector3(3.9, 1.4, 1.4), 180.0],
		"terminal_puzzle_decon": [Vector3(8, 1.4, -1.4), 0.0],
		"source_corridor": [Vector3(9.4, 0, -1.1), 0.0],
		"item_corridor": [Vector3(-1, 0.9, -1.15), 0.0],
		"document_corridor": [Vector3(0, 0.9, -1.15), 0.0],
		"crate_corridor": [Vector3(7, 0, 0.9), 0.0],
	},
	Ids.ROOM_STORAGE: {
		"terminal_storage": [Vector3(0.1, 1.4, -4.5), 90.0],
		"source_storage": [Vector3(7.4, 0, -6.8), -90.0],
		"item_storage_1": [Vector3(2.5, 0.9, -7), 0.0],
		"item_storage_2": [Vector3(3.5, 0.9, -7), 0.0],
		"item_storage_3": [Vector3(4.5, 0.9, -7), 0.0],
		"document_storage": [Vector3(5.5, 0.9, -7), 0.0],
		"crate_storage_1": [Vector3(1.1, 0, -2.5), 0.0],
		"crate_storage_2": [Vector3(6.9, 0, -2.6), 0.0],
		"crate_storage_3": [Vector3(6.9, 0, -4.4), 0.0],
	},
	Ids.ROOM_ELECTRICAL: {
		"terminal_electrical": [Vector3(-9.9, 1.4, 4.5), 90.0],
		"terminal_puzzle_power": [Vector3(-2.1, 1.4, 4.5), -90.0],
		"source_electrical": [Vector3(-9.3, 0, 6.8), 90.0],
		"source_power": [Vector3(-2.7, 0, 6.8), -90.0],
		"item_electrical_1": [Vector3(-7, 0.9, 7), 180.0],
		"item_electrical_2": [Vector3(-6, 0.9, 7), 180.0],
		"document_electrical": [Vector3(-5, 0.9, 7), 180.0],
		"crate_electrical": [Vector3(-9.2, 0, 2.4), 0.0],
	},
	Ids.ROOM_SECURITY: {
		"terminal_security": [Vector3(5.9, 1.4, 4.5), -90.0],
		"source_security": [Vector3(5.3, 0, 6.8), -90.0],
		"item_security_1": [Vector3(1, 0.9, 7), 180.0],
		"item_security_2": [Vector3(2, 0.9, 7), 180.0],
		"document_security": [Vector3(3, 0.9, 7), 180.0],
		"crate_security": [Vector3(5.2, 0, 2.4), 0.0],
	},
	Ids.ROOM_DECON: {
		"terminal_decon": [Vector3(12.7, 1.4, 1.9), 180.0],
		"source_decon": [Vector3(13.4, 0, -1.5), 0.0],
		"item_decon": [Vector3(11.6, 0.9, -1.65), 0.0],
		"document_decon": [Vector3(12.4, 0.9, -1.65), 0.0],
		"crate_decon": [Vector3(12.1, 0, 1.4), 0.0],
	},
	Ids.ROOM_ISOLATION: {
		"terminal_isolation": [Vector3(17, 1.4, -2.9), 0.0],
		"source_isolation": [Vector3(15.2, 0, 2.4), 180.0],
		"item_isolation_1": [Vector3(19.5, 0.9, -1), -90.0],
		"item_isolation_2": [Vector3(19.5, 0.9, 0), -90.0],
		"document_isolation": [Vector3(19.5, 0.9, 1), -90.0],
		"crate_isolation": [Vector3(18.2, 0, 2.2), 0.0],
	},
}

## habitación -> [centro en planta, tamaño].
const TABLES := {
	Ids.ROOM_LAB: [Vector3(-5, 0, -9), Vector3(3.2, 0.9, 0.8)],
	Ids.ROOM_CORRIDOR: [Vector3(-0.5, 0, -1.15), Vector3(1.6, 0.9, 0.4)],
	Ids.ROOM_STORAGE: [Vector3(4, 0, -7), Vector3(4, 0.9, 0.8)],
	Ids.ROOM_ELECTRICAL: [Vector3(-6, 0, 7), Vector3(3.2, 0.9, 0.8)],
	Ids.ROOM_SECURITY: [Vector3(2, 0, 7), Vector3(3.2, 0.9, 0.8)],
	Ids.ROOM_DECON: [Vector3(12, 0, -1.65), Vector3(1.4, 0.9, 0.4)],
	Ids.ROOM_ISOLATION: [Vector3(19.5, 0, 0), Vector3(0.8, 0.9, 3)],
}

## Controles de sistemas: [sistema, posición, yaw]. El de la sala eléctrica garantiza que el
## confinamiento siempre se pueda anular (su puerta es manual).
const SYSTEM_PANELS := [
	[Ids.SYSTEM_LOCKDOWN, Vector3(-3.5, 1.4, 1.64), 0.0],
	[Ids.SYSTEM_LOCKDOWN, Vector3(-1.86, 1.4, 3.5), 90.0],
	[Ids.SYSTEM_DECON, Vector3(-1.86, 1.4, 5.5), 90.0],
	[Ids.SYSTEM_DECON, Vector3(11.3, 1.4, 1.86), 180.0],
]

const SPAWN_POSITION := Vector3(-5, 0, -5.5)
const SPAWN_YAW := 180.0


## Vacío si el punto queda fuera de la instalación.
static func get_room_at(point: Vector3) -> StringName:
	if point.y < -0.5 or point.y > WALL_HEIGHT:
		return &""
	for room: StringName in ROOMS:
		if (ROOMS[room]["rect"] as Rect2).has_point(Vector2(point.x, point.z)):
			return room
	return &""


static func get_room_center(room_id: StringName) -> Vector3:
	var center := (ROOMS[room_id]["rect"] as Rect2).get_center()
	return Vector3(center.x, 0, center.y)


## Permite usar la instalación sin escenas (pruebas de lógica, servidor).
static func register_all_doors() -> void:
	for door: StringName in DOORS:
		FacilityManager.register_door(door, DOORS[door])
