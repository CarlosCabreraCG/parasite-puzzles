class_name PuzzleSolver
extends RefCounted
## Busca qué fuentes mover, y en qué orden, para activar un mecanismo desde su estado actual. Garantiza
## que ninguna construcción sea imposible. Los temporizadores se consideran vencidos tras cada paso.

const _COUNT_BITS := 3


static func is_solvable(mechanism: Dictionary) -> bool:
	if _depends_on_path(mechanism):
		return find_steps(mechanism) != null
	return not PuzzleEvaluator.find_solution(mechanism).is_empty()


## Fuentes que hay que accionar, en orden (Array[StringName]). null si no hay solución; vacío si ya
## está resuelto. Es la solución con menos pasos.
static func find_steps(mechanism: Dictionary) -> Variant:
	var none: Array[StringName] = []
	var work := mechanism.duplicate(true)
	PuzzleEvaluator.settle(work)
	var graph := _Graph.new(work)
	if graph.sources.is_empty() or graph.output < 0:
		return null
	var bits := graph.read_bits(work)
	var start := graph.settle(bits, bits, graph.read_counts(work))
	if graph.is_solved(start):
		return none
	# Cada entrada: [estado, índice de la anterior, fuente movida].
	var queue: Array = [[start, -1, -1]]
	var seen := {start: true}
	var index := 0
	while index < queue.size():
		var state: Vector2i = queue[index][0]
		for i in graph.sources.size():
			var next := graph.settle(state.x ^ graph.moves[i], state.x, state.y)
			if seen.has(next):
				continue
			seen[next] = true
			queue.append([next, index, i])
			if graph.is_solved(next):
				return _trace(queue, graph)
		index += 1
	return null


static func _trace(queue: Array, graph: _Graph) -> Array[StringName]:
	var steps: Array[StringName] = []
	var index := queue.size() - 1
	while queue[index][1] >= 0:
		steps.push_front(graph.ids[graph.sources[queue[index][2]]])
		index = queue[index][1]
	return steps


static func _depends_on_path(mechanism: Dictionary) -> bool:
	for id: StringName in PuzzleEvaluator.get_relevant(mechanism):
		if mechanism["components"][id]["type"] in [PuzzleTypes.SEQUENCER, PuzzleTypes.GEAR]:
			return true
	return false


## Mecanismo compilado a enteros: la búsqueda evalúa miles de estados. Un estado es
## (componentes activos, pasos aceptados por cada secuenciador).
class _Graph:
	var ids: Array[StringName] = []
	## Índices de las fuentes que influyen en la salida y, para cada una, los bits que cambia.
	var sources: Array[int] = []
	var moves: Array[int] = []
	var output := -1

	var _types: Array[StringName] = []
	var _inputs: Array[PackedInt32Array] = []
	var _masks: Array[int] = []
	var _sequencers: Array[int] = []

	func _init(mechanism: Dictionary) -> void:
		var inputs := PuzzleEvaluator.get_inputs(mechanism)
		var relevant := PuzzleEvaluator.get_relevant(mechanism)
		for id in PuzzleEvaluator.get_order(mechanism):
			if not relevant.has(id):
				continue
			var from := PackedInt32Array()
			var mask := 0
			for input: StringName in inputs[id]:
				from.append(ids.find(input))
				mask |= 1 << ids.find(input)
			var type: StringName = mechanism["components"][id]["type"]
			if PuzzleTypes.is_source(type):
				sources.append(ids.size())
			elif type == PuzzleTypes.SEQUENCER:
				_sequencers.append(ids.size())
			ids.append(id)
			_types.append(type)
			_inputs.append(from)
			_masks.append(mask)
		output = ids.find(mechanism["output"])
		for source in sources:
			var move := 1 << source
			for other in PuzzleEvaluator.get_coupled(mechanism, ids[source]):
				move |= 1 << ids.find(other)
			moves.append(move)

	func read_bits(mechanism: Dictionary) -> int:
		var bits := 0
		for i in ids.size():
			bits |= int(mechanism["components"][ids[i]]["active"]) << i
		return bits

	func read_counts(mechanism: Dictionary) -> int:
		var counts := 0
		for slot in _sequencers.size():
			var done: Array = mechanism["components"][ids[_sequencers[slot]]]["done"]
			counts |= done.size() << (slot * PuzzleSolver._COUNT_BITS)
		return counts

	func is_solved(state: Vector2i) -> bool:
		return (state.x >> output) & 1 == 1

	func settle(bits: int, before: int, counts: int) -> Vector2i:
		var slot := 0
		for i in ids.size():
			if PuzzleTypes.is_source(_types[i]):
				continue
			var active := false
			if _types[i] == PuzzleTypes.SEQUENCER:
				var shift := slot * PuzzleSolver._COUNT_BITS
				var done := _advance(i, bits, before, (counts >> shift) & 7)
				counts = (counts & ~(7 << shift)) | (done << shift)
				active = done > 0 and done == _inputs[i].size()
				slot += 1
			else:
				var on := bits & _masks[i]
				var count := 0
				while on:
					on &= on - 1
					count += 1
				active = PuzzleEvaluator.evaluate_type(_types[i], count, _inputs[i].size())
			bits = (bits | (1 << i)) if active else (bits & ~(1 << i))
		return Vector2i(bits, counts)

	## Igual que PuzzleEvaluator._advance_sequence.
	func _advance(index: int, bits: int, before: int, done: int) -> int:
		var inputs := _inputs[index]
		for k in done:
			if not bits & (1 << inputs[k]):
				done = k
				break
		for k in inputs.size():
			var bit := 1 << inputs[k]
			if bits & bit and not before & bit:
				if k != done:
					return 0
				done += 1
		return done
