class_name GameMain
extends Node3D
## Une las escenas: nivel, jugador, interfaz y sueño activo. Las reglas están en GameDirector.

const PLAYER_POSE := &"player_pose"
const DREAM_ORIGIN := Vector3(0, 300, 0)
const ENDINGS := {
	true: ["Contención lograda", "La puerta de descontaminación aguantó toda la noche. En el metal hay marcas de tus propias uñas.\n\nSigue dentro de ti. Pero hoy no ha salido.\n\n(Cierra para empezar otra partida.)"],
	false: ["Ha llegado", "Mientras soñabas, tus piernas cruzaron la última puerta. Ya no necesita que despiertes.\n\n(Cierra para empezar otra partida.)"],
}

@export var autosave_path := "user://autosave.json"

var dream: DreamScene

var _ending_shown := false

@onready var level: FacilityLevel = $FacilityLevel
@onready var content: WorldContent = $WorldContent
@onready var player: FirstPersonController = $Player
@onready var parasite_body: ParasiteBody = $ParasiteBody
@onready var hud: Hud = $Hud
@onready var puzzle_panel: PuzzlePanel = $PuzzlePanel
@onready var director: GameDirector = $GameDirector


func _ready() -> void:
	content.populate(level)
	content.panel_requested.connect(func(id: StringName) -> void: puzzle_panel.open(id))
	hud.bind_player(player)
	puzzle_panel.bind_player(player)
	var positions: Dictionary[StringName, Vector3] = {}
	for room: StringName in FacilityLayout.ROOMS:
		positions[room] = level.get_room_center(room)
	parasite_body.set_room_positions(positions)

	SaveManager.about_to_save.connect(_store_pose)
	EventBus.host_change_started.connect(_on_host_change_started)
	EventBus.host_changed.connect(_on_host_changed)
	EventBus.dream_started.connect(_enter_dream)
	hud.document_viewer.closed.connect(_on_document_closed)
	director.session_ready.connect(_on_session_ready)
	director.ended.connect(_show_ending)
	director.autosave_path = autosave_path
	director.start_new_game()


func _physics_process(_delta: float) -> void:
	if player.dream_mode:
		return
	var room := level.get_room_at(player.global_position)
	if not room.is_empty() and room != ParasiteManager.get_room():
		ParasiteManager.set_room(room)


func _on_session_ready() -> void:
	_ending_shown = false
	_leave_dream()
	var active := DreamManager.get_active_dream()
	if not active.is_empty():
		_enter_dream(active)
	if not director.get_ending().is_empty():
		_show_ending(director.get_ending() == &"contained")


func _on_host_change_started(_from: StringName, to: StringName, _reason: StringName) -> void:
	if to == Ids.PARASITE:
		_store_pose()


func _on_host_changed(host: StringName, _reason: StringName) -> void:
	if host == Ids.SCIENTIST:
		_leave_dream()


func _enter_dream(dream_id: StringName) -> void:
	_free_dream()
	dream = (load(DreamManager.get_scene_path(dream_id)) as PackedScene).instantiate() as DreamScene
	dream.position = DREAM_ORIGIN
	dream.completed.connect(DreamManager.finish_dream)
	add_child(dream)
	player.dream_mode = true
	var spawn := dream.get_spawn_transform()
	player.set_pose(spawn.origin, spawn.basis.get_euler().y)
	dream.setup(player)


## Devuelve al jugador al cuerpo, que puede haberse movido de habitación mientras soñaba.
func _leave_dream() -> void:
	_free_dream()
	player.dream_mode = false
	var pose: Dictionary = GameState.get_value(GameState.FLAGS, PLAYER_POSE, {})
	var spawn := level.get_spawn_transform()
	var target: Vector3 = pose.get("position", spawn.origin)
	var yaw: float = pose.get("yaw", spawn.basis.get_euler().y)
	var room := ParasiteManager.get_room()
	if not pose.is_empty() and level.get_room_at(target + Vector3.UP * 0.1) != room:
		target = level.get_room_center(room)
	player.set_pose(target + Vector3.UP * 0.05, yaw, pose.get("pitch", 0.0))


func _free_dream() -> void:
	if dream != null:
		remove_child(dream)
		dream.queue_free()
		dream = null


func _store_pose() -> void:
	if not player.dream_mode:
		GameState.set_value(GameState.FLAGS, PLAYER_POSE, player.get_pose())


func _show_ending(victory: bool) -> void:
	_ending_shown = true
	hud.show_document(ENDINGS[victory][0], ENDINGS[victory][1])


func _on_document_closed() -> void:
	if _ending_shown and not director.get_ending().is_empty():
		director.start_new_game()
