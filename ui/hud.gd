class_name Hud
extends CanvasLayer
## Interfaz de juego. Solo refleja eventos y GameState; bind_player la conecta al jugador activo.

const MAX_NOTIFICATIONS := 4
const COMPLETED_STATUSES: Array[StringName] = [&"completed", &"complete", &"done"]
const HINTS: Dictionary[StringName, String] = {
	&"grab": "[Clic] Agarrar",
	&"held": "[Clic] Soltar   [Clic derecho] Lanzar",
}
## Umbral de persecución -> frase. Ambiguas a propósito: nunca indican cuánto falta.
const WHISPERS: Array[Dictionary] = [
	{"from": 0.9, "text": "ya casi recuerdo tu nombre"},
	{"from": 0.7, "text": "no corras"},
	{"from": 0.5, "text": "¿has dejado una puerta abierta?"},
	{"from": 0.3, "text": "alguien respira contigo"},
]
const VIGNETTE_START := 0.25
const VIGNETTE_MAX_ALPHA := 0.75

var _player: FirstPersonController
var _objective: StringName
var _pursuit := 0.0
var _fade_tween: Tween

@onready var _prompt: Label = %Prompt
@onready var _build_hint: Label = %BuildHint
@onready var _hint: Label = %Hint
@onready var _objective_label: Label = %Objective
@onready var _notifications: VBoxContainer = %Notifications
@onready var _whisper: Label = %Whisper
@onready var _vignette: TextureRect = %Vignette
@onready var _fade: ColorRect = %Fade
@onready var _fade_text: Label = %FadeText
@onready var document_viewer: DocumentViewer = %DocumentViewer
@onready var inventory_panel: InventoryPanel = %InventoryPanel


func _ready() -> void:
	add_to_group(DocumentInteractable.VIEWER_GROUP)
	EventBus.notification_requested.connect(show_notification)
	EventBus.objective_changed.connect(_on_objective_changed)
	EventBus.pursuit_changed.connect(set_pursuit)
	EventBus.host_change_started.connect(_on_host_change_started)
	EventBus.host_changed.connect(_on_host_changed)
	EventBus.state_restored.connect(_on_state_restored)
	_on_state_restored()
	if ConsciousnessManager.is_transitioning:
		_fade.modulate.a = 1.0


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"inventory") and not ModalStack.is_open() \
			and _player != null and _player.is_input_active() and not _player.dream_mode:
		get_viewport().set_input_as_handled()
		inventory_panel.open()


## Sustituye al jugador anterior. Con null, limpia las indicaciones.
func bind_player(player: FirstPersonController) -> void:
	if _player != null:
		_player.interaction.prompt_changed.disconnect(set_interaction_text)
		_player.interaction.mechanism_focus_changed.disconnect(_on_mechanism_focus_changed)
		_player.manipulation.hint_changed.disconnect(_on_hint_changed)
		_player.tree_exiting.disconnect(_on_player_exiting)
	_player = player
	set_interaction_text("")
	_on_mechanism_focus_changed(&"")
	_on_hint_changed(&"")
	if player == null:
		return
	player.interaction.prompt_changed.connect(set_interaction_text)
	player.interaction.mechanism_focus_changed.connect(_on_mechanism_focus_changed)
	player.manipulation.hint_changed.connect(_on_hint_changed)
	player.tree_exiting.connect(_on_player_exiting)


func set_interaction_text(text: String) -> void:
	_prompt.text = "" if text.is_empty() else "[E] " + text


func set_objective_text(text: String) -> void:
	_objective_label.text = text


func show_document(title: String, body: String) -> void:
	document_viewer.open(title, body)


func show_notification(text: String, seconds: float) -> void:
	if text.is_empty():
		return
	while _notifications.get_child_count() >= MAX_NOTIFICATIONS:
		var oldest := _notifications.get_child(0)
		_notifications.remove_child(oldest)
		oldest.queue_free()
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notifications.add_child(label)
	var tween := label.create_tween()
	tween.tween_interval(maxf(seconds, 0.1))
	tween.tween_property(label, ^"modulate:a", 0.0, 0.4)
	tween.tween_callback(label.queue_free)


## Presencia del parásito en el sueño (0 lejos, 1 alcanzado). Solo se percibe estando despierto.
func set_pursuit(progress: float) -> void:
	_pursuit = clampf(progress, 0.0, 1.0)
	var perceived := _pursuit if ConsciousnessManager.get_host() == Ids.SCIENTIST else 0.0
	_vignette.modulate.a = smoothstep(VIGNETTE_START, 1.0, perceived) * VIGNETTE_MAX_ALPHA
	var text := ""
	for whisper in WHISPERS:
		if perceived >= whisper["from"]:
			text = whisper["text"]
			break
	_whisper.text = text


func _on_objective_changed(objective_id: StringName, status: StringName) -> void:
	if status in COMPLETED_STATUSES:
		if objective_id == _objective or _objective.is_empty():
			_objective = &""
			set_objective_text("")
		return
	_objective = objective_id
	set_objective_text(UiTexts.name_of(objective_id))


func _on_state_restored() -> void:
	_kill_fade()
	_fade.modulate.a = 0.0
	_objective = &""
	set_objective_text("")
	var objectives := GameState.get_section(GameState.OBJECTIVES)
	for id: Variant in objectives:
		if objectives[id] is StringName or objectives[id] is String:
			_on_objective_changed(StringName(id), StringName(objectives[id]))
	var progress := 0.0
	if DreamManager.has_method(&"get_pursuit_progress"):
		progress = DreamManager.call(&"get_pursuit_progress")
	set_pursuit(progress)


func _on_host_change_started(_from: StringName, to: StringName, _reason: StringName) -> void:
	_fade_text.text = "Pierdes el control…" if to == Ids.PARASITE else "Despiertas…"
	_fade_to(1.0, ConsciousnessManager.transition_seconds * 0.6)


func _on_host_changed(_host: StringName, _reason: StringName) -> void:
	set_pursuit(_pursuit)
	_fade_to(0.0, 0.8)


func _fade_to(alpha: float, seconds: float) -> void:
	_kill_fade()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade, ^"modulate:a", alpha, maxf(seconds, 0.01))


func _kill_fade() -> void:
	if _fade_tween != null:
		_fade_tween.kill()
		_fade_tween = null


func _on_hint_changed(hint: StringName) -> void:
	_hint.text = HINTS.get(hint, "")


func _on_mechanism_focus_changed(mechanism_id: StringName) -> void:
	_build_hint.text = "" if mechanism_id.is_empty() else "[B] Modificar mecanismo"


func _on_player_exiting() -> void:
	bind_player(null)
