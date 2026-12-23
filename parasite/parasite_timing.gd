class_name ParasiteTiming
extends RefCounted
## Equilibrio de la IA: todos los tiempos en segundos. Ajustar aquí.

## Índice = dificultad (0-5).
const WORK_SECONDS: Array[float] = [5.0, 12.0, 22.0, 38.0, 60.0, 90.0]
## Se aplica si la dificultad supera lo que el parásito comprende.
const BEYOND_ABILITY_FACTOR := 1.5
## Se aplica si ya resolvió esa dificultad en ese mismo objetivo.
const SOLVED_BEFORE_FACTOR := 0.5
const MOVE_SECONDS := 6.0
## Fracción del trabajo hecho que sobrevive a una interrupción. Los desplazamientos se pierden.
const RETAINED_WORK := 0.5
## Un trabajo retomado nunca empieza por encima de esta fracción de su duración.
const MAX_RESUME := 0.9
## Espera antes del reintento n: n * RETRY_SECONDS. Tras MAX_RETRIES se rinde hasta que algo cambie.
const RETRY_SECONDS := 6.0
const MAX_RETRIES := 3
## Trabajos completados en una misma puerta sin lograr cruzarla antes de contarlo como fallo.
const MAX_WORKS_PER_DOOR := 3


static func get_work_duration(difficulty: int, max_difficulty: int, solved_before: bool) -> float:
	var level := clampi(difficulty, 0, WORK_SECONDS.size() - 1)
	var seconds := WORK_SECONDS[level]
	if level > max_difficulty:
		seconds *= BEYOND_ABILITY_FACTOR
	if solved_before:
		seconds *= SOLVED_BEFORE_FACTOR
	return seconds
