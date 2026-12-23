class_name PuzzlePanel
extends ModalPanel
## Modo construcción de un mecanismo. Lee GameState.MECHANISMS y solo modifica mediante PuzzleManager.

const COMPONENTS_DIR := "res://resources/puzzle_components"
## Solo se usan si no hay recursos PuzzleComponentData.
const FALLBACK_TYPES: Array[StringName] = [&"switch", &"and", &"or", &"not", &"xor", &"timer"]

var actor: StringName = Ids.SCIENTIST
var mechanism_id: StringName
## Implementa el contrato público de PuzzleManager. Las pruebas pueden sustituirlo.
var manager: Node = PuzzleManager

var _in_dream := false
var _structure: Array = []
var _rows: Dictionary = {}
var _labels: Dictionary = {}

@onready var _title: Label = %Title
@onready var _output: Label = %Output
@onready var _components: VBoxContainer = %Components
@onready var _connections: VBoxContainer = %Connections
@onready var _type_option: OptionButton = %TypeOption
@onready var _from_option: OptionButton = %FromOption
@onready var _to_option: OptionButton = %ToOption
@onready var _message: Label = %Message


func _ready() -> void:
	super._ready()
	(%AddButton as Button).pressed.connect(
			func() -> void: add_component(_selected(_type_option)))
	(%ConnectButton as Button).pressed.connect(
			func() -> void: connect_nodes(_selected(_from_option), _selected(_to_option)))
	(%CloseButton as Button).pressed.connect(close)
	GameState.value_changed.connect(_on_value_changed)
	EventBus.mechanism_output_changed.connect(
			func(id: StringName, _active: bool) -> void: _on_value_changed(GameState.MECHANISMS, id, null))


## Abre el panel cuando el jugador pide modificar el mecanismo que mira.
func bind_player(player: FirstPersonController) -> void:
	player.interaction.build_requested.connect(func(id: StringName) -> void: open(id))


## `in_dream` permite editar un mecanismo onírico aunque el jugador no controle el cuerpo.
func open(id: StringName, in_dream: bool = false) -> bool:
	if visible or not _exists(id) or not (in_dream or ConsciousnessManager.can_act(actor)):
		return false
	mechanism_id = id
	_in_dream = in_dream
	_message.text = ""
	_load_types()
	_rebuild()
	_show_modal()
	return true


## Añade un componente con un id nuevo y lo devuelve; vacío si fue rechazado.
func add_component(type: StringName) -> StringName:
	if type.is_empty():
		return &""
	var existing: Dictionary = _state()["components"]
	var number := 1
	while existing.has(StringName("%s_%d" % [type, number])):
		number += 1
	var id := StringName("%s_%d" % [type, number])
	return id if _apply(&"add_component", [id, type]) else &""


func remove_component(component_id: StringName) -> bool:
	return _apply(&"remove_component", [component_id])


func connect_nodes(from: StringName, to: StringName) -> bool:
	if from.is_empty() or to.is_empty():
		return false
	return _apply(&"connect_components", [from, to])


## La rueda de símbolos adopta como clave el símbolo que muestra.
func engrave(component_id: StringName) -> bool:
	return _apply(&"engrave_component", [component_id])


func disconnect_nodes(from: StringName, to: StringName) -> bool:
	return _apply(&"disconnect_components", [from, to])


func set_input(component_id: StringName, active: bool) -> bool:
	if _in_dream or manager != PuzzleManager:
		return _apply(&"set_input", [component_id, active])
	var type: StringName = _state()["components"].get(component_id, {}).get("type", &"")
	if type != PuzzleTypes.DIAL and PuzzleManager.is_component_active(mechanism_id, component_id) == active:
		return true
	return _report(visible and WorldActions.request(actor,
			PuzzleManager.get_source_target(mechanism_id, component_id), Ids.ACTION_TOGGLE))


func _apply(method: StringName, arguments: Array) -> bool:
	if manager == PuzzleManager and not _in_dream:
		return _report(visible and WorldActions.request(actor, mechanism_id, Ids.ACTION_EDIT,
				{"method": method, "arguments": arguments}))
	var allowed := visible and manager.has_method(method) \
			and (_in_dream or ConsciousnessManager.can_act(actor))
	return _report(allowed and manager.callv(method, [mechanism_id] + arguments))


func _report(accepted: bool) -> bool:
	_message.text = ""
	if not accepted:
		var reason := ""
		if manager.has_method(&"get_last_error"):
			reason = manager.call(&"get_last_error")
		_message.text = reason if not reason.is_empty() else "El mecanismo no admite ese cambio."
	_refresh()
	return accepted


func _exists(id: StringName) -> bool:
	return not id.is_empty() and manager.has_method(&"has_mechanism") \
			and manager.call(&"has_mechanism", id) and GameState.has_value(GameState.MECHANISMS, id)


func _state() -> Dictionary:
	var state: Dictionary = GameState.get_value(GameState.MECHANISMS, mechanism_id, {})
	return {
		"components": state.get("components", {}),
		"connections": state.get("connections", []),
		"output": StringName(state.get("output", &"")),
		"locked": state.get("locked_components", []),
		"allowed": state.get("allowed_types"),
	}


func _on_value_changed(section: StringName, id: StringName, _value: Variant) -> void:
	if visible and section == GameState.MECHANISMS and id == mechanism_id:
		_refresh.call_deferred()


## Los temporizadores cambian el estado a menudo: solo se recrean las filas si cambia la estructura.
func _refresh() -> void:
	if not visible:
		return
	var state := _state()
	if _structure_of(state) != _structure:
		_rebuild()
	else:
		_update_values(state)


func _structure_of(state: Dictionary) -> Array:
	var types: Dictionary = {}
	for id: Variant in state["components"]:
		types[id] = state["components"][id].get("type", &"")
	return [types, state["connections"], state["output"]]


func _rebuild() -> void:
	var state := _state()
	_structure = _structure_of(state)
	_rows.clear()
	_labels.clear()
	_title.text = UiTexts.name_of(mechanism_id)
	_clear(_components)
	_clear(_connections)

	var with_inputs: Array[StringName] = []
	for link: Array in state["connections"]:
		with_inputs.append(StringName(link[1]))
		_add_connection_row(StringName(link[0]), StringName(link[1]), state)

	var ids: Array[StringName] = []
	for raw_id: Variant in state["components"]:
		var id := StringName(raw_id)
		ids.append(id)
		_add_component_row(id, state["components"][raw_id], id == state["output"],
				id in with_inputs, id in state["locked"])
	_fill_option(_from_option, ids, state["components"])
	_fill_option(_to_option, ids, state["components"])
	_update_values(state)


func _add_component_row(id: StringName, component: Dictionary, is_output: bool,
		has_inputs: bool, is_locked: bool) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.text = _describe_component(id, component) + ("  · salida" if is_output else "")
	row.add_child(label)
	_labels[id] = label
	var toggle := CheckButton.new()
	var type: StringName = component.get("type", &"")
	toggle.text = "Girar" if type == PuzzleTypes.DIAL else "Activo"
	toggle.disabled = has_inputs or type in PuzzleTypes.PHYSICAL \
			or (manager == PuzzleManager and not PuzzleTypes.is_source(type))
	toggle.toggled.connect(func(pressed: bool) -> void: set_input(id, pressed))
	row.add_child(toggle)
	if type == PuzzleTypes.DIAL and not is_locked:
		var mark := Button.new()
		mark.text = "Grabar"
		mark.tooltip_text = "Usar el símbolo actual como clave"
		mark.pressed.connect(func() -> void: engrave(id))
		row.add_child(mark)
	var remove := Button.new()
	remove.text = "Quitar"
	remove.disabled = is_output or is_locked
	remove.pressed.connect(func() -> void: remove_component(id))
	row.add_child(remove)
	_components.add_child(row)
	_rows[id] = toggle


func _add_connection_row(from: StringName, to: StringName, state: Dictionary) -> void:
	var components: Dictionary = state["components"]
	var row := HBoxContainer.new()
	var label := Label.new()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.text = "%s → %s" % [components.get(from, {}).get("label", from),
			components.get(to, {}).get("label", to)]
	row.add_child(label)
	var button := Button.new()
	button.text = "Desconectar"
	button.disabled = from in state["locked"] and to in state["locked"]
	button.pressed.connect(func() -> void: disconnect_nodes(from, to))
	row.add_child(button)
	_connections.add_child(row)


func _update_values(state: Dictionary) -> void:
	for id: Variant in state["components"]:
		var toggle: CheckButton = _rows.get(StringName(id))
		if toggle != null:
			# Una rueda de la instalación no delata que su símbolo es el correcto.
			var secret: bool = state["components"][id].get("type", &"") == PuzzleTypes.DIAL \
					and id in state["locked"]
			toggle.set_pressed_no_signal(state["components"][id].get("active", false) and not secret)
		if state["components"][id].get("type", &"") in [PuzzleTypes.DIAL, PuzzleTypes.SEQUENCER] \
				and id != state["output"] and _labels.has(StringName(id)):
			_labels[StringName(id)].text = _describe_component(id, state["components"][id])
	var active: bool = manager.has_method(&"get_output") and manager.call(&"get_output", mechanism_id)
	_output.text = "Salida: activa" if active else "Salida: inactiva"


func _describe_component(id: StringName, component: Dictionary) -> String:
	var type: StringName = component.get("type", &"?")
	var text := "%s (%s)" % [component.get("label", id), type]
	if type == PuzzleTypes.DIAL:
		text += ": %s" % PuzzleTypes.SYMBOLS[component.get("value", 0)]
	elif type == PuzzleTypes.SEQUENCER:
		text += ": paso %d" % (component.get("done", []) as Array).size()
	return text


## Solo ofrece lo que se puede instalar en este mecanismo.
func _load_types() -> void:
	var allowed: Variant = _state()["allowed"]
	_type_option.clear()
	if DirAccess.dir_exists_absolute(COMPONENTS_DIR):
		for file in ResourceLoader.list_directory(COMPONENTS_DIR):
			if not file.get_extension() in ["tres", "res"]:
				continue
			var data := load(COMPONENTS_DIR.path_join(file)) as PuzzleComponentData
			if data != null and not data.id.is_empty() and not data.id in PuzzleTypes.PHYSICAL \
					and (allowed == null or data.id in allowed):
				_add_type(data.id, _describe(data))
	if _type_option.item_count == 0 and allowed == null:
		for type in FALLBACK_TYPES:
			_add_type(type, String(type).to_upper())


func _add_type(id: StringName, text: String) -> void:
	_type_option.add_item(text)
	_type_option.set_item_metadata(_type_option.item_count - 1, id)


func _describe(data: PuzzleComponentData) -> String:
	var costs := PackedStringArray()
	for item in data.item_cost:
		costs.append("%d %s" % [data.item_cost[item], UiTexts.name_of(item)])
	var text := data.display_name if not data.display_name.is_empty() else String(data.id)
	return text if costs.is_empty() else "%s (%s)" % [text, ", ".join(costs)]


func _fill_option(option: OptionButton, ids: Array[StringName], components: Dictionary) -> void:
	var previous := _selected(option)
	option.clear()
	for id in ids:
		option.add_item(str(components[id].get("label", id)))
		option.set_item_metadata(option.item_count - 1, id)
		if id == previous:
			option.select(option.item_count - 1)


func _selected(option: OptionButton) -> StringName:
	return option.get_item_metadata(option.selected) if option.selected >= 0 else &""


func _clear(container: Container) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
