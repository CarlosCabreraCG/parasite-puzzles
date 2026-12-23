class_name CircuitPuzzle
extends RefCounted
## Encender los nodos 0..n-1 en orden. Un error apaga todo y bloquea el circuito unos segundos.

enum Result { IGNORED, CORRECT, WRONG, SOLVED }

const NODE_COUNT := 5
const PENALTY_SECONDS := 4.0

var lit := 0
var penalty := 0.0


func activate(node: int) -> Result:
	if is_solved() or penalty > 0.0 or node < lit or node >= NODE_COUNT:
		return Result.IGNORED
	if node != lit:
		lit = 0
		penalty = PENALTY_SECONDS
		return Result.WRONG
	lit += 1
	return Result.SOLVED if is_solved() else Result.CORRECT


func advance(delta: float) -> void:
	penalty = maxf(penalty - delta, 0.0)


func is_lit(node: int) -> bool:
	return node >= 0 and node < lit


func is_solved() -> bool:
	return lit >= NODE_COUNT


func to_dict() -> Dictionary:
	return {"lit": lit, "penalty": penalty}


func from_dict(data: Dictionary) -> void:
	lit = clampi(data.get("lit", 0), 0, NODE_COUNT)
	penalty = clampf(data.get("penalty", 0.0), 0.0, PENALTY_SECONDS)
