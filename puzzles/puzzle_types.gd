class_name PuzzleTypes
extends RefCounted
## Tipos de componente y acceso a sus datos configurables.

const SWITCH := &"switch"
const FUSE := &"fuse"
const SENSOR := &"sensor"
const VALVE := &"valve"
const RELAY := &"relay"
const AND := &"and"
const OR := &"or"
const NOT := &"not"
const XOR := &"xor"
const TIMER := &"timer"
## Se activa si sus entradas se encienden en el orden en que se conectaron.
const SEQUENCER := &"sequencer"
## Se activa con exactamente dos entradas activas.
const BALANCE := &"balance"
## Une fuentes: al mover una, se mueven también las demás del mismo engranaje.
const GEAR := &"gear"
## Rueda de símbolos: activa mientras `value` coincide con `code`.
const DIAL := &"dial"
## Placa de suelo: activa mientras tiene peso encima.
const PLATE := &"plate"
## Receptor de luz: activo mientras le llega el haz.
const BEAM := &"beam"

const SOURCES: Array[StringName] = [SWITCH, FUSE, SENSOR, VALVE, DIAL, PLATE, BEAM]
## Fuentes que solo cambia el mundo físico: ni se accionan a mano ni se instalan desde un panel.
const PHYSICAL: Array[StringName] = [PLATE, BEAM]
## Fuentes que admite un engranaje.
const GEARED: Array[StringName] = [SWITCH, VALVE]
const ALL: Array[StringName] = [SWITCH, FUSE, SENSOR, VALVE, RELAY, AND, OR, NOT, XOR, TIMER,
		SEQUENCER, BALANCE, GEAR, DIAL, PLATE, BEAM]
const BUILDABLE: Array[StringName] = [SWITCH, FUSE, SENSOR, VALVE, RELAY, AND, OR, NOT, XOR, TIMER,
		SEQUENCER, BALANCE, GEAR, DIAL]
const DEFAULT_TIMER_SECONDS := 5.0
const SYMBOLS: Array[String] = ["Espiral", "Ojo", "Garra", "Luna", "Colmena", "Raíz"]
const DEFAULT_DIAL_CODE := 3

const _DATA_PATH := "res://resources/puzzle_components/%s.tres"

static var _cache: Dictionary[StringName, PuzzleComponentData] = {}


static func is_source(type: StringName) -> bool:
	return type in SOURCES


## Devuelve null si el tipo no existe.
static func get_data(type: StringName) -> PuzzleComponentData:
	if not type in ALL:
		return null
	if not _cache.has(type):
		_cache[type] = load(_DATA_PATH % type) as PuzzleComponentData
	return _cache[type]
