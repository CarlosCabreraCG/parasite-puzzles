class_name DreamShapes
extends RefCounted
## Primitivas compartidas por las escenas oníricas.


static func material(color: Color, glow: float = 0.0) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.roughness = 0.8
	paint(result, color, glow)
	return result


static func paint(target: StandardMaterial3D, color: Color, glow: float = 0.0) -> void:
	target.albedo_color = color
	target.emission_enabled = glow > 0.0
	target.emission = color
	target.emission_energy_multiplier = glow


static func mesh(parent: Node3D, shape: Mesh, position: Vector3, look: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = shape
	instance.material_override = look
	instance.position = position
	parent.add_child(instance)
	return instance


static func box(parent: Node3D, position: Vector3, size: Vector3, look: Material) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return mesh(parent, shape, position, look)


static func sphere(parent: Node3D, position: Vector3, radius: float, look: Material) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius = radius
	shape.height = radius * 2.0
	return mesh(parent, shape, position, look)


## Cono o cilindro entre dos puntos locales.
static func limb(parent: Node3D, from: Vector3, to: Vector3, radius_from: float, radius_to: float,
		look: Material) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.bottom_radius = radius_from
	shape.top_radius = radius_to
	shape.height = from.distance_to(to)
	shape.radial_segments = 8
	var instance := mesh(parent, shape, (from + to) * 0.5, look)
	instance.quaternion = Quaternion(Vector3.UP, from.direction_to(to))
	return instance


static func solid_box(parent: Node3D, position: Vector3, size: Vector3, look: Material) -> StaticBody3D:
	var shape := BoxShape3D.new()
	shape.size = size
	var body := solid(parent, position, shape, DreamScene.LAYER_WORLD)
	box(body, Vector3.ZERO, size, look)
	return body


static func solid(parent: Node3D, position: Vector3, shape: Shape3D, layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = position
	body.collision_layer = layer
	body.collision_mask = 0
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	parent.add_child(body)
	return body


static func label(parent: Node3D, position: Vector3, text: String, height: float = 0.4) -> Label3D:
	var result := Label3D.new()
	result.text = text
	result.font_size = 64
	result.pixel_size = height / 64.0
	result.outline_size = 16
	result.position = position
	parent.add_child(result)
	return result


static func light(parent: Node3D, position: Vector3, color: Color, reach: float,
		energy: float = 2.0) -> OmniLight3D:
	var result := OmniLight3D.new()
	result.position = position
	result.light_color = color
	result.omni_range = reach
	result.light_energy = energy
	parent.add_child(result)
	return result
