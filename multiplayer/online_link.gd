class_name OnlineLink
extends Node
## Une la escena principal con la partida online. Solo existe en online: GameMain la añade como hija.

const MENU_SCENE := "res://ui/main_menu.tscn"
const PARASITE_OBJECTIVE := "Lleva el cuerpo hasta la sala de aislamiento"
const HUNT_HINT := "Alcanza al científico que huye. Corre con [Mayús] y rodea lo que deja caer."
const BODY_HINT := "El cuerpo es tuyo hasta que despierte. [E] abre o fuerza las puertas."

var main: GameMain

var _hud := OnlineHud.new()


func _ready() -> void:
	add_child(_hud)
	_setup_pause_menu()
	SessionManager.ended.connect(_on_session_ended)
	if SessionManager.is_client():
		_setup_client()
	else:
		SessionManager.parasite_presence_changed.connect(_show_presence)
		_hud.set_status("Esperando al jugador parásito en el puerto %d. Mientras, actúa su instinto."
				% NetworkManager.port)
	if not NetworkManager.is_online():
		return_to_menu.call_deferred()


func _physics_process(_delta: float) -> void:
	if not SessionManager.is_client() or ConsciousnessManager.is_transitioning:
		return
	var player := main.player
	var pose := player.get_pose()
	if not player.dream_mode:
		if ConsciousnessManager.can_act(Ids.PARASITE):
			Synchronization.submit_pose(false, pose["position"], pose["yaw"], pose["pitch"])
	elif main.dream != null:
		Synchronization.submit_pose(true, main.dream.to_local(pose["position"]), pose["yaw"], pose["pitch"])


func return_to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)


## En online nadie puede detener el mundo del otro.
func _setup_pause_menu() -> void:
	var pause := main.get_node("PauseMenu") as PauseMenu
	pause.save_path = SessionManager.SAVE_PATH
	pause.opened.connect(func() -> void: get_tree().paused = false)
	var button := Button.new()
	button.name = "MenuButton"
	button.text = "Volver al menú"
	button.pressed.connect(return_to_menu)
	pause.get_node("Center/Box").add_child(button)
	if SessionManager.is_client():
		(pause.get_node("%SaveButton") as Button).hide()
		(pause.get_node("%LoadButton") as Button).hide()


func _setup_client() -> void:
	var controls := ParasiteControls.new()
	controls.player = main.player
	controls.prompt_changed.connect(_hud.set_prompt)
	add_child(controls)
	# El científico es el único que puede modificar mecanismos.
	(main.hud.get_node("%BuildHint") as Control).hide()
	main.director.session_ready.connect(_refresh_client)
	Synchronization.pose_corrected.connect(_on_pose_corrected)
	Synchronization.action_answered.connect(_on_action_answered)
	EventBus.objective_changed.connect(
			func(_id: StringName, _status: StringName) -> void: _show_objective())
	EventBus.host_change_started.connect(_on_host_change_started)
	EventBus.parasite_task_started.connect(_on_task_started)
	EventBus.parasite_task_finished.connect(
			func(_target: StringName, _action: StringName, _ok: bool) -> void: _hud.hide_task())
	EventBus.parasite_ability_unlocked.connect(_on_ability_unlocked)


func _refresh_client() -> void:
	_show_objective()
	_hud.hide_task()
	main.hud.set_pursuit(0.0)
	var awake := ConsciousnessManager.get_host() == Ids.PARASITE
	_hud.set_status(BODY_HINT if awake else HUNT_HINT)


func _show_objective() -> void:
	main.hud.set_objective_text(PARASITE_OBJECTIVE)


func _on_host_change_started(_from: StringName, to: StringName, _reason: StringName) -> void:
	_hud.hide_task()
	var text := "Tomas el control…" if to == Ids.PARASITE else "Te arranca del cuerpo…"
	(main.hud.get_node("%FadeText") as Label).text = text


func _on_task_started(_target: StringName, action: StringName, duration: float) -> void:
	if action == Ids.ACTION_BYPASS:
		_hud.show_task("Forzando la puerta. No te alejes.", duration)


func _on_action_answered(_target: StringName, _action: StringName, accepted: bool) -> void:
	if not accepted:
		EventBus.notification_requested.emit("La puerta no cede.", 2.0)


func _on_ability_unlocked(ability_id: StringName) -> void:
	EventBus.notification_requested.emit(
			ParasiteManager.progression.get_data(ability_id).description, ParasiteManager.THOUGHT_SECONDS)


func _on_pose_corrected(in_dream: bool, position: Vector3) -> void:
	var player := main.player
	if in_dream != player.dream_mode or (in_dream and main.dream == null):
		return
	player.global_position = main.dream.to_global(position) if in_dream else position
	player.velocity = Vector3.ZERO


func _show_presence(present: bool) -> void:
	_hud.set_status("" if present else "Sin jugador parásito: vuelve a actuar su instinto.")
	EventBus.notification_requested.emit(
			"Alguien más ha despertado dentro de ti." if present else "La otra voz se ha callado.", 5.0)


func _on_session_ended(_message: String) -> void:
	return_to_menu.call_deferred()
