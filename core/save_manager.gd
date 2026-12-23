extends Node
## Serializa GameState a JSON conservando tipos nativos y sin permitir objetos.

## Se emite antes de escribir para que los sistemas vuelquen estado transitorio (p. ej. transforms).
signal about_to_save

const VERSION := 1
const DEFAULT_PATH := "user://savegame.json"


func save_game(path: String = DEFAULT_PATH) -> Error:
	if GameState.read_only:
		return ERR_UNAUTHORIZED
	if ConsciousnessManager.is_transitioning:
		return ERR_BUSY
	flush()
	var text := JSON.stringify({"version": VERSION, "state": JSON.from_native(GameState.to_dict())})
	var temp_path := path + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var written := file.store_string(text)
	file.close()
	if not written:
		return ERR_FILE_CANT_WRITE
	return DirAccess.rename_absolute(temp_path, path)


## Vuelca a GameState el estado transitorio sin escribir en disco.
func flush() -> void:
	about_to_save.emit()


func load_game(path: String = DEFAULT_PATH) -> Error:
	if GameState.read_only:
		return ERR_UNAUTHORIZED
	if not FileAccess.file_exists(path):
		return ERR_FILE_NOT_FOUND
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return ERR_FILE_CORRUPT
	if int(json.data.get("version", 0)) != VERSION:
		return ERR_FILE_UNRECOGNIZED
	var state: Variant = JSON.to_native(json.data.get("state"))
	if not state is Dictionary:
		return ERR_FILE_CORRUPT
	GameState.from_dict(state)
	return OK
