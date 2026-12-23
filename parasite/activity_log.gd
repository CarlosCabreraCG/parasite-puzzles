class_name ParasiteActivityLog
extends RefCounted
## Indicios de lo que hizo el cuerpo mientras el científico dormía. Persistente y acotado.

const KEY := &"activity_log"
const MAX_ENTRIES := 20

const NAMES: Dictionary[StringName, String] = {
	Ids.ROOM_LAB: "el laboratorio",
	Ids.ROOM_CORRIDOR: "el pasillo",
	Ids.ROOM_STORAGE: "el almacén",
	Ids.ROOM_ELECTRICAL: "la sala eléctrica",
	Ids.ROOM_SECURITY: "la sala de seguridad",
	Ids.ROOM_DECON: "la sala de descontaminación",
	Ids.ROOM_ISOLATION: "la cámara de aislamiento",
	Ids.ROOM_TEST: "la cámara de ensayos",
	Ids.ROOM_SPECIMENS: "el bioarchivo",
	Ids.ROOM_ARCHIVE: "el archivo",
	Ids.ROOM_COOLING: "la sala de refrigeración",
	Ids.ROOM_TUNNEL: "el túnel de servicio",
	Ids.ROOM_CORE: "el núcleo",
	Ids.ROOM_BREAK: "la sala de descanso",
	Ids.DOOR_LAB: "la puerta del laboratorio",
	Ids.DOOR_STORAGE: "la puerta del almacén",
	Ids.DOOR_ELECTRICAL: "la puerta de la sala eléctrica",
	Ids.DOOR_SECURITY: "la puerta de seguridad",
	Ids.DOOR_DECON: "la puerta de descontaminación",
	Ids.DOOR_ISOLATION: "la puerta de aislamiento",
	Ids.DOOR_TEST: "la puerta de la cámara de ensayos",
	Ids.DOOR_SPECIMENS: "la puerta del bioarchivo",
	Ids.DOOR_ARCHIVE: "la puerta del archivo",
	Ids.DOOR_ARCHIVE_BACK: "la puerta trasera del archivo",
	Ids.DOOR_COOLING: "la puerta de refrigeración",
	Ids.DOOR_TUNNEL: "la puerta del túnel",
	Ids.DOOR_CORE: "la puerta del núcleo",
	Ids.DOOR_BREAK: "la puerta de la sala de descanso",
	Ids.DOOR_BREAK_BACK: "la puerta trasera de la sala de descanso",
}


## `text` puede contener {place}, que se sustituye por el nombre legible de `target`.
static func add(kind: StringName, target: StringName, text: String) -> void:
	var entries := get_entries()
	entries.append({
		"kind": kind,
		"target": target,
		"text": text.replace("{place}", NAMES.get(target, "algo que no reconoces")),
	})
	if entries.size() > MAX_ENTRIES:
		entries = entries.slice(entries.size() - MAX_ENTRIES)
	GameState.set_value(GameState.PARASITE, KEY, entries)


static func get_entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	result.assign(GameState.get_value(GameState.PARASITE, KEY, []))
	return result


static func clear() -> void:
	GameState.set_value(GameState.PARASITE, KEY, [])
