extends Node
## Mecanismos lógicos de la instalación. El estado vive en GameState.MECHANISMS; aquí solo queda
## el progreso transitorio de los temporizadores, que se vuelca al guardar o al cambiar el mecanismo.
## Cada fuente se registra en WorldActions, exista o no una escena que la represente.

## Cambió cualquier componente, conexión o entrada del mecanismo.
signal mechanism_changed(mechanism_id: StringName)

const EDIT_METHODS: Array[StringName] = [
	&"add_component", &"remove_component", &"connect_components", &"disconnect_components",
	&"engrave_component",
]

var _last_error := ""
var _counting: Dictionary[StringName, bool] = {}
## mechanism_id -> {component_id: segundos}
var _elapsed: Dictionary[StringName, Dictionary] = {}
## mechanism_id -> target_ids registrados en WorldActions
var _targets: Dictionary[StringName, Array] = {}


func _ready() -> void:
	set_process(false)
	EventBus.state_restored.connect(_on_state_restored)
	SaveManager.about_to_save.connect(_flush_timers)


func _process(delta: float) -> void:
	advance(delta)


## Si ya existe en GameState conserva el estado guardado y devuelve true.
func create_mechanism(id: StringName, definition: Dictionary) -> bool:
	if has_mechanism(id):
		return true
	var mechanism := PuzzleDefinition.normalize(definition)
	var error := "Definición incompleta."
	if not id.is_empty() and not mechanism.is_empty():
		error = PuzzleValidator.validate(mechanism)
	if not error.is_empty():
		push_warning("PuzzleManager: mecanismo '%s' rechazado: %s" % [id, error])
		return _reject(error)
	mechanism["base_complexity"] = PuzzleEvaluator.get_complexity(mechanism)
	_store(id, mechanism)
	return true


func has_mechanism(id: StringName) -> bool:
	return GameState.has_value(GameState.MECHANISMS, id)


## Copia del mecanismo con el progreso actual de los temporizadores. {} si no existe.
func get_mechanism(id: StringName) -> Dictionary:
	var mechanism: Dictionary = GameState.get_value(GameState.MECHANISMS, id, {})
	for timer_id: StringName in _elapsed.get(id, {}):
		mechanism["components"][timer_id]["elapsed"] = _elapsed[id][timer_id]
	return mechanism


## Mueve también las fuentes unidas por un engranaje.
func set_input(id: StringName, component_id: StringName, active: bool) -> bool:
	var mechanism := get_mechanism(id)
	if not _is_source(mechanism, component_id):
		return _reject("No es una entrada del mecanismo.")
	if mechanism["components"][component_id]["active"] != active:
		PuzzleEvaluator.flip(mechanism, component_id)
		_store(id, mechanism)
	return true


## Gira una rueda de símbolos una posición.
func turn_dial(id: StringName, component_id: StringName) -> bool:
	var mechanism := get_mechanism(id)
	var component: Dictionary = mechanism.get("components", {}).get(component_id, {})
	if component.get("type", &"") != PuzzleTypes.DIAL:
		return _reject("No es una rueda de símbolos.")
	component["value"] = (int(component["value"]) + 1) % PuzzleTypes.SYMBOLS.size()
	component["active"] = component["value"] == component["code"]
	_store(id, mechanism)
	return true


func is_component_active(id: StringName, component_id: StringName) -> bool:
	return get_mechanism(id).get("components", {}).get(component_id, {}).get("active", false)


func get_output(id: StringName) -> bool:
	var mechanism: Dictionary = GameState.get_value(GameState.MECHANISMS, id, {})
	return not mechanism.is_empty() and PuzzleEvaluator.get_output(mechanism)


func add_component(id: StringName, component_id: StringName, type: StringName) -> bool:
	var mechanism := get_mechanism(id)
	if mechanism.is_empty():
		return _reject("El mecanismo no existe.")
	if component_id.is_empty() or mechanism["components"].has(component_id):
		return _reject("Ese identificador no está disponible.")
	if not type in mechanism["allowed_types"]:
		return _reject("Ese componente no se puede instalar aquí.")
	mechanism["components"][component_id] = PuzzleDefinition.create_component({"type": type})
	var error := PuzzleValidator.validate(mechanism)
	if not error.is_empty():
		return _reject(error)
	if not _pay(PuzzleTypes.get_data(type).item_cost):
		return _reject("Faltan materiales.")
	_store(id, mechanism)
	return true


## Quita también sus conexiones y devuelve su coste al inventario.
func remove_component(id: StringName, component_id: StringName) -> bool:
	var mechanism := get_mechanism(id)
	if mechanism.is_empty() or not mechanism["components"].has(component_id):
		return _reject("El componente no existe.")
	if component_id == mechanism["output"] or component_id in mechanism["locked_components"]:
		return _reject("Ese componente es fijo.")
	var type: StringName = mechanism["components"][component_id]["type"]
	mechanism["components"].erase(component_id)
	mechanism["connections"] = mechanism["connections"].filter(
			func(connection: Array) -> bool: return not component_id in connection)
	if not _commit(id, mechanism):
		return false
	_refund(PuzzleTypes.get_data(type).item_cost)
	return true


func connect_components(id: StringName, from: StringName, to: StringName) -> bool:
	var mechanism := get_mechanism(id)
	if mechanism.is_empty():
		return _reject("El mecanismo no existe.")
	mechanism["connections"].append([from, to])
	return _commit(id, mechanism)


## El cableado entre dos componentes fijos forma parte de la instalación y no se puede cortar.
func disconnect_components(id: StringName, from: StringName, to: StringName) -> bool:
	var mechanism := get_mechanism(id)
	if mechanism.is_empty() or not [from, to] in mechanism["connections"]:
		return _reject("La conexión no existe.")
	if from in mechanism["locked_components"] and to in mechanism["locked_components"]:
		return _reject("Ese cableado es fijo.")
	mechanism["connections"].erase([from, to])
	return _commit(id, mechanism)


## Graba el símbolo que muestra una rueda instalada por el jugador como su nueva clave.
func engrave_component(id: StringName, component_id: StringName) -> bool:
	var mechanism := get_mechanism(id)
	var component: Dictionary = mechanism.get("components", {}).get(component_id, {})
	if component.get("type", &"") != PuzzleTypes.DIAL:
		return _reject("No es una rueda de símbolos.")
	if component_id in mechanism["locked_components"]:
		return _reject("Esa clave está grabada en la instalación.")
	component["code"] = component["value"]
	component["active"] = true
	return _commit(id, mechanism)


## Dificultad base más un nivel por cada dos puntos (o fracción) de complejidad añadida, hasta 5.
func get_difficulty(id: StringName) -> int:
	return _difficulty_of(get_mechanism(id))


## Motivo en español del último rechazo, para mostrarlo en el panel.
func get_last_error() -> String:
	return _last_error


## target_id estable de una fuente en WorldActions (acción Ids.ACTION_TOGGLE).
func get_source_target(id: StringName, component_id: StringName) -> StringName:
	return StringName("%s/%s" % [id, component_id])


func advance(delta: float) -> void:
	for id: StringName in _counting.keys():
		var mechanism := get_mechanism(id)
		if PuzzleEvaluator.advance(mechanism, delta):
			_store(id, mechanism)
		else:
			_elapsed[id] = _read_elapsed(mechanism)


func _commit(id: StringName, mechanism: Dictionary) -> bool:
	var error := PuzzleValidator.validate(mechanism)
	if not error.is_empty():
		return _reject(error)
	_store(id, mechanism)
	return true


func _store(id: StringName, mechanism: Dictionary) -> void:
	var previous := get_output(id)
	PuzzleEvaluator.settle(mechanism)
	_elapsed.erase(id)
	GameState.set_value(GameState.MECHANISMS, id, mechanism)
	_sync(id, mechanism)
	mechanism_changed.emit(id)
	var output := PuzzleEvaluator.get_output(mechanism)
	if output != previous:
		EventBus.mechanism_output_changed.emit(id, output)


## Actualiza lo derivado del estado: temporizadores en marcha y acciones de las fuentes.
func _sync(id: StringName, mechanism: Dictionary) -> void:
	if PuzzleEvaluator.has_counting_timer(mechanism):
		_counting[id] = true
	else:
		_counting.erase(id)
	set_process(not _counting.is_empty())
	var targets: Array[StringName] = [id]
	var difficulty := _difficulty_of(mechanism)
	WorldActions.register(id, Ids.ACTION_EDIT, _on_edit_requested.bind(id), difficulty)
	for component_id: StringName in mechanism["components"]:
		if _is_source(mechanism, component_id) \
				and not mechanism["components"][component_id]["type"] in PuzzleTypes.PHYSICAL:
			var target := get_source_target(id, component_id)
			targets.append(target)
			WorldActions.register(target, Ids.ACTION_TOGGLE,
					_on_toggle_requested.bind(id, component_id), difficulty)
	for target: StringName in _targets.get(id, []):
		if not target in targets:
			WorldActions.unregister(target)
	_targets[id] = targets


func _on_toggle_requested(_actor: StringName, _params: Dictionary, id: StringName,
		component_id: StringName) -> bool:
	if get_mechanism(id)["components"][component_id]["type"] == PuzzleTypes.DIAL:
		return turn_dial(id, component_id)
	var activate := not is_component_active(id, component_id)
	if not _exchange_part(id, component_id, activate):
		EventBus.notification_requested.emit(_last_error, 3.0)
		return false
	return set_input(id, component_id, activate)


## Las fuentes fijas usan objetos reales: el fusible se gasta o se recupera y el lector pide tarjeta.
## Las añadidas por el jugador ya se pagaron al instalarlas.
func _exchange_part(id: StringName, component_id: StringName, activate: bool) -> bool:
	var mechanism := get_mechanism(id)
	if not component_id in mechanism["locked_components"]:
		return true
	match mechanism["components"][component_id]["type"]:
		PuzzleTypes.FUSE:
			if not activate:
				Inventory.add(Ids.ITEM_FUSE, 1)
			elif not Inventory.consume({Ids.ITEM_FUSE: 1}):
				return _reject("Necesitas un fusible.")
		PuzzleTypes.SENSOR:
			if activate and not Inventory.has_items({Ids.ITEM_KEYCARD: 1}):
				return _reject("Necesitas una tarjeta de acceso.")
	return true


## params: {"method": StringName de EDIT_METHODS, "arguments": Array sin el id del mecanismo}
func _on_edit_requested(_actor: StringName, params: Dictionary, id: StringName) -> bool:
	var method := StringName(str(params.get("method", "")))
	var arguments: Variant = params.get("arguments")
	if not method in EDIT_METHODS or not arguments is Array:
		return _reject("Operación no válida.")
	if arguments.size() != (1 if method in [&"remove_component", &"engrave_component"] else 2):
		return _reject("Operación no válida.")
	for argument: Variant in arguments:
		if not (argument is StringName or argument is String):
			return _reject("Operación no válida.")
	return callv(method, [id] + arguments.map(
			func(value: Variant) -> StringName: return StringName(value)))


func _on_state_restored() -> void:
	_counting.clear()
	_elapsed.clear()
	set_process(false)
	var mechanisms := GameState.get_section(GameState.MECHANISMS)
	for id: StringName in _targets.keys():
		if not mechanisms.has(id):
			for target: StringName in _targets[id]:
				WorldActions.unregister(target)
			_targets.erase(id)
	for id: StringName in mechanisms:
		_sync(id, mechanisms[id])


func _flush_timers() -> void:
	for id: StringName in _elapsed.keys():
		GameState.set_value(GameState.MECHANISMS, id, get_mechanism(id))
	_elapsed.clear()


func _read_elapsed(mechanism: Dictionary) -> Dictionary:
	var result := {}
	for component_id: StringName in mechanism["components"]:
		var component: Dictionary = mechanism["components"][component_id]
		if component["type"] == PuzzleTypes.TIMER:
			result[component_id] = component["elapsed"]
	return result


func _difficulty_of(mechanism: Dictionary) -> int:
	if mechanism.is_empty():
		return 0
	var complexity := PuzzleEvaluator.get_complexity(mechanism)
	var added := maxi(0, complexity - int(mechanism.get("base_complexity", complexity)))
	return clampi(int(mechanism.get("base_difficulty", 0)) + ceili(added / 2.0), 0, 5)


func _is_source(mechanism: Dictionary, component_id: StringName) -> bool:
	var component: Dictionary = mechanism.get("components", {}).get(component_id, {})
	return PuzzleTypes.is_source(component.get("type", &""))


func _pay(cost: Dictionary) -> bool:
	return cost.is_empty() or not Inventory.has_method("consume") or Inventory.call("consume", cost)


func _refund(cost: Dictionary) -> void:
	if Inventory.has_method("add"):
		for item_id: StringName in cost:
			Inventory.call("add", item_id, cost[item_id])


func _reject(reason: String) -> bool:
	_last_error = reason
	return false
