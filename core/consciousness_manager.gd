extends Node
## Decide qué consciencia controla el cuerpo. No contiene lógica de puzles, sueños ni IA.
## Solo el director de juego debe llamar a request_switch.

const HOST := &"host"

var transition_seconds := 1.5
var is_transitioning := false

var _transition_token := 0


func _ready() -> void:
	EventBus.state_restored.connect(_cancel_transition)


func get_host() -> StringName:
	return GameState.get_value(GameState.CONSCIOUSNESS, HOST, Ids.SCIENTIST)


func can_act(actor: StringName) -> bool:
	return not is_transitioning and actor == get_host()


func request_switch(to: StringName, reason: StringName) -> bool:
	if to != Ids.SCIENTIST and to != Ids.PARASITE:
		push_error("ConsciousnessManager: consciencia desconocida '%s'" % to)
		return false
	if GameState.read_only or is_transitioning or to == get_host():
		return false
	is_transitioning = true
	_transition_token += 1
	var token := _transition_token
	EventBus.host_change_started.emit(get_host(), to, reason)
	if transition_seconds > 0.0:
		await get_tree().create_timer(transition_seconds, false).timeout
	if token != _transition_token:
		return false
	is_transitioning = false
	GameState.set_value(GameState.CONSCIOUSNESS, HOST, to)
	EventBus.host_changed.emit(to, reason)
	return true


func _cancel_transition() -> void:
	_transition_token += 1
	is_transitioning = false
