extends TestCase
## Reglas puras de los puzles y del duelo.


func test_circuit_solved_and_failed() -> void:
	var puzzle := CircuitPuzzle.new()
	check_eq(puzzle.activate(0), CircuitPuzzle.Result.CORRECT, "primero")
	check_eq(puzzle.activate(0), CircuitPuzzle.Result.IGNORED, "repetido")
	check_eq(puzzle.activate(3), CircuitPuzzle.Result.WRONG, "desorden")
	check_eq(puzzle.lit, 0, "se apaga")
	check_eq(puzzle.activate(0), CircuitPuzzle.Result.IGNORED, "bloqueado")
	puzzle.advance(CircuitPuzzle.PENALTY_SECONDS)
	for node in CircuitPuzzle.NODE_COUNT - 1:
		check_eq(puzzle.activate(node), CircuitPuzzle.Result.CORRECT, "nodo %d" % node)
	check_eq(puzzle.activate(4), CircuitPuzzle.Result.SOLVED, "resuelto")
	check_eq(puzzle.activate(9), CircuitPuzzle.Result.IGNORED, "fuera de rango")


func test_memory_depends_on_physical_fact() -> void:
	for open: bool in [true, false]:
		var facts := {MemoryPuzzle.FACT_DECON_OPEN: open}
		var puzzle := MemoryPuzzle.new()
		check_eq(puzzle.choose(2, facts), MemoryPuzzle.Result.CORRECT, "origen")
		check_eq(puzzle.choose(1 if open else 0, facts), MemoryPuzzle.Result.WRONG, "mentira")
		check_eq(puzzle.step, 0, "olvida un recuerdo")
		check_eq(puzzle.choose(2, facts), MemoryPuzzle.Result.IGNORED, "bloqueado")
		puzzle.advance(MemoryPuzzle.PENALTY_SECONDS)
		check_eq(puzzle.choose(2, facts), MemoryPuzzle.Result.CORRECT, "origen otra vez")
		check_eq(puzzle.choose(0 if open else 1, facts), MemoryPuzzle.Result.CORRECT, "verdad")
		check_eq(puzzle.choose(1, facts), MemoryPuzzle.Result.SOLVED, "resuelto")
		check_eq(puzzle.choose(1, facts), MemoryPuzzle.Result.IGNORED, "terminado")


## Avanza hasta el estado pedido; el jugador esquiva de lado a 5 m/s.
func _dodge_until(duel: DuelLogic, target: DuelLogic.State, player: Vector3) -> Vector3:
	for i in 1200:
		if duel.state == target:
			break
		if duel.state in [DuelLogic.State.WARN, DuelLogic.State.LUNGE]:
			player += duel.lunge_direction.cross(Vector3.UP) * 5.0 / 60.0
		duel.advance(1.0 / 60.0, player)
	return player


func test_duel_full_cycle() -> void:
	var duel := DuelLogic.new()
	var hits := [0]
	duel.player_hit.connect(func() -> void: hits[0] += 1)
	check(not duel.damage(), "invulnerable al acechar")
	for remaining: int in [2, 1, 0]:
		_dodge_until(duel, DuelLogic.State.EXPOSED, Vector3(0, 0, 6))
		check_eq(duel.state, DuelLogic.State.EXPOSED, "expuesta")
		check(duel.damage(), "impacto")
		check_eq(duel.health, remaining, "vida")
		check(not duel.damage(), "un impacto por exposición")
	check(duel.is_destroyed(), "destruida")
	check_eq(hits[0], 0, "se esquiva a 5 m/s")


func test_duel_hits_still_player_and_recovers() -> void:
	var duel := DuelLogic.new()
	var hits := [0]
	duel.player_hit.connect(func() -> void: hits[0] += 1)
	for i in 600:
		duel.advance(1.0 / 60.0, Vector3(0, 0, 6))
		if hits[0] > 0:
			break
	check_eq(hits[0], 1, "alcanzado")
	check_eq(duel.state, DuelLogic.State.STALK, "vuelve a acechar")
	check_eq(duel.health, DuelLogic.MAX_HEALTH, "sin heridas")


func test_duel_exposure_expires_and_wounds_persist() -> void:
	var duel := DuelLogic.new()
	var player := _dodge_until(duel, DuelLogic.State.EXPOSED, Vector3(0, 0, 6))
	duel.advance(3.1, player)
	check_eq(duel.state, DuelLogic.State.STALK, "se repliega")
	_dodge_until(duel, DuelLogic.State.EXPOSED, player)
	duel.damage()
	var loaded := DuelLogic.new()
	loaded.from_dict(duel.to_dict())
	check_eq(loaded.health, 2, "heridas guardadas")
	check_eq(loaded.state, DuelLogic.State.STALK, "acecha al cargar")
