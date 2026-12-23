class_name DreamPursuit
extends RefCounted
## Persecución abstracta del parásito al falso científico. Sin escena ni reloj propio.
## Dura exactamente `seconds` (más los retrasos), sea cual sea el tamaño de los pasos.

## Tramos de progreso en los que el falso científico se desconcentra y el parásito recorta deprisa.
const DISTRACTIONS: Array[Vector2] = [Vector2(0.25, 0.35), Vector2(0.55, 0.65), Vector2(0.8, 0.9)]
const DISTRACTION_BOOST := 2.5

var seconds := 0.0
var elapsed := 0.0
var stall := 0.0

## Vértices (fracción de tiempo, progreso). Los segmentos impares son desconcentraciones.
var _curve: Array[Vector2] = []


func _init() -> void:
	_curve.append(Vector2.ZERO)
	for window in DISTRACTIONS:
		_append_segment(window.x, 1.0)
		_append_segment(window.y, DISTRACTION_BOOST)
	_append_segment(1.0, 1.0)
	var total := _curve[-1].x
	for i in _curve.size():
		_curve[i] = Vector2(_curve[i].x / total, _curve[i].y)


func start(duration: float) -> void:
	seconds = maxf(duration, 0.0)
	elapsed = 0.0
	stall = 0.0


func stop() -> void:
	start(0.0)


func is_running() -> bool:
	return seconds > 0.0 and elapsed < seconds


func delay(extra: float) -> void:
	if is_running():
		stall += maxf(extra, 0.0)


## Devuelve true solo en el paso en que el parásito alcanza al falso científico.
func advance(delta: float) -> bool:
	if not is_running() or delta <= 0.0:
		return false
	var held := minf(stall, delta)
	stall -= held
	elapsed = minf(elapsed + delta - held, seconds)
	return elapsed >= seconds


## Captura anticipada: agota el tiempo.
func finish() -> void:
	elapsed = seconds


## Fracción de tiempo consumida, sin la curva de progreso.
func get_time_fraction() -> float:
	return elapsed / seconds if seconds > 0.0 else 0.0


func get_progress() -> float:
	if seconds <= 0.0:
		return 0.0
	if elapsed >= seconds:
		return 1.0
	var time := elapsed / seconds
	var i := _segment(time)
	return clampf(remap(time, _curve[i].x, _curve[i + 1].x, _curve[i].y, _curve[i + 1].y), 0.0, 1.0)


func is_distracted() -> bool:
	return is_running() and stall <= 0.0 and _segment(elapsed / seconds) % 2 == 1


func to_dict() -> Dictionary:
	return {"seconds": seconds, "elapsed": elapsed, "stall": stall}


func from_dict(data: Dictionary) -> void:
	seconds = maxf(data.get("seconds", 0.0), 0.0)
	elapsed = clampf(data.get("elapsed", 0.0), 0.0, seconds)
	stall = maxf(data.get("stall", 0.0), 0.0)


func _append_segment(progress: float, speed: float) -> void:
	var last := _curve[-1]
	_curve.append(Vector2(last.x + (progress - last.y) / speed, progress))


func _segment(time: float) -> int:
	for i in _curve.size() - 2:
		if time < _curve[i + 1].x:
			return i
	return _curve.size() - 2
