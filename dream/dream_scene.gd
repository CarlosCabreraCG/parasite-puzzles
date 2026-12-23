class_name DreamScene
extends Node3D
## Raíz común de los sueños. La integración la añade al árbol, llama a setup(), coloca al jugador en
## get_spawn_transform() y conecta `completed` con DreamManager.finish_dream.

signal completed(success: bool)

const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_INTERACTABLE := 4
const LAYER_DREAM_ENEMY := 16
const FALL_DEPTH := -12.0

@export var dream_id: StringName
@export var sky_color := Color(0.03, 0.04, 0.1)
@export var ambient_color := Color(0.55, 0.6, 0.85)

var player: Node3D

var _camera: Camera3D
var _camera_environment: Environment
var _finish_delay := -1.0


func _enter_tree() -> void:
	SaveManager.about_to_save.connect(_store)
	EventBus.state_restored.connect(_on_state_restored)


func _ready() -> void:
	_build()
	if player != null:
		_begin()


func _exit_tree() -> void:
	SaveManager.about_to_save.disconnect(_store)
	EventBus.state_restored.disconnect(_on_state_restored)
	_release_camera()
	player = null


func setup(new_player: Node3D) -> void:
	player = new_player
	if player != null and is_node_ready():
		_begin()


func get_spawn_transform() -> Transform3D:
	var spawn := (get_node("Spawn") as Node3D).transform
	return (global_transform if is_inside_tree() else transform) * spawn


func return_player_to_start() -> void:
	if not is_instance_valid(player):
		return
	player.global_transform = get_spawn_transform()
	if player is CharacterBody3D:
		(player as CharacterBody3D).velocity = Vector3.ZERO


func make_environment() -> Environment:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = sky_color
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = ambient_color
	environment.ambient_light_energy = 0.6
	environment.fog_enabled = true
	environment.fog_light_color = sky_color.lightened(0.1)
	environment.fog_density = 0.012
	environment.glow_enabled = true
	return environment


func _physics_process(delta: float) -> void:
	if is_instance_valid(player) and to_local(player.global_position).y < FALL_DEPTH:
		return_player_to_start()
	_advance(delta)
	if _finish_delay < 0.0:
		return
	_finish_delay -= delta
	if _finish_delay < 0.0:
		set_physics_process(false)
		completed.emit(true)


## Los errores del jugador se resuelven dentro del sueño: los sueños actuales solo terminan con éxito.
func _succeed(delay: float = 1.5) -> void:
	if _finish_delay < 0.0:
		_finish_delay = delay


func _begin() -> void:
	_claim_camera()
	_load_state(DreamManager.get_scene_state(dream_id))


func _notify(text: String, seconds: float = 3.0) -> void:
	EventBus.notification_requested.emit(text, seconds)


## El entorno va en la cámara para no competir con el WorldEnvironment de la instalación.
func _claim_camera() -> void:
	_release_camera()
	_camera = _find_camera()
	if _camera != null:
		_camera_environment = _camera.environment
		_camera.environment = make_environment()


func _release_camera() -> void:
	if is_instance_valid(_camera):
		_camera.environment = _camera_environment
	_camera = null
	_camera_environment = null


func _find_camera() -> Camera3D:
	var cameras := player.find_children("*", "Camera3D", true, false)
	for camera: Camera3D in cameras:
		if camera.is_current():
			return camera
	if not cameras.is_empty():
		return cameras[0]
	return get_viewport().get_camera_3d()


func _store() -> void:
	if player != null:
		DreamManager.set_scene_state(dream_id, _save_state())


func _on_state_restored() -> void:
	if player == null or DreamManager.get_active_dream() != dream_id:
		return
	_finish_delay = -1.0
	set_physics_process(true)
	_load_state(DreamManager.get_scene_state(dream_id))


# --- A redefinir por cada sueño ---

func _build() -> void:
	pass


func _advance(_delta: float) -> void:
	pass


func _save_state() -> Dictionary:
	return {}


func _load_state(_state: Dictionary) -> void:
	pass
