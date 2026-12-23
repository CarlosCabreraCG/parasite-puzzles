class_name ParasitePilot
extends ParasiteAI
## El jugador parásito conduce el cuerpo. Reutiliza de la IA los trabajos (duración, avance retenido,
## indicios y señales) y los cambios de habitación, pero no decide nada por su cuenta.


## Solo hace avanzar el trabajo que pidió el jugador.
func advance(delta: float) -> void:
	if _state != State.WORK:
		return
	if not WorldActions.is_available(Ids.PARASITE, _target, _action):
		interrupt()
		return
	_elapsed += maxf(delta, 0.0)
	if _elapsed >= _duration - 0.0001:
		_finish_work()


func interrupt() -> void:
	if not GameState.read_only:
		super()


func restore_task() -> void:
	_reset_effort()
	_state = State.IDLE
	_target = &""
	_action = &""
	_duration = 0.0
	_elapsed = 0.0


func is_working() -> bool:
	return _state == State.WORK


func get_target() -> StringName:
	return _target


## Abrir es inmediato; forzar ocupa lo que dicte la dificultad.
func perform(door: StringName, action: StringName) -> bool:
	if is_working() or _other_side(door).is_empty() \
			or not WorldActions.is_available(Ids.PARASITE, door, action):
		return false
	if action == Ids.ACTION_BYPASS:
		_start_work(door, action)
		return true
	_target = door
	_action = action
	_finish_work()
	return true


## El cuerpo cruza a otra habitación. Falso si alguna puerta del camino está cerrada.
func enter_room(room: StringName) -> bool:
	var path := _find_path(get_room(), room)
	if path.is_empty() or not path.all(_can_pass):
		return false
	interrupt()
	for door: StringName in path:
		_target = door
		_complete_move()
		_rest()
	return true


func _finish_work() -> void:
	_complete_work()
	_rest()


## La lógica heredada deja la IA planificando o esperando: el jugador decide el siguiente paso.
func _rest() -> void:
	_reset_effort()
	_enter(State.IDLE)
