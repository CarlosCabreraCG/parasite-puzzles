class_name FacilityLayout
extends RefCounted
## Datos del mapa del prototipo. Coordenadas locales al nivel, en metros; suelo en y = 0.

const WALL_HEIGHT := 3.0
const DOOR_WIDTH := 1.4
const DOOR_HEIGHT := 2.2

## rect: planta en XZ. Opcionales: height, tile (lado de la losa), light (energía) y stand (sitio libre
## en el que situar un cuerpo cuando algo ocupa el centro).
const ROOMS := {
	Ids.ROOM_CORRIDOR: {"name": "Pasillo", "rect": Rect2(-10, -1.5, 20, 3), "color": Color(0.55, 0.55, 0.58)},
	Ids.ROOM_LAB: {"name": "Laboratorio", "rect": Rect2(-10, -9.5, 10, 8), "color": Color(0.45, 0.62, 0.72)},
	Ids.ROOM_STORAGE: {"name": "Almacén", "rect": Rect2(0, -7.5, 8, 6), "color": Color(0.62, 0.5, 0.36)},
	Ids.ROOM_ELECTRICAL: {"name": "Sala eléctrica", "rect": Rect2(-10, 1.5, 8, 6), "color": Color(0.7, 0.64, 0.3)},
	Ids.ROOM_SECURITY: {"name": "Seguridad", "rect": Rect2(-2, 1.5, 8, 6), "color": Color(0.65, 0.4, 0.4)},
	Ids.ROOM_DECON: {"name": "Descontaminación", "rect": Rect2(10, -2, 4, 4), "color": Color(0.4, 0.66, 0.5)},
	Ids.ROOM_ISOLATION: {"name": "Aislamiento", "rect": Rect2(14, -3, 6, 6), "color": Color(0.56, 0.44, 0.68)},
	Ids.ROOM_TEST: {"name": "Cámara de ensayos", "rect": Rect2(-20, -5, 10, 10),
		"color": Color(0.42, 0.5, 0.66), "height": 6.0, "tile": 2.0, "light": 2.6},
	Ids.ROOM_SPECIMENS: {"name": "Bioarchivo", "rect": Rect2(-20, -13, 10, 8),
		"color": Color(0.24, 0.46, 0.4), "tile": 0.5, "light": 0.9},
	Ids.ROOM_ARCHIVE: {"name": "Archivo", "rect": Rect2(-10, -17.5, 12, 8),
		"color": Color(0.6, 0.47, 0.34), "tile": 0.5, "light": 1.2},
	Ids.ROOM_COOLING: {"name": "Refrigeración", "rect": Rect2(-20, 5, 10, 8),
		"color": Color(0.36, 0.55, 0.62), "height": 4.5, "light": 1.8},
	Ids.ROOM_TUNNEL: {"name": "Túnel de servicio", "rect": Rect2(6, 1.5, 4, 12),
		"color": Color(0.5, 0.46, 0.38), "height": 3.6, "tile": 2.0, "light": 1.1},
	Ids.ROOM_CORE: {"name": "Núcleo", "rect": Rect2(10, 3.5, 10, 10),
		"color": Color(0.62, 0.42, 0.26), "height": 7.0, "tile": 2.0, "light": 2.6, "stand": Vector2(12, 8.5)},
	Ids.ROOM_BREAK: {"name": "Sala de descanso", "rect": Rect2(-2, 7.5, 8, 6),
		"color": Color(0.66, 0.6, 0.44), "tile": 0.5, "light": 1.5},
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
	Ids.DOOR_TEST: {
		"position": Vector3(-10, 0, 0), "yaw": 90.0,
		"rooms": [Ids.ROOM_CORRIDOR, Ids.ROOM_TEST], "difficulty": 1,
	},
	Ids.DOOR_SPECIMENS: {
		"position": Vector3(-15, 0, -5), "yaw": 0.0,
		"rooms": [Ids.ROOM_TEST, Ids.ROOM_SPECIMENS], "difficulty": 2, "mechanism": Ids.PUZZLE_OPTICS,
	},
	Ids.DOOR_ARCHIVE: {
		"position": Vector3(-1.9, 0, -9.5), "yaw": 0.0,
		"rooms": [Ids.ROOM_LAB, Ids.ROOM_ARCHIVE], "difficulty": 3, "mechanism": Ids.PUZZLE_ARCHIVE,
	},
	Ids.DOOR_ARCHIVE_BACK: {
		"position": Vector3(-10, 0, -11.5), "yaw": -90.0,
		"rooms": [Ids.ROOM_SPECIMENS, Ids.ROOM_ARCHIVE], "difficulty": 2, "mechanism": Ids.PUZZLE_WEIGHTS,
	},
	Ids.DOOR_COOLING: {
		"position": Vector3(-15, 0, 5), "yaw": 180.0,
		"rooms": [Ids.ROOM_TEST, Ids.ROOM_COOLING], "difficulty": 1,
	},
	Ids.DOOR_TUNNEL: {
		"position": Vector3(8.5, 0, 1.5), "yaw": 180.0,
		"rooms": [Ids.ROOM_CORRIDOR, Ids.ROOM_TUNNEL], "difficulty": 1,
	},
	Ids.DOOR_CORE: {
		"position": Vector3(10, 0, 8.5), "yaw": -90.0,
		"rooms": [Ids.ROOM_TUNNEL, Ids.ROOM_CORE], "difficulty": 3, "mechanism": Ids.PUZZLE_COOLING,
	},
	Ids.DOOR_BREAK: {
		"position": Vector3(-0.8, 0, 7.5), "yaw": 180.0,
		"rooms": [Ids.ROOM_SECURITY, Ids.ROOM_BREAK], "difficulty": 1,
	},
	Ids.DOOR_BREAK_BACK: {
		"position": Vector3(6, 0, 11), "yaw": 90.0,
		"rooms": [Ids.ROOM_TUNNEL, Ids.ROOM_BREAK], "difficulty": 2, "mechanism": Ids.PUZZLE_CORE,
	},
}

## nombre -> [posición, yaw]. El eje +Z del marcador apunta hacia el interior de la habitación.
const MARKERS := {
	Ids.ROOM_LAB: {
		"terminal_lab": [Vector3(-9.9, 1.4, -5), 90.0],
		"dial_lab_1": [Vector3(-0.1, 1.2, -7.1), -90.0],
		"dial_lab_2": [Vector3(-0.1, 1.2, -7.7), -90.0],
		"dial_lab_3": [Vector3(-0.1, 1.2, -8.3), -90.0],
		"item_lab_1": [Vector3(-6, 0.9, -9), 0.0],
		"item_lab_2": [Vector3(-5, 0.9, -9), 0.0],
		"document_lab": [Vector3(-4, 0.9, -9), 0.0],
		"crate_lab": [Vector3(-1.2, 0, -2.6), 0.0],
	},
	Ids.ROOM_CORRIDOR: {
		"terminal_corridor": [Vector3(-7.8, 1.4, -1.4), 0.0],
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
	Ids.ROOM_TEST: {
		"terminal_puzzle_optics": [Vector3(-10.1, 1.4, -2.8), -90.0],
		"item_test_1": [Vector3(-19.5, 0.9, 0.1), 90.0],
		"item_test_2": [Vector3(-19.5, 0.9, 1.0), 90.0],
		"document_test": [Vector3(-19.5, 0.9, 1.8), 90.0],
		"crate_test_1": [Vector3(-13.2, 0, -3.5), 0.0],
		"crate_test_2": [Vector3(-12, 0, 1.9), 20.0],
	},
	Ids.ROOM_SPECIMENS: {
		"terminal_puzzle_weights": [Vector3(-12.4, 1.4, -5.1), 180.0],
		"item_specimens_1": [Vector3(-14.4, 0.9, -12.4), 0.0],
		"item_specimens_2": [Vector3(-13.4, 0.9, -12.4), 0.0],
		"document_specimens": [Vector3(-12.4, 0.9, -12.4), 0.0],
		"crate_specimens_1": [Vector3(-17.5, 0, -9.2), 0.0],
		"crate_specimens_2": [Vector3(-10.9, 0, -6.7), 15.0],
	},
	Ids.ROOM_ARCHIVE: {
		"item_archive_1": [Vector3(1.5, 0.9, -14.5), -90.0],
		"item_archive_2": [Vector3(1.5, 0.9, -13.5), -90.0],
		"document_archive": [Vector3(1.5, 0.9, -12.5), -90.0],
	},
	Ids.ROOM_COOLING: {
		"terminal_puzzle_cooling": [Vector3(-17.6, 1.4, 5.1), 0.0],
		"source_cooling_1": [Vector3(-18.4, 0, 12.6), 180.0],
		"source_cooling_2": [Vector3(-16.1, 0, 12.6), 180.0],
		"source_cooling_3": [Vector3(-13.8, 0, 12.6), 180.0],
		"source_cooling_4": [Vector3(-11.5, 0, 12.6), 180.0],
		"item_cooling_1": [Vector3(-12.9, 0.9, 5.35), 0.0],
		"item_cooling_2": [Vector3(-12.4, 0.9, 5.35), 0.0],
		"document_cooling": [Vector3(-11.9, 0.9, 5.35), 0.0],
	},
	Ids.ROOM_TUNNEL: {
		"item_tunnel": [Vector3(6.35, 0.9, 4.2), 90.0],
		"document_tunnel": [Vector3(6.35, 0.9, 5.0), 90.0],
		"crate_tunnel": [Vector3(9.4, 0, 4.4), 10.0],
	},
	Ids.ROOM_CORE: {
		"terminal_puzzle_core": [Vector3(19.9, 1.4, 8.5), -90.0],
		"source_core_1": [Vector3(12.6, 0, 3.9), 0.0],
		"source_core_2": [Vector3(14.2, 0, 3.9), 0.0],
		"source_core_3": [Vector3(15.8, 0, 3.9), 0.0],
		"source_core_4": [Vector3(17.4, 0, 3.9), 0.0],
		"item_core_1": [Vector3(14, 0.9, 13), 180.0],
		"item_core_2": [Vector3(15, 0.9, 13), 180.0],
		"document_core": [Vector3(16, 0.9, 13), 180.0],
	},
	Ids.ROOM_BREAK: {
		"item_break": [Vector3(0.9, 0.9, 13.1), 180.0],
		"document_break": [Vector3(1.35, 0.9, 13.1), 180.0],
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
	Ids.ROOM_TEST: [Vector3(-19.5, 0, 0.9), Vector3(0.8, 0.9, 3)],
	Ids.ROOM_SPECIMENS: [Vector3(-13.4, 0, -12.45), Vector3(3.2, 0.9, 0.8)],
	Ids.ROOM_ARCHIVE: [Vector3(1.5, 0, -13.5), Vector3(0.8, 0.9, 3)],
	Ids.ROOM_COOLING: [Vector3(-12.4, 0, 5.35), Vector3(1.6, 0.9, 0.4)],
	Ids.ROOM_TUNNEL: [Vector3(6.35, 0, 4.6), Vector3(0.4, 0.9, 1.6)],
	Ids.ROOM_CORE: [Vector3(15, 0, 13), Vector3(3.2, 0.9, 0.8)],
}

## Controles de sistemas: [sistema, posición, yaw]. El de la sala eléctrica garantiza que el
## confinamiento siempre se pueda anular (su puerta es manual).
const SYSTEM_PANELS := [
	[Ids.SYSTEM_LOCKDOWN, Vector3(-3.5, 1.4, 1.64), 0.0],
	[Ids.SYSTEM_LOCKDOWN, Vector3(-1.86, 1.4, 3.5), 90.0],
	[Ids.SYSTEM_DECON, Vector3(-1.86, 1.4, 5.5), 90.0],
	[Ids.SYSTEM_DECON, Vector3(11.3, 1.4, 1.86), 180.0],
]

## Banco óptico: el haz viaja a BEAM_HEIGHT, por debajo del borde de una caja.
const BEAM_HEIGHT := 0.45
const BEAM_EMITTER := [Vector3(-19.6, 0, -3.5), 90.0]
const BEAM_RECEIVER := [Vector3(-17.5, 0, -0.9), 0.0]
## id -> [posición, orientación inicial en pasos de 45 grados].
const MIRRORS := {
	&"mirror_test_1": [Vector3(-12, 0, -3.5), 0],
	&"mirror_test_2": [Vector3(-12, 0, 3.5), 3],
	&"mirror_test_3": [Vector3(-17.5, 0, 3.5), 2],
}
## Componente de PUZZLE_WEIGHTS -> centro de la placa.
const PLATES := {
	&"plate_south": Vector3(-17.5, 0, -7.2),
	&"plate_middle": Vector3(-17.5, 0, -9.2),
	&"plate_north": Vector3(-17.5, 0, -11.2),
}

const SPAWN_POSITION := Vector3(-5, 0, -5.5)
const SPAWN_YAW := 180.0


## Vacío si el punto queda fuera de la instalación.
static func get_room_at(point: Vector3) -> StringName:
	if point.y < -0.5:
		return &""
	for room: StringName in ROOMS:
		if (ROOMS[room]["rect"] as Rect2).has_point(Vector2(point.x, point.z)):
			return room if point.y <= get_height(room) else &""
	return &""


static func get_height(room_id: StringName) -> float:
	return ROOMS[room_id].get("height", WALL_HEIGHT)


## Centro libre de la sala, a ras de suelo.
static func get_room_center(room_id: StringName) -> Vector3:
	var center: Vector2 = ROOMS[room_id].get("stand", (ROOMS[room_id]["rect"] as Rect2).get_center())
	return Vector3(center.x, 0, center.y)


## Permite usar la instalación sin escenas (pruebas de lógica, servidor).
static func register_all_doors() -> void:
	for door: StringName in DOORS:
		FacilityManager.register_door(door, DOORS[door])
