class_name MemoryPuzzle
extends RefCounted
## Cruzar, recuerdo a recuerdo, la puerta que dice la verdad. Mentirse hace olvidar el último recuerdo.
## Los hechos se consultan al elegir: el mundo físico puede cambiar durante el sueño.

enum Result { IGNORED, CORRECT, WRONG, SOLVED }

const PENALTY_SECONDS := 4.0
const FACT_DECON_OPEN := &"decon_open"

## `answer` es fija; `answer_if` elige entre `answers` [verdadero, falso] según un hecho.
const MEMORIES: Array[Dictionary] = [
	{
		"question": "¿Cómo llegó el organismo hasta ti?",
		"doors": ["Nació en este laboratorio", "Lo subieron del fondo del mar", "Cayó con un meteorito"],
		"answer": 2,
	},
	{
		"question": "¿Cómo está la puerta de descontaminación?",
		"doors": ["Abierta", "Cerrada", "Nunca existió"],
		"answer_if": FACT_DECON_OPEN,
		"answers": [0, 1],
	},
	{
		"question": "¿Quién mueve ahora tus manos?",
		"doors": ["Yo", "El parásito", "Nadie"],
		"answer": 1,
	},
]

var step := 0
var penalty := 0.0


func choose(door: int, facts: Dictionary) -> Result:
	if is_solved() or penalty > 0.0 or door < 0 or door >= get_doors().size():
		return Result.IGNORED
	if door != get_answer(facts):
		step = maxi(step - 1, 0)
		penalty = PENALTY_SECONDS
		return Result.WRONG
	step += 1
	return Result.SOLVED if is_solved() else Result.CORRECT


func advance(delta: float) -> void:
	penalty = maxf(penalty - delta, 0.0)


func is_solved() -> bool:
	return step >= MEMORIES.size()


func get_question() -> String:
	return "" if is_solved() else MEMORIES[step]["question"]


func get_doors() -> Array:
	return [] if is_solved() else MEMORIES[step]["doors"]


func get_answer(facts: Dictionary) -> int:
	if is_solved():
		return -1
	var memory := MEMORIES[step]
	if memory.has("answer_if"):
		return memory["answers"][0 if facts.get(memory["answer_if"], false) else 1]
	return memory["answer"]


func to_dict() -> Dictionary:
	return {"step": step, "penalty": penalty}


func from_dict(data: Dictionary) -> void:
	step = clampi(data.get("step", 0), 0, MEMORIES.size())
	penalty = clampf(data.get("penalty", 0.0), 0.0, PENALTY_SECONDS)
