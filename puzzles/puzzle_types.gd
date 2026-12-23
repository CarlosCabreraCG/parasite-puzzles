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

const SOURCES: Array[StringName] = [SWITCH, FUSE, SENSOR, VALVE]
const ALL: Array[StringName] = [SWITCH, FUSE, SENSOR, VALVE, RELAY, AND, OR, NOT, XOR, TIMER]
const DEFAULT_TIMER_SECONDS := 5.0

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
