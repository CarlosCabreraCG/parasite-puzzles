class_name PauseMenu
extends ModalPanel
## Menú de pausa. Detiene el árbol mientras está abierto.

var save_path := SaveManager.DEFAULT_PATH

@onready var _load_button: Button = %LoadButton
@onready var _message: Label = %Message


func _ready() -> void:
	close_on_world_change = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	super._ready()
	(%ContinueButton as Button).pressed.connect(close)
	(%SaveButton as Button).pressed.connect(save)
	_load_button.pressed.connect(load_saved)
	(%QuitButton as Button).pressed.connect(func() -> void: get_tree().quit())


func _exit_tree() -> void:
	if visible:
		get_tree().paused = false
	super._exit_tree()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and not ModalStack.is_open():
		get_viewport().set_input_as_handled()
		open()


func open() -> void:
	_message.text = ""
	_load_button.disabled = not FileAccess.file_exists(save_path)
	get_tree().paused = true
	_show_modal()


func close() -> void:
	if not visible:
		return
	get_tree().paused = false
	super.close()


func save() -> Error:
	var error := SaveManager.save_game(save_path)
	match error:
		OK:
			_message.text = "Partida guardada."
		ERR_BUSY:
			_message.text = "Ahora no puedes guardar."
		_:
			_message.text = "No se pudo guardar (%s)." % error_string(error)
	_load_button.disabled = not FileAccess.file_exists(save_path)
	return error


func load_saved() -> Error:
	var error := SaveManager.load_game(save_path)
	if error == OK:
		close()
		EventBus.notification_requested.emit("Partida cargada.", 2.0)
	else:
		_message.text = "No se pudo cargar (%s)." % error_string(error)
	return error
