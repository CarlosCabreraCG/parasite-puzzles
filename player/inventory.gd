extends Node
## Inventario del cuerpo compartido. La cantidad de cada objeto vive en GameState.INVENTORY.


func get_amount(id: StringName) -> int:
	return GameState.get_value(GameState.INVENTORY, id, 0)


## Objetos con cantidad mayor que cero: id -> cantidad.
func get_items() -> Dictionary:
	var section := GameState.get_section(GameState.INVENTORY)
	for id: Variant in section.keys():
		if section[id] <= 0:
			section.erase(id)
	return section


func has_items(cost: Dictionary) -> bool:
	for id: Variant in cost:
		var needed := int(cost[id])
		if needed < 0 or get_amount(StringName(id)) < needed:
			return false
	return true


func add(id: StringName, n: int = 1) -> void:
	if id.is_empty() or n < 0:
		push_error("Inventory: cantidad o id no válidos '%s' (%d)" % [id, n])
		return
	if n > 0:
		_set_amount(id, get_amount(id) + n)


## Atómico: descuenta todo el coste o nada.
func consume(cost: Dictionary) -> bool:
	if not has_items(cost):
		return false
	for id: Variant in cost:
		if int(cost[id]) > 0:
			_set_amount(StringName(id), get_amount(StringName(id)) - int(cost[id]))
	return true


func _set_amount(id: StringName, amount: int) -> void:
	GameState.set_value(GameState.INVENTORY, id, amount)
	EventBus.item_changed.emit(id, amount)
