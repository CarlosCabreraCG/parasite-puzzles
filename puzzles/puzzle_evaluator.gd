class_name PuzzleEvaluator
extends RefCounted
## Lógica pura del grafo. Opera sobre el diccionario de un mecanismo, sin nodos ni estado global.

const _EPSILON := 0.000001


## component_id -> componentes conectados a su entrada.
static func get_inputs(mechanism: Dictionary) -> Dictionary:
	var result := {}
	for id: StringName in mechanism["components"]:
		result[id] = []
	for connection: Array in mechanism["connections"]:
		if result.has(connection[0]) and result.has(connection[1]):
			result[connection[1]].append(connection[0])
	return result


## Orden topológico. Los componentes que dependen de un ciclo no aparecen.
static func get_order(mechanism: Dictionary) -> Array[StringName]:
	var inputs := get_inputs(mechanism)
	var pending := {}
	var outputs := {}
	var order: Array[StringName] = []
	for id: StringName in inputs:
		outputs[id] = []
	for id: StringName in inputs:
		pending[id] = inputs[id].size()
		if pending[id] == 0:
			order.append(id)
		for from: StringName in inputs[id]:
			outputs[from].append(id)
	var index := 0
	while index < order.size():
		for to: StringName in outputs[order[index]]:
			pending[to] -= 1
			if pending[to] == 0:
				order.append(to)
		index += 1
	return order


## Sin entradas, todo componente que no sea fuente da falso. El temporizador se trata como relé.
static func evaluate_type(type: StringName, active_inputs: int, total_inputs: int) -> bool:
	if total_inputs == 0:
		return false
	match type:
		PuzzleTypes.AND:
			return active_inputs == total_inputs
		PuzzleTypes.OR, PuzzleTypes.RELAY, PuzzleTypes.TIMER:
			return active_inputs > 0
		PuzzleTypes.NOT:
			return active_inputs == 0
		PuzzleTypes.XOR:
			return active_inputs == 1
	return false


## Propaga las señales y actualiza `active` en todos los componentes, sin avanzar el tiempo.
static func settle(mechanism: Dictionary) -> void:
	_settle(mechanism, get_order(mechanism), get_inputs(mechanism))


static func get_output(mechanism: Dictionary) -> bool:
	return mechanism["components"].get(mechanism["output"], {}).get("active", false)


static func has_counting_timer(mechanism: Dictionary) -> bool:
	return not _counting_timers(mechanism, get_inputs(mechanism)).is_empty()


## Avanza los temporizadores de un mecanismo ya propagado. Devuelve true si alguno terminó.
static func advance(mechanism: Dictionary, delta: float) -> bool:
	var inputs := get_inputs(mechanism)
	var order := get_order(mechanism)
	var finished := false
	var left := delta
	# Se avanza hasta cada vencimiento para que los temporizadores en cadena no pierdan tiempo.
	while left > 0.0:
		var timers := _counting_timers(mechanism, inputs)
		if timers.is_empty():
			break
		var step := left
		for timer in timers:
			step = minf(step, timer["duration"] - timer["elapsed"])
		var expired := false
		for timer in timers:
			timer["elapsed"] += step
			if timer["elapsed"] >= timer["duration"] - _EPSILON:
				timer["elapsed"] = timer["duration"]
				expired = true
		if expired:
			finished = true
			_settle(mechanism, order, inputs)
		left -= step
	return finished


## Combinación de fuentes que mantiene activa la salida, o {} si no existe ninguna.
## Los temporizadores se consideran vencidos: un pulso transitorio no cuenta como solución.
static func find_solution(mechanism: Dictionary) -> Dictionary:
	var inputs := get_inputs(mechanism)
	var relevant := get_relevant(mechanism)
	var sources: Array[StringName] = []
	var gates: Array[StringName] = []
	for id in get_order(mechanism):
		if not relevant.has(id):
			continue
		if PuzzleTypes.is_source(mechanism["components"][id]["type"]):
			sources.append(id)
		else:
			gates.append(id)
	if sources.is_empty():
		return {}
	var values := {}
	for combination in 1 << sources.size():
		for i in sources.size():
			values[sources[i]] = (combination >> i) & 1 == 1
		for id in gates:
			var active := 0
			for from: StringName in inputs[id]:
				active += int(values.get(from, false))
			values[id] = evaluate_type(mechanism["components"][id]["type"], active, inputs[id].size())
		if values.get(mechanism["output"], false):
			var solution := {}
			for id in sources:
				solution[id] = values[id]
			return solution
	return {}


## Componentes conectados a la salida, directa o indirectamente (incluida ella): id -> true.
static func get_relevant(mechanism: Dictionary) -> Dictionary:
	var inputs := get_inputs(mechanism)
	var result := {}
	var stack: Array = [mechanism["output"]]
	while not stack.is_empty():
		var id: StringName = stack.pop_back()
		if result.has(id) or not inputs.has(id):
			continue
		result[id] = true
		stack.append_array(inputs[id])
	return result


## Un punto por componente que influye en la salida, otro si es NOT, XOR o temporizador,
## y uno por nivel de profundidad. Añadir piezas o conexiones nunca lo reduce.
static func get_complexity(mechanism: Dictionary) -> int:
	var inputs := get_inputs(mechanism)
	var relevant := get_relevant(mechanism)
	var depth := {}
	var points := 0
	for id in get_order(mechanism):
		depth[id] = 0
		for from: StringName in inputs[id]:
			depth[id] = maxi(depth[id], depth[from] + 1)
		if relevant.has(id):
			var type: StringName = mechanism["components"][id]["type"]
			points += 2 if type in [PuzzleTypes.NOT, PuzzleTypes.XOR, PuzzleTypes.TIMER] else 1
	return points + int(depth.get(mechanism["output"], 0))


static func _settle(mechanism: Dictionary, order: Array[StringName], inputs: Dictionary) -> void:
	var components: Dictionary = mechanism["components"]
	for id in order:
		var component: Dictionary = components[id]
		var type: StringName = component["type"]
		if PuzzleTypes.is_source(type):
			continue
		var result := evaluate_type(type, _count_active(components, inputs[id]), inputs[id].size())
		if type == PuzzleTypes.TIMER:
			if not result:
				component["elapsed"] = 0.0
			result = result and component["elapsed"] >= component["duration"]
		component["active"] = result


static func _counting_timers(mechanism: Dictionary, inputs: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var components: Dictionary = mechanism["components"]
	for id: StringName in components:
		var component: Dictionary = components[id]
		if component["type"] == PuzzleTypes.TIMER and not component["active"] \
				and _count_active(components, inputs[id]) > 0:
			result.append(component)
	return result


static func _count_active(components: Dictionary, ids: Array) -> int:
	var count := 0
	for id: StringName in ids:
		count += int(components[id]["active"])
	return count
