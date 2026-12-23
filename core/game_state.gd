extends Node
## Única fuente de verdad del estado persistente: sección -> id estable -> valor.

signal value_changed(section: StringName, id: StringName, value: Variant)

const CONSCIOUSNESS := &"consciousness"
const DOORS := &"doors"
const MECHANISMS := &"mechanisms"
const OBJECTS := &"objects"
const INVENTORY := &"inventory"
const PARASITE := &"parasite"
const DREAM := &"dream"
const SECTORS := &"sectors"
const OBJECTIVES := &"objectives"
const FLAGS := &"flags"

const SECTIONS: Array[StringName] = [
	CONSCIOUSNESS, DOORS, MECHANISMS, OBJECTS, INVENTORY,
	PARASITE, DREAM, SECTORS, OBJECTIVES, FLAGS,
]

## En el cliente de una partida online: set_value no hace nada y el estado llega con apply_remote.
var read_only := false

var _data: Dictionary = _empty()


func has_value(section: StringName, id: StringName) -> bool:
	return _data.has(section) and _data[section].has(id)


## Los contenedores se devuelven como copia: para modificarlos hay que usar set_value.
func get_value(section: StringName, id: StringName, default: Variant = null) -> Variant:
	if not has_value(section, id):
		return default
	return _copy(_data[section][id])


func set_value(section: StringName, id: StringName, value: Variant) -> void:
	if not read_only:
		_write(section, id, value)


## Cambio ya decidido por el anfitrión.
func apply_remote(section: StringName, id: StringName, value: Variant) -> void:
	_write(section, id, value)


func _write(section: StringName, id: StringName, value: Variant) -> void:
	if not _data.has(section):
		push_error("GameState: sección desconocida '%s'" % section)
		return
	if has_value(section, id):
		var current: Variant = _data[section][id]
		if typeof(current) == typeof(value) and current == value:
			return
	_data[section][id] = _copy(value)
	value_changed.emit(section, id, _copy(value))


func get_section(section: StringName) -> Dictionary:
	return _data.get(section, {}).duplicate(true)


func reset() -> void:
	_data = _empty()
	EventBus.state_restored.emit()


func to_dict() -> Dictionary:
	return _data.duplicate(true)


## Sustituye todo el estado. Los sistemas deben refrescarse al recibir EventBus.state_restored.
func from_dict(data: Dictionary) -> void:
	var restored := _empty()
	for section in SECTIONS:
		var saved: Variant = data.get(section, {})
		if saved is Dictionary:
			restored[section] = (saved as Dictionary).duplicate(true)
	_data = restored
	EventBus.state_restored.emit()


func _empty() -> Dictionary:
	var result := {}
	for section in SECTIONS:
		result[section] = {}
	return result


func _copy(value: Variant) -> Variant:
	if value is Dictionary or value is Array:
		return value.duplicate(true)
	return value
