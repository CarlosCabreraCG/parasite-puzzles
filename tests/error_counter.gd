class_name ErrorCounter
extends Logger
## Cuenta errores de motor y de script para que ninguna prueba pase con errores ocultos.

var _count := 0
var _mutex := Mutex.new()


func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
		_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
	if error_type == ERROR_TYPE_WARNING:
		return
	_mutex.lock()
	_count += 1
	_mutex.unlock()


func take() -> int:
	_mutex.lock()
	var result := _count
	_count = 0
	_mutex.unlock()
	return result
