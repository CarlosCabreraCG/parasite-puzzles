class_name PuzzleValidator
extends RefCounted
## Reglas de construcción. validate() devuelve el motivo del rechazo, o "" si el mecanismo es válido.

## La búsqueda de solución prueba 2^n combinaciones.
const MAX_SOURCES := 8
const DEFAULT_MAX_COMPONENTS := 12


static func validate(mechanism: Dictionary) -> String:
	var error := _validate_components(mechanism)
	if error.is_empty():
		error = _validate_connections(mechanism)
	if error.is_empty() and has_cycle(mechanism):
		error = "La conexión formaría un ciclo."
	if error.is_empty() and not is_solvable(mechanism):
		error = "El mecanismo quedaría sin ninguna forma de activarse."
	return error


static func has_cycle(mechanism: Dictionary) -> bool:
	return PuzzleEvaluator.get_order(mechanism).size() < mechanism["components"].size()


static func is_solvable(mechanism: Dictionary) -> bool:
	return PuzzleSolver.is_solvable(mechanism)


static func _validate_components(mechanism: Dictionary) -> String:
	var components: Dictionary = mechanism["components"]
	if components.size() > mechanism["max_components"]:
		return "No caben más componentes."
	var sources := 0
	for id: StringName in components:
		var type: StringName = components[id]["type"]
		if PuzzleTypes.get_data(type) == null:
			return "Tipo de componente desconocido: %s." % type
		sources += int(PuzzleTypes.is_source(type))
	if sources > MAX_SOURCES:
		return "El mecanismo no admite más de %d entradas." % MAX_SOURCES
	if not components.has(mechanism["output"]):
		return "El mecanismo no tiene salida."
	for id: StringName in mechanism["locked_components"]:
		if not components.has(id):
			return "Falta el componente fijo %s." % id
	return ""


static func _validate_connections(mechanism: Dictionary) -> String:
	var components: Dictionary = mechanism["components"]
	var inputs := {}
	var outputs := {}
	var seen := {}
	for connection: Array in mechanism["connections"]:
		var from: StringName = connection[0]
		var to: StringName = connection[1]
		if not components.has(from) or not components.has(to):
			return "La conexión usa un componente inexistente."
		if seen.has(connection):
			return "Esos componentes ya están conectados."
		if components[to]["type"] == PuzzleTypes.GEAR \
				and not components[from]["type"] in PuzzleTypes.GEARED:
			return "Un engranaje solo mueve interruptores y válvulas."
		seen[connection] = true
		outputs[from] = outputs.get(from, 0) + 1
		inputs[to] = inputs.get(to, 0) + 1
	for id: StringName in components:
		var data := PuzzleTypes.get_data(components[id]["type"])
		if inputs.get(id, 0) > data.max_inputs:
			return "%s: no admite más entradas." % data.display_name
		if outputs.get(id, 0) > data.max_outputs:
			return "%s: no admite más salidas." % data.display_name
	return ""
