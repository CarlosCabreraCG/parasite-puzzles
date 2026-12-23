extends DreamScene
## Un circuito flotante: el poema del cielo da el orden en que la corriente recorre los componentes.

const NAMES: Array[String] = ["BATERÍA", "FUSIBLE", "INTERRUPTOR", "RELÉ", "LÁMPARA"]
const POEM := "Nace donde se guarda el rayo.\nCruza a quien arde para salvar a los demás.\n" \
		+ "Espera la mano que decide.\nDespierta a quien repite las órdenes.\nY muere convertida en luz."
## Isla que ocupa cada nodo; las islas rodean el centro cada 60 grados desde la izquierda.
const SLOTS: Array[int] = [3, 0, 2, 4, 1]
const RING_RADIUS := 11.0

const COLOR_OFF := Color(0.25, 0.35, 0.6)
const COLOR_LIT := Color(0.3, 1.0, 0.8)
const COLOR_ERROR := Color(1.0, 0.15, 0.1)

var puzzle := CircuitPuzzle.new()

var _interactables: Array[Interactable] = []
var _materials: Array[StandardMaterial3D] = []
var _links: Array[MeshInstance3D] = []
var _poem: Label3D


func get_node_position(node: int) -> Vector3:
	var angle := deg_to_rad(120.0 - SLOTS[node] * 60.0)
	return Vector3.FORWARD.rotated(Vector3.UP, angle) * RING_RADIUS


func _build() -> void:
	var stone := DreamShapes.material(Color(0.22, 0.24, 0.36))
	DreamShapes.solid_box(self, Vector3(0, -0.25, 0), Vector3(9, 0.5, 9), stone)
	DreamShapes.light(self, Vector3(0, 6, 0), Color(0.6, 0.7, 1.0), 18.0)
	_poem = DreamShapes.label(self, Vector3(0, 11, -17), "EL CAMINO DE LA CORRIENTE\n\n" + POEM, 0.85)
	for node in CircuitPuzzle.NODE_COUNT:
		_build_node(node, stone)
	for node in CircuitPuzzle.NODE_COUNT - 1:
		var from := get_node_position(node) + Vector3.UP * 4.5
		var to := get_node_position(node + 1) + Vector3.UP * 4.5
		_links.append(DreamShapes.limb(self, from, to, 0.06, 0.06, DreamShapes.material(COLOR_LIT, 3.0)))
	_refresh()


func _build_node(node: int, stone: Material) -> void:
	var center := get_node_position(node)
	DreamShapes.solid_box(self, center + Vector3.DOWN * 0.25, Vector3(5, 0.5, 5), stone)
	var bridge := DreamShapes.solid_box(self, center * 0.5 + Vector3.DOWN * 0.26,
			Vector3(2.2, 0.5, RING_RADIUS), stone)
	bridge.rotation.y = atan2(center.x, center.z)

	var shape := SphereShape3D.new()
	shape.radius = 0.6
	var body := DreamShapes.solid(self, center + Vector3.UP * 1.5, shape,
			LAYER_WORLD | LAYER_INTERACTABLE)
	body.name = "Node%d" % node
	var look := DreamShapes.material(COLOR_OFF, 0.4)
	_materials.append(look)
	DreamShapes.sphere(body, Vector3.ZERO, 0.6, look)
	var title := DreamShapes.label(body, Vector3.UP * 1.3, NAMES[node], 0.55)
	title.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	var interactable := Interactable.new()
	interactable.prompt = "Encender: %s" % NAMES[node].to_lower()
	interactable.interacted.connect(func(_actor: StringName) -> void: _activate(node))
	body.add_child(interactable)
	_interactables.append(interactable)


func _activate(node: int) -> void:
	match puzzle.activate(node):
		CircuitPuzzle.Result.IGNORED:
			return
		CircuitPuzzle.Result.WRONG:
			_notify("La corriente se pierde. El circuito tarda en volver a soñar.")
		CircuitPuzzle.Result.SOLVED:
			_notify("La lámpara te despierta.")
			_succeed()
	_refresh()


func _advance(delta: float) -> void:
	if puzzle.penalty > 0.0:
		puzzle.advance(delta)
		if puzzle.penalty <= 0.0:
			_refresh()


func _refresh() -> void:
	var failing := puzzle.penalty > 0.0
	for node in CircuitPuzzle.NODE_COUNT:
		var lit := puzzle.is_lit(node)
		_interactables[node].enabled = not lit and not failing
		DreamShapes.paint(_materials[node],
				COLOR_ERROR if failing else COLOR_LIT if lit else COLOR_OFF, 2.5 if lit else 0.4)
	for i in _links.size():
		_links[i].visible = puzzle.is_lit(i + 1)
	_poem.modulate = COLOR_ERROR if failing else Color.WHITE


func _save_state() -> Dictionary:
	return puzzle.to_dict()


func _load_state(state: Dictionary) -> void:
	puzzle.from_dict(state)
	_refresh()
	if puzzle.is_solved():
		_succeed()
