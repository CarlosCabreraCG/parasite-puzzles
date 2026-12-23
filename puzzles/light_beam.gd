class_name LightBeam
extends Node3D
## Emisor de luz: sigue el haz por los espejos y activa la entrada del receptor cuando lo alcanza.
## Origen en el suelo; emite hacia +Z a la altura `height`. Muros y cajas lo cortan; las personas no.

const EMITTER_MODEL := preload("res://assets/models/light_emitter.glb")
const RECEIVER_MODEL := preload("res://assets/models/light_receiver.glb")
const CHECK_SECONDS := 0.1
const MAX_BOUNCES := 8
const MAX_LENGTH := 40.0
const BEAM_RADIUS := 0.012
const BLOCKING_MASK := 1 | 8  # world, movable
const COLOR := Color(1.0, 0.35, 0.2)

var mechanism_id: StringName
var component_id: StringName
var height := 0.45
var receiver: StaticBody3D

var _wait := 0.0
var _reached := false
var _segments: Array[MeshInstance3D] = []
var _material := StandardMaterial3D.new()
var _body: StaticBody3D


## El receptor queda como hermano: se coloca con su propia posición y mira a +Z.
static func create(mechanism: StringName, component: StringName, beam_height: float) -> LightBeam:
	var beam := LightBeam.new()
	beam.name = "LightBeam"
	beam.mechanism_id = mechanism
	beam.component_id = component
	beam.height = beam_height
	beam.receiver = _create_body(RECEIVER_MODEL, "LightReceiver")
	return beam


func _ready() -> void:
	_body = _create_body(EMITTER_MODEL, "Emitter")
	add_child(_body)
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.albedo_color = COLOR
	_material.emission_enabled = true
	_material.emission = COLOR
	_material.emission_energy_multiplier = 3.0


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = CHECK_SECONDS
	var points := trace()
	_draw(points)
	# En el cliente online el estado llega del anfitrión.
	if not GameState.read_only and PuzzleManager.has_mechanism(mechanism_id) \
			and PuzzleManager.is_component_active(mechanism_id, component_id) != _reached:
		PuzzleManager.set_input(mechanism_id, component_id, _reached)


## Puntos globales por los que pasa el haz ahora mismo.
func trace() -> PackedVector3Array:
	var at := to_global(Vector3.UP * height)
	var direction := global_basis.z.normalized()
	var points := PackedVector3Array([at])
	var exclude: Array[RID] = [_body.get_rid()]
	var space := get_world_3d().direct_space_state
	_reached = false
	for _i in MAX_BOUNCES:
		var query := PhysicsRayQueryParameters3D.create(at, at + direction * MAX_LENGTH, BLOCKING_MASK, exclude)
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			points.append(at + direction * MAX_LENGTH)
			break
		var mirror := hit["collider"] as LightMirror
		if mirror == null:
			points.append(hit["position"])
			_reached = hit["collider"] == receiver
			break
		at = Vector3(mirror.global_position.x, at.y, mirror.global_position.z)
		points.append(at)
		direction = mirror.reflect(direction)
		exclude = [mirror.get_rid()]
	return points


func _draw(points: PackedVector3Array) -> void:
	for i in maxi(_segments.size(), points.size() - 1):
		if i >= _segments.size():
			_segments.append(_create_segment())
		var segment := _segments[i]
		segment.visible = i < points.size() - 1
		if not segment.visible:
			continue
		var offset := points[i + 1] - points[i]
		var length := maxf(offset.length(), 0.001)
		# La malla mide 1 m en Y.
		var up := offset / length
		var side := up.cross(Vector3.UP).normalized()
		segment.global_transform = Transform3D(Basis(side, up * length, side.cross(up)),
				points[i] + offset * 0.5)


func _create_segment() -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = BEAM_RADIUS
	mesh.bottom_radius = BEAM_RADIUS
	mesh.height = 1.0
	mesh.radial_segments = 6
	mesh.rings = 0
	mesh.material = _material
	var segment := MeshInstance3D.new()
	segment.mesh = mesh
	segment.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	segment.top_level = true
	add_child(segment)
	return segment


static func _create_body(model: PackedScene, body_name: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_mask = 0
	body.add_child(model.instantiate())
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.36, 0.7, 0.36)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.35
	body.add_child(collision)
	return body
