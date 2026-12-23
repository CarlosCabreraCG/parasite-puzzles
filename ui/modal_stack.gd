class_name ModalStack
extends RefCounted
## Paneles abiertos. Mientras haya alguno, el ratón es visible y el jugador no recibe entrada.

static var _stack: Array[Node] = []
static var _resume_mouse_mode := Input.MOUSE_MODE_VISIBLE


static func is_open() -> bool:
	return not _stack.is_empty()


static func is_top(panel: Node) -> bool:
	return is_open() and _stack.back() == panel


static func push(panel: Node) -> void:
	if panel in _stack:
		return
	if _stack.is_empty():
		_resume_mouse_mode = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_stack.append(panel)


static func pop(panel: Node) -> void:
	if panel not in _stack:
		return
	_stack.erase(panel)
	if _stack.is_empty():
		Input.mouse_mode = _resume_mouse_mode


## Aplica el modo ahora o, si hay paneles abiertos, al cerrar el último.
static func request_mouse_mode(mode: Input.MouseMode) -> void:
	if is_open():
		_resume_mouse_mode = mode
	else:
		Input.mouse_mode = mode
