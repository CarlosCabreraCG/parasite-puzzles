extends DreamScene
## Un laboratorio que se repite y se deforma. Solo la puerta que dice la verdad deja avanzar.
## La réplica de la puerta de descontaminación imita en vivo a la del mundo físico.

const DOOR_X: Array[float] = [-5.0, 0.0, 5.0]
const WALL_Z := -6.0
const REPLICA_OPEN := Color(0.2, 1.0, 0.5)
const REPLICA_CLOSED := Color(1.0, 0.2, 0.15)

var puzzle := MemoryPuzzle.new()

var _question: Label3D
var _door_labels: Array[Label3D] = []
var _barriers: Array[StaticBody3D] = []
var _leaves: Array[MeshInstance3D] = []
var _replica_material := DreamShapes.material(REPLICA_CLOSED, 0.5)
var _replica_light: OmniLight3D
var _replica_label: Label3D
var _furniture: Node3D


func _enter_tree() -> void:
	super()
	EventBus.door_changed.connect(_on_door_changed)


func _exit_tree() -> void:
	EventBus.door_changed.disconnect(_on_door_changed)
	super()


func is_decon_open() -> bool:
	var door: Dictionary = GameState.get_value(GameState.DOORS, Ids.DOOR_DECON, {})
	return door.get("open", false)


func _build() -> void:
	var tile := DreamShapes.material(Color(0.45, 0.5, 0.58))
	var wall := DreamShapes.material(Color(0.3, 0.34, 0.45))
	DreamShapes.solid_box(self, Vector3(0, -0.25, -1), Vector3(18, 0.5, 20), tile)
	DreamShapes.light(self, Vector3(0, 5, 2), Color(0.8, 0.9, 1.0), 16.0, 1.5)
	DreamShapes.solid_box(self, Vector3(9, 2.5, 0), Vector3(0.4, 5, 12), wall)
	# Pared frontal con tres huecos de 2 m.
	for span: Vector2 in [Vector2(-9, -6), Vector2(-4, -1), Vector2(1, 4), Vector2(6, 9)]:
		DreamShapes.solid_box(self, Vector3((span.x + span.y) * 0.5, 2, WALL_Z),
				Vector3(span.y - span.x, 4, 0.4), wall)
	DreamShapes.solid_box(self, Vector3(0, 3.5, WALL_Z), Vector3(18, 1, 0.38), wall)
	_question = DreamShapes.label(self, Vector3(0, 5.2, WALL_Z), "", 0.75)
	for door in DOOR_X.size():
		_build_door(door)
	_build_replica()
	_build_furniture()
	_refresh()


func _build_door(door: int) -> void:
	var x := DOOR_X[door]
	var title := DreamShapes.label(self, Vector3(x, 3.5, WALL_Z + 0.25), "", 0.36)
	title.width = 700
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_door_labels.append(title)
	_barriers.append(DreamShapes.solid_box(self, Vector3(x, 1.5, WALL_Z), Vector3(2, 3, 0.2),
			DreamShapes.material(Color(0.6, 0.1, 0.1), 0.6)))
	var area := Area3D.new()
	area.name = "Door%d" % door
	area.position = Vector3(x, 1.5, WALL_Z - 1.5)
	area.collision_layer = 0
	area.collision_mask = LAYER_PLAYER
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.4, 3, 1)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	area.add_child(collider)
	add_child(area)
	area.body_entered.connect(_on_door_entered.bind(door))


func _build_replica() -> void:
	var replica := Node3D.new()
	replica.position = Vector3(-8.7, 0, 0)
	replica.rotation.y = PI * 0.5
	add_child(replica)
	var frame := DreamShapes.material(Color(0.15, 0.17, 0.22))
	DreamShapes.box(replica, Vector3(-2.6, 2, 0), Vector3(0.5, 4, 0.6), frame)
	DreamShapes.box(replica, Vector3(2.6, 2, 0), Vector3(0.5, 4, 0.6), frame)
	DreamShapes.box(replica, Vector3(0, 4.1, 0), Vector3(5.7, 0.4, 0.6), frame)
	for side: float in [-1.0, 1.0]:
		_leaves.append(DreamShapes.box(replica, Vector3(side * 1.15, 2, 0), Vector3(2.3, 4, 0.2),
				_replica_material))
	_replica_label = DreamShapes.label(replica, Vector3(0, 5.0, 0), "", 0.45)
	_replica_light = DreamShapes.light(replica, Vector3(0, 2.5, 1.5), REPLICA_CLOSED, 9.0)


func _build_furniture() -> void:
	_furniture = Node3D.new()
	add_child(_furniture)
	var metal := DreamShapes.material(Color(0.5, 0.55, 0.62))
	var glass := DreamShapes.material(Color(0.3, 0.8, 0.7), 0.8)
	for spot: Vector3 in [Vector3(-4.5, 5.5, 2), Vector3(4.5, 6.2, 3), Vector3(6.5, 4.8, -3),
			Vector3(-2, 7.2, -2)]:
		var table := Node3D.new()
		table.position = spot
		_furniture.add_child(table)
		DreamShapes.box(table, Vector3.ZERO, Vector3(2.2, 0.12, 1.1), metal)
		for leg: Vector2 in [Vector2(-1, -0.45), Vector2(1, -0.45), Vector2(-1, 0.45), Vector2(1, 0.45)]:
			DreamShapes.box(table, Vector3(leg.x, -0.45, leg.y), Vector3(0.08, 0.9, 0.08), metal)
		DreamShapes.sphere(table, Vector3(0.4, 0.25, 0), 0.2, glass)


func _on_door_entered(body: Node3D, door: int) -> void:
	if body == player:
		_choose.call_deferred(door)


func _choose(door: int) -> void:
	if not is_instance_valid(player):
		return
	match puzzle.choose(door, {MemoryPuzzle.FACT_DECON_OPEN: is_decon_open()}):
		MemoryPuzzle.Result.IGNORED:
			return
		MemoryPuzzle.Result.WRONG:
			_notify("Eso no fue así. El recuerdo se deshace.")
		MemoryPuzzle.Result.CORRECT:
			_notify("Sí. Así fue.")
		MemoryPuzzle.Result.SOLVED:
			_notify("Recuerdas quién eres. Despiertas.")
			_succeed()
	return_player_to_start()
	_refresh()


func _advance(delta: float) -> void:
	if puzzle.penalty > 0.0:
		puzzle.advance(delta)
		if puzzle.penalty <= 0.0:
			_refresh()


func _refresh() -> void:
	var blocked := puzzle.penalty > 0.0 or puzzle.is_solved()
	_question.text = puzzle.get_question()
	var texts := puzzle.get_doors()
	for door in DOOR_X.size():
		_door_labels[door].text = texts[door] if door < texts.size() else ""
		_barriers[door].visible = blocked
		_barriers[door].collision_layer = LAYER_WORLD if blocked else 0
	for i in _furniture.get_child_count():
		var table := _furniture.get_child(i) as Node3D
		table.rotation = Vector3(0.25 + puzzle.step * 0.7, i * 1.3, (i - 1.5) * 0.3 * (puzzle.step + 1))
	_refresh_replica()


func _refresh_replica() -> void:
	var open := is_decon_open()
	var color := REPLICA_OPEN if open else REPLICA_CLOSED
	for i in _leaves.size():
		_leaves[i].position.x = (-1.0 if i == 0 else 1.0) * (2.1 if open else 1.15)
		_leaves[i].scale.x = 0.2 if open else 1.0
	DreamShapes.paint(_replica_material, color, 0.5)
	_replica_light.light_color = color
	_replica_label.text = "DESCONTAMINACIÓN\n" + ("— abierta —" if open else "— cerrada —")
	_replica_label.modulate = color


func _on_door_changed(door_id: StringName) -> void:
	if door_id == Ids.DOOR_DECON:
		_refresh_replica()


func _save_state() -> Dictionary:
	return puzzle.to_dict()


func _load_state(state: Dictionary) -> void:
	puzzle.from_dict(state)
	_refresh()
	if puzzle.is_solved():
		_succeed()
