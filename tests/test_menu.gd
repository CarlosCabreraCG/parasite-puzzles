extends TestCase
## Menú principal y pausa en online. Todo servidor de prueba escucha solo en 127.0.0.1.

const MENU := preload("res://ui/main_menu.tscn")
const MAIN := preload("res://scenes/main.tscn")

var _port := 30000 + OS.get_process_id() % 20000


func before_each() -> void:
	NetworkManager.bind_address = "127.0.0.1"


func after_each() -> void:
	SessionManager.end_session()
	NetworkManager.bind_address = "*"


func _open_menu() -> MainMenu:
	var menu := MENU.instantiate() as MainMenu
	add_child(menu)
	return menu


func test_menu_is_the_main_scene() -> void:
	check_eq(ProjectSettings.get_setting("application/run/main_scene"), "res://ui/main_menu.tscn", "escena")
	var menu := _open_menu()
	for button: String in ["SoloButton", "HostButton", "JoinButton", "QuitButton"]:
		check(menu.get_node("%" + button) is Button, button)
	check(not NetworkManager.is_online(), "abrir el menú no abre la red")


func test_join_rejects_bad_address() -> void:
	var menu := _open_menu()
	for address: String in ["", "ejemplo.com", "1.2.3"]:
		(menu.get_node("%Address") as LineEdit).text = address
		menu.join()
		check(menu.get_message().contains("IP válida"), "mensaje para '%s'" % address)
		check(not NetworkManager.is_online(), "sin conexión")


func test_join_can_fail_and_retry() -> void:
	var menu := _open_menu()
	(menu.get_node("%Port") as SpinBox).value = _port
	menu.join()
	check(NetworkManager.is_client(), "conectando")
	check((menu.get_node("%JoinButton") as Button).disabled, "espera")
	NetworkManager._fail_join("motivo")
	check_eq(menu.get_message(), "motivo", "motivo visible")
	check(not (menu.get_node("%JoinButton") as Button).disabled, "se puede reintentar")
	check(not NetworkManager.is_online(), "desconectado")


func test_menu_shows_why_the_session_ended() -> void:
	SessionManager.end_message = "Se perdió la conexión"
	check_eq(_open_menu().get_message(), "Se perdió la conexión", "mensaje")
	check_eq(SessionManager.end_message, "", "se muestra una vez")


func test_hosting_never_pauses_the_shared_world() -> void:
	check_eq(SessionManager.host_game(_port), OK, "servidor en loopback")
	var main := MAIN.instantiate() as GameMain
	main.autosave_path = ""
	(main.get_node("Player") as FirstPersonController).capture_mouse = false
	add_child(main)
	await get_tree().physics_frame
	var pause := main.get_node("PauseMenu") as PauseMenu
	pause.open()
	check(pause.visible and not get_tree().paused, "menú abierto sin detener el mundo")
	check_eq(pause.save_path, SessionManager.SAVE_PATH, "guardado aparte")
	check(SessionManager.SAVE_PATH != SaveManager.DEFAULT_PATH, "archivo distinto")
	check(pause.has_node("Center/Box/MenuButton"), "volver al menú")
	pause.close()
	check_eq(main.autosave_path, "", "sin autoguardado en pruebas")
	remove_child(main)
	main.queue_free()
	await get_tree().process_frame


func test_solo_scene_has_no_online_parts() -> void:
	var main := MAIN.instantiate() as GameMain
	main.autosave_path = ""
	(main.get_node("Player") as FirstPersonController).capture_mouse = false
	add_child(main)
	await get_tree().physics_frame
	check(not main.has_node("OnlineLink"), "sin enlace online")
	(main.get_node("PauseMenu") as PauseMenu).open()
	check(get_tree().paused, "la pausa individual sigue deteniendo el juego")
	(main.get_node("PauseMenu") as PauseMenu).close()
	check(not NetworkManager.is_online(), "sin red")
	remove_child(main)
	main.queue_free()
