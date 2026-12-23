class_name PuzzleDefinition
extends RefCounted
## Convierte una definición en el diccionario de mecanismo que se guarda en GameState.

const _MIN_TIMER_SECONDS := 0.1


## Devuelve {} si la estructura no es interpretable.
static func normalize(definition: Dictionary) -> Dictionary:
	var source: Variant = definition.get("components")
	var source_connections: Variant = definition.get("connections", [])
	if not source is Dictionary or not source_connections is Array:
		return {}
	var components := {}
	for component_id: Variant in source:
		var config: Variant = source[component_id]
		if not config is Dictionary or not config.has("type"):
			return {}
		components[StringName(component_id)] = create_component(config)
	var connections: Array = []
	for connection: Variant in source_connections:
		if not connection is Array or connection.size() != 2:
			return {}
		connections.append([StringName(connection[0]), StringName(connection[1])])
	return {
		"components": components,
		"connections": connections,
		"output": StringName(definition.get("output", "")),
		"allowed_types": _to_names(definition.get("allowed_types", PuzzleTypes.ALL)),
		"max_components": int(definition.get("max_components", PuzzleValidator.DEFAULT_MAX_COMPONENTS)),
		"locked_components": _to_names(definition.get("locked_components", [])),
		"base_difficulty": clampi(int(definition.get("base_difficulty", 0)), 0, 5),
	}


## Conserva las claves adicionales de config, como `label`.
static func create_component(config: Dictionary) -> Dictionary:
	var component := config.duplicate(true)
	component["type"] = StringName(config["type"])
	component["active"] = bool(config.get("active", false))
	if component["type"] == PuzzleTypes.TIMER:
		component["duration"] = maxf(float(config.get("duration", PuzzleTypes.DEFAULT_TIMER_SECONDS)),
				_MIN_TIMER_SECONDS)
		component["elapsed"] = float(config.get("elapsed", 0.0))
	elif component["type"] == PuzzleTypes.DIAL:
		var count := PuzzleTypes.SYMBOLS.size()
		component["value"] = posmod(int(config.get("value", 0)), count)
		component["code"] = posmod(int(config.get("code", PuzzleTypes.DEFAULT_DIAL_CODE)), count)
		component["active"] = component["value"] == component["code"]
	elif component["type"] == PuzzleTypes.SEQUENCER:
		component["done"] = _to_names(config.get("done", []))
		component["held"] = _to_names(config.get("held", []))
	return component


static func _to_names(values: Array) -> Array:
	var result: Array = []
	for value: Variant in values:
		result.append(StringName(value))
	return result
