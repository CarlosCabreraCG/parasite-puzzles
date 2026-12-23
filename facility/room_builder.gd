class_name RoomBuilder
extends RefCounted
## Piezas de geometría gris. Cada habitación levanta sus muros hacia dentro de su planta, de modo que
## dos habitaciones contiguas comparten borde sin solaparse.

const WALL_THICKNESS := 0.1
const CEILING_GROUP := &"facility_ceiling"


## openings: centros de los huecos de puerta sobre los bordes, en coordenadas del padre.
static func build_room(room_id: StringName, data: Dictionary, openings: Array[Vector3]) -> StaticBody3D:
	var rect: Rect2 = data["rect"]
	var color: Color = data["color"]
	var body := StaticBody3D.new()
	body.name = room_id
	body.collision_mask = 0
	var center := Vector3(rect.get_center().x, 0, rect.get_center().y)
	var slab := Vector3(rect.size.x, 0.2, rect.size.y)
	add_box(body, "Suelo", slab, center + Vector3.DOWN * 0.1, color.darkened(0.45))
	var ceiling := add_box(body, "Techo", slab,
			center + Vector3.UP * (FacilityLayout.WALL_HEIGHT + 0.1), Color(0.6, 0.6, 0.6))
	ceiling.add_to_group(CEILING_GROUP)
	var inset := WALL_THICKNESS * 0.5
	for z: float in [rect.position.y, rect.end.y]:
		var line := z + (inset if z == rect.position.y else -inset)
		_build_wall(body, rect.position.x, rect.end.x, line, false,
				_offsets_on(openings, z, false), color)
	for x: float in [rect.position.x, rect.end.x]:
		var line := x + (inset if x == rect.position.x else -inset)
		_build_wall(body, rect.position.y, rect.end.y, line, true,
				_offsets_on(openings, x, true), color)
	body.add_child(_create_light(center, rect, color))
	return body


static func add_box(body: StaticBody3D, piece_name: String, size: Vector3, position: Vector3,
		color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.name = piece_name
	instance.mesh = mesh
	instance.position = position
	body.add_child(instance, true)
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = position
	body.add_child(collision, true)
	return instance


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
		openings: Array[float], color: Color) -> void:
	var half := FacilityLayout.DOOR_WIDTH * 0.5
	var cursor := from
	for offset in openings:
		_add_wall_piece(body, cursor, offset - half, line, along_z, 0.0, color)
		_add_wall_piece(body, offset - half, offset + half, line, along_z, FacilityLayout.DOOR_HEIGHT, color)
		cursor = offset + half
	_add_wall_piece(body, cursor, to, line, along_z, 0.0, color)


static func _add_wall_piece(body: StaticBody3D, from: float, to: float, line: float, along_z: bool,
		bottom: float, color: Color) -> void:
	if to - from < 0.01:
		return
	var height := FacilityLayout.WALL_HEIGHT - bottom
	var size := Vector3(to - from, height, WALL_THICKNESS)
	var position := Vector3((from + to) * 0.5, bottom + height * 0.5, line)
	if along_z:
		size = Vector3(size.z, size.y, size.x)
		position = Vector3(position.z, position.y, position.x)
	add_box(body, "Muro", size, position, color)


static func _offsets_on(openings: Array[Vector3], line: float, along_z: bool) -> Array[float]:
	var result: Array[float] = []
	for opening in openings:
		if is_equal_approx(opening.x if along_z else opening.z, line):
			result.append(opening.z if along_z else opening.x)
	result.sort()
	return result


static func _create_light(center: Vector3, rect: Rect2, color: Color) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = "Luz"
	light.position = center + Vector3.UP * (FacilityLayout.WALL_HEIGHT - 0.4)
	light.light_color = color.lerp(Color.WHITE, 0.7)
	light.light_energy = 1.6
	light.omni_range = maxf(rect.size.x, rect.size.y) * 0.8 + 2.0
	light.shadow_enabled = true
	return light
