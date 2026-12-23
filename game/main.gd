class_name GameMain
extends Node3D
## Une las escenas: nivel, jugador, interfaz y sueño activo. Las reglas están en GameDirector.

const DREAM_ORIGIN := Vector3(0, 300, 0)
const ENDINGS := {
	true: ["Contención lograda", "La puerta de descontaminación aguantó toda la noche. En el metal hay marcas de tus propias uñas.\n\nSigue dentro de ti. Pero hoy no ha salido.\n\n(Cierra para empezar otra partida.)"],
	false: ["Ha llegado", "Mientras soñabas, tus piernas cruzaron la última puerta. Ya no necesita que despiertes.\n\n(Cierra para empezar otra partida.)"],
}
const PARASITE_ENDINGS := {
	true: ["Contenido", "La puerta de descontaminación aguantó. Sigues dentro, detrás de sus ojos.\n\n(El anfitrión puede empezar otra partida.)"],
	false: ["Has llegado", "Sus piernas cruzaron la última puerta por ti. Ya no necesitas que duerma.\n\n(El anfitrión puede empezar otra partida.)"],
}
const HUNT_SCENE := "res://scenes/multiplayer/dream_hunt.tscn"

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
	if SessionManager.is_client():
		_ready_as_parasite()
		return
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
	if SessionManager.is_host():
		_add_online_link()
		if not autosave_path.is_empty():
			autosave_path = SessionManager.AUTOSAVE_PATH
	director.autosave_path = autosave_path
	director.start_new_game()


## Cliente online: conduce al parásito y solo refleja el mundo del anfitrión.
func _ready_as_parasite() -> void:
	player.actor = Ids.PARASITE
	director.session_ready.connect(_on_session_ready)
	director.ended.connect(_show_ending)
	_add_online_link()
	Synchronization.request_world()


func _add_online_link() -> void:
	var link := OnlineLink.new()
	link.name = "OnlineLink"
	link.main = self
	add_child(link)


func _physics_process(_delta: float) -> void:
	if player.dream_mode or SessionManager.is_client():
		return
	var room := level.get_room_at(player.global_position)
	if not room.is_empty() and room != ParasiteManager.get_room():
		ParasiteManager.set_room(room)


func _on_session_ready() -> void:
	_ending_shown = false
	_leave_dream()
	var active := DreamManager.get_active_dream()
	if SessionManager.is_client():
		if ConsciousnessManager.get_host() == Ids.SCIENTIST:
			_enter_scene(HUNT_SCENE)
	elif not active.is_empty():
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
	_enter_scene(DreamManager.get_scene_path(dream_id))
	dream.completed.connect(DreamManager.finish_dream)


func _enter_scene(path: String) -> void:
	_free_dream()
	dream = (load(path) as PackedScene).instantiate() as DreamScene
	dream.position = DREAM_ORIGIN
	add_child(dream)
	player.dream_mode = true
	var spawn := dream.get_spawn_transform()
	player.set_pose(spawn.origin, spawn.basis.get_euler().y)
	dream.setup(player)


## Devuelve al jugador al cuerpo, que puede haberse movido de habitación mientras soñaba.
func _leave_dream() -> void:
	_free_dream()
	player.dream_mode = false
	var pose := BodyPose.resolve()
	player.set_pose(pose["position"], pose["yaw"], pose["pitch"])


func _free_dream() -> void:
	if dream != null:
		remove_child(dream)
		dream.queue_free()
		dream = null


func _store_pose() -> void:
	if not player.dream_mode:
		BodyPose.store(player.get_pose())


func _show_ending(victory: bool) -> void:
	_ending_shown = true
	var texts: Array = (PARASITE_ENDINGS if SessionManager.is_client() else ENDINGS)[victory]
	hud.show_document(texts[0], texts[1])


func _on_document_closed() -> void:
	if not SessionManager.is_client() and _ending_shown and not director.get_ending().is_empty():
		director.start_new_game()
