class_name InventoryPanel
extends ModalPanel

@onready var _list: Label = %InventoryList


func _ready() -> void:
	super._ready()
	(%InventoryClose as Button).pressed.connect(close)
	EventBus.item_changed.connect(func(_id: StringName, _amount: int) -> void: refresh())


func open() -> void:
	refresh()
	_show_modal()


func refresh() -> void:
	var lines := PackedStringArray()
	var items := Inventory.get_items()
	for id: Variant in items:
		lines.append("%s  x%d" % [UiTexts.name_of(StringName(id)), items[id]])
	lines.sort()
	_list.text = "\n".join(lines) if not lines.is_empty() else "No llevas nada."


func _is_close_event(event: InputEvent) -> bool:
	return super._is_close_event(event) or event.is_action_pressed(&"inventory")
