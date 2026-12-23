extends DreamScene
## Duelo sin puzle: esquivar la embestida y proyectar un recuerdo luminoso cuando queda expuesta.

const FIRE_COOLDOWN := 0.5
const FIRE_RANGE := 60.0
const BEAM_SECONDS := 0.15

var duel := DuelLogic.new()

var _form: ParasiteForm
var _hitbox: StaticBody3D
var _telegraph: MeshInstance3D
var _beam: MeshInstance3D
var _hint: Label3D
var _cooldown := 0.0
var _beam_left := 0.0


func _build() -> void:
	_build_arena()
	_form = ParasiteForm.new()
	add_child(_form)
	var shape := SphereShape3D.new()
	shape.radius = 1.5
	_hitbox = DreamShapes.solid(self, Vector3.ZERO, shape, LAYER_DREAM_ENEMY)
	_telegraph = DreamShapes.box(self, Vector3.ZERO, Vector3(DuelLogic.HIT_RADIUS * 2.0, 0.03, 12),
			DreamShapes.material(Color(1.0, 0.2, 0.05), 1.0))
	_beam = DreamShapes.box(self, Vector3.ZERO, Vector3(0.08, 0.08, 1),
			DreamShapes.material(Color(1.0, 0.95, 0.7), 4.0))
	_beam.visible = false
	_hint = DreamShapes.label(self, Vector3.ZERO, "", 0.5)
	_hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	duel.state_changed.connect(_on_state_changed)
	duel.player_hit.connect(_on_player_hit)
	duel.damaged.connect(_on_damaged)
	_on_state_changed(duel.state)
	_place()


func _build_arena() -> void:
	var stone := DreamShapes.material(Color(0.2, 0.16, 0.26))
	var radius := DuelLogic.ARENA_RADIUS + 1.5
	var floor_shape := CylinderShape3D.new()
	floor_shape.radius = radius
	floor_shape.height = 0.5
	var floor_body := DreamShapes.solid(self, Vector3(0, -0.25, 0), floor_shape, LAYER_WORLD)
	var floor_mesh := CylinderMesh.new()
	floor_mesh.top_radius = radius
	floor_mesh.bottom_radius = radius * 0.7
	floor_mesh.height = 0.5
	DreamShapes.mesh(floor_body, floor_mesh, Vector3.ZERO, stone)
	for i in 10:
		var spot := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 10.0) * (radius + 2.5)
		DreamShapes.limb(self, spot + Vector3.DOWN * 3.0, spot * 0.8 + Vector3.UP * (6.0 + i % 3),
				0.7, 0.05, stone)
	DreamShapes.light(self, Vector3(0, 9, 0), Color(0.8, 0.6, 1.0), 24.0, 3.0)


func _begin() -> void:
	super()
	if not duel.is_destroyed():
		_notify("Esquiva la embestida. Cuando su núcleo se abra, proyéctale un recuerdo (clic).", 6.0)


func _advance(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_beam_left = maxf(_beam_left - delta, 0.0)
	_beam.visible = _beam_left > 0.0
	if not is_instance_valid(player) or duel.is_destroyed():
		return
	duel.advance(delta, to_local(player.global_position))
	_place()
	if Input.is_action_just_pressed(&"primary_action"):
		fire()


## Proyecta un recuerdo desde el centro de la cámara activa. Devuelve true si hiere al parásito.
func fire() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_instance_valid(player) or _cooldown > 0.0 or duel.is_destroyed():
		return false
	_cooldown = FIRE_COOLDOWN
	var from := camera.global_position
	var to := from - camera.global_basis.z * FIRE_RANGE
	var query := PhysicsRayQueryParameters3D.create(from, to, LAYER_WORLD | LAYER_DREAM_ENEMY)
	if player is CollisionObject3D:
		query.exclude = [(player as CollisionObject3D).get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	_show_beam(from + camera.global_basis * Vector3(0.25, -0.25, -0.5), hit.get("position", to))
	if hit.get("collider") != _hitbox:
		return false
	if duel.damage():
		return true
	_notify("La luz resbala: aún no está expuesta.", 2.0)
	return false


func _show_beam(from: Vector3, to: Vector3) -> void:
	if from.distance_to(to) < 0.1:
		return
	_beam_left = BEAM_SECONDS
	_beam.visible = true
	var up := Vector3.RIGHT if absf(from.direction_to(to).y) > 0.99 else Vector3.UP
	var stretch := Basis.from_scale(Vector3(1, 1, from.distance_to(to)))
	_beam.global_transform = Transform3D(Basis.looking_at(to - from, up) * stretch, (from + to) * 0.5)


func _place() -> void:
	var facing := duel.lunge_direction
	if duel.state == DuelLogic.State.STALK and is_instance_valid(player):
		var target := to_local(player.global_position) - duel.position
		facing = Vector3(target.x, 0, target.z)
	_form.position = duel.position
	if facing.length() > 0.01:
		_form.basis = Basis.looking_at(facing)
	_hitbox.position = duel.position + Vector3.UP * 1.6
	_hint.position = duel.position + Vector3.UP * 4.2
	_telegraph.visible = duel.state == DuelLogic.State.WARN
	_telegraph.position = duel.position + duel.lunge_direction * 6.0 + Vector3.UP * 0.03
	_telegraph.basis = Basis.looking_at(duel.lunge_direction)


func _on_state_changed(state: DuelLogic.State) -> void:
	match state:
		DuelLogic.State.STALK:
			_form.agitation = 1.0
			_form.set_look(Color(0.7, 0.2, 0.9), Color(0.25, 0.05, 0.3), 0.4, 0.0)
			_hint.text = "ACECHA"
		DuelLogic.State.WARN:
			_form.agitation = 3.5
			_form.set_look(Color(1.0, 0.35, 0.05), Color(1.0, 0.35, 0.05), 1.5, 0.2)
			_hint.text = "¡VA A EMBESTIR!"
		DuelLogic.State.LUNGE:
			_form.agitation = 6.0
			_form.set_look(Color(1.0, 0.05, 0.05), Color(1.0, 0.05, 0.05), 2.0, 0.0)
			_hint.text = ""
		DuelLogic.State.EXPOSED:
			_form.agitation = 0.4
			_form.set_look(Color(0.3, 0.3, 0.35), Color(0.6, 1.0, 1.0), 5.0, 1.0)
			_hint.text = "EXPUESTA"
		DuelLogic.State.DESTROYED:
			_form.visible = false
			_hitbox.collision_layer = 0
			_hint.text = ""


func _on_player_hit() -> void:
	return_player_to_start()
	_notify("Te atraviesa y te arrastra al principio del recuerdo.")


func _on_damaged(health: int) -> void:
	if health > 0:
		_notify("La forma se resquebraja. Quedan %d." % health)
	else:
		_notify("Se deshace. Tu cuerpo vuelve a ser tuyo.")
		_succeed(2.0)


func _save_state() -> Dictionary:
	return duel.to_dict()


func _load_state(state: Dictionary) -> void:
	_form.visible = true
	_hitbox.collision_layer = LAYER_DREAM_ENEMY
	duel.from_dict(state)
	_place()
	if duel.is_destroyed():
		_succeed()
