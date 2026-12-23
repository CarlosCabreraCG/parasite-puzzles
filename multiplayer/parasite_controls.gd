class_name ParasiteControls
extends Node
## Permite al jugador parásito forzar una puerta desde su panel, igual que hace la IA. Lo que ya es
## interactuable (abrir, palanca de emergencia) lo resuelve InteractionSystem.

signal prompt_changed(text: String)

const PROMPT := "Forzar la puerta"

var player: FirstPersonController
## Puerta que se puede forzar ahora mismo; vacía si no hay ninguna.
var door: StringName


func _physics_process(_delta: float) -> void:
	var found := _find_door()
	if found != door:
		door = found
		prompt_changed.emit("" if door.is_empty() else PROMPT)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") and not door.is_empty():
		get_viewport().set_input_as_handled()
		WorldActions.request(Ids.PARASITE, door, Ids.ACTION_BYPASS)


func _find_door() -> StringName:
	var interaction := player.interaction
	if player.dream_mode or not player.is_input_active() or interaction.focused != null:
		return &""
	var interactable := Interactable.find_on(interaction.get_target())
	if interactable == null \
			or not WorldActions.is_available(Ids.PARASITE, interactable.target_id, Ids.ACTION_BYPASS):
		return &""
	return interactable.target_id
