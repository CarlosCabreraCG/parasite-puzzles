class_name RoomBuilder
extends RefCounted
## Muros, suelos y muebles con colisión de caja. Cada habitación levanta sus muros hacia dentro de su planta, de modo que
## dos habitaciones contiguas comparten borde sin solaparse.

const WALL_THICKNESS := 0.1
const CEILING_GROUP := &"facility_ceiling"
const WALL_SHADER := preload("res://assets/materials/wall.gdshader")
const TILES_SHADER := preload("res://assets/materials/tiles.gdshader")
const CEILING_COLOR := Color(0.6, 0.6, 0.6)


## openings: centros de los huecos de puerta sobre los bordes, en coordenadas del padre.
static func build_room(room_id: StringName, data: Dictionary, openings: Array[Vector3]) -> StaticBody3D:
	var rect: Rect2 = data["rect"]
	var color: Color = data["color"]
	var height: float = data.get("height", FacilityLayout.WALL_HEIGHT)
	var body := StaticBody3D.new()
	body.name = room_id
	body.collision_mask = 0
	var center := Vector3(rect.get_center().x, 0, rect.get_center().y)
	var slab := Vector3(rect.size.x, 0.2, rect.size.y)
	var floor_at := center + Vector3.DOWN * 0.1
	add_box(body, "Suelo", slab, floor_at,
			_tiles_material(color.lerp(Color(0.5, 0.5, 0.5), 0.4).darkened(0.35), floor_at, data.get("tile", 1.0)))
	var ceiling_at := center + Vector3.UP * (height + 0.1)
	var ceiling := add_box(body, "Techo", slab, ceiling_at, _tiles_material(CEILING_COLOR, ceiling_at, 0.6))
	ceiling.add_to_group(CEILING_GROUP)
	var inset := WALL_THICKNESS * 0.5
	for z: float in [rect.position.y, rect.end.y]:
		var line := z + (inset if z == rect.position.y else -inset)
		_build_wall(body, rect.position.x, rect.end.x, line, false,
				_offsets_on(openings, z, false), color, height)
	for x: float in [rect.position.x, rect.end.x]:
		var line := x + (inset if x == rect.position.x else -inset)
		_build_wall(body, rect.position.y, rect.end.y, line, true,
				_offsets_on(openings, x, true), color, height)
	body.add_child(_create_light(center, rect, color, height, data.get("light", 1.6)))
	return body


static func add_box(body: StaticBody3D, piece_name: String, size: Vector3, position: Vector3,
		material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.name = piece_name
	instance.mesh = mesh
	instance.position = position
	body.add_child(instance, true)
	_add_collision(body, size, Transform3D(Basis.IDENTITY, position))
	return instance


## Mueble con origen en el suelo. `solid` es su caja de colisión, apoyada en el origen; con tamaño
## cero no choca. `stretch` lo alarga en X.
static func add_model(body: StaticBody3D, piece_name: String, scene: PackedScene, solid: Vector3,
		position: Vector3, yaw: float, stretch: float = 1.0) -> Node3D:
	var model := scene.instantiate() as Node3D
	model.name = piece_name
	var basis := Basis(Vector3.UP, deg_to_rad(yaw))
	model.transform = Transform3D(basis.scaled_local(Vector3(stretch, 1, 1)), position)
	body.add_child(model, true)
	if solid != Vector3.ZERO:
		_add_collision(body, solid, Transform3D(basis, position + Vector3.UP * solid.y * 0.5))
	return model


static func _add_collision(body: StaticBody3D, size: Vector3, at: Transform3D) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.transform = at
	body.add_child(collision, true)


static func _tiles_material(color: Color, origin: Vector3, tile_size: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = TILES_SHADER
	material.set_shader_parameter(&"tint", color)
	material.set_shader_parameter(&"origin", origin)
	material.set_shader_parameter(&"tile_size", tile_size)
	return material


static func create_label(text: String, position: Vector3, yaw: float) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.position = position
	label.rotation_degrees.y = yaw
	label.pixel_size = 0.003
	label.font_size = 64
	label.outline_size = 12
	label.double_sided = false
	return label


static func _build_wall(body: StaticBody3D, from: float, to: float, line: float, along_z: bool,
		openings: Array[float], color: Color, height: float) -> void:
	var half := FacilityLayout.DOOR_WIDTH * 0.5
	var cursor := from
	for offset in openings:
		_add_wall_piece(body, cursor, offset - half, line, along_z, 0.0, color, height)
		_add_wall_piece(body, offset - half, offset + half, line, along_z, FacilityLayout.DOOR_HEIGHT, color, height)
		cursor = offset + half
	_add_wall_piece(body, cursor, to, line, along_z, 0.0, color, height)


static func _add_wall_piece(body: StaticBody3D, from: float, to: float, line: float, along_z: bool,
		bottom: float, color: Color, top: float) -> void:
	if to - from < 0.01:
		return
	var height := top - bottom
	var size := Vector3(to - from, height, WALL_THICKNESS)
	var position := Vector3((from + to) * 0.5, bottom + height * 0.5, line)
	if along_z:
		size = Vector3(size.z, size.y, size.x)
		position = Vector3(position.z, position.y, position.x)
	var material := ShaderMaterial.new()
	material.shader = WALL_SHADER
	material.set_shader_parameter(&"room_color", color)
	material.set_shader_parameter(&"origin", position)
	add_box(body, "Muro", size, position, material)


static func _offsets_on(openings: Array[Vector3], line: float, along_z: bool) -> Array[float]:
	var result: Array[float] = []
	for opening in openings:
		if is_equal_approx(opening.x if along_z else opening.z, line):
			result.append(opening.z if along_z else opening.x)
	result.sort()
	return result


static func _create_light(center: Vector3, rect: Rect2, color: Color, height: float,
		energy: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = "Luz"
	light.position = center + Vector3.UP * (height - 0.4)
	light.light_color = color.lerp(Color.WHITE, 0.7)
	light.light_energy = energy
	light.omni_range = maxf(maxf(rect.size.x, rect.size.y) * 0.8 + 2.0, height + 4.0)
	# Las salas lejanas no gastan sombras: siempre hay una puerta de por medio.
	light.distance_fade_enabled = true
	light.distance_fade_begin = 24.0
	light.distance_fade_shadow = 18.0
	light.distance_fade_length = 6.0
	light.shadow_enabled = true
	return light
