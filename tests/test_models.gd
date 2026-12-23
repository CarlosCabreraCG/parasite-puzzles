extends TestCase
## Cada modelo de assets/models carga, mide lo previsto y respeta su presupuesto de triángulos.

const FOLDER := "res://assets/models/"
const MAX_TRIANGLES := 2000
const SIZE_TOLERANCE := 0.02
## Medidas en metros, con los ejes de Godot.
const SIZES := {
	"door_frame": Vector3(1.71, 2.46, 0.27),
	"door_leaf": Vector3(1.395, 2.19, 0.106),
	"door_panel": Vector3(0.22, 0.3, 0.064),
	"door_lever": Vector3(0.2, 0.44, 0.1),
	"terminal": Vector3(0.8, 1.4, 0.344),
	"source_panel": Vector3(0.4, 0.525, 0.106),
	"source_post": Vector3(0.32, 1.29, 0.26),
	"source_lever": Vector3(0.1, 0.07, 0.196),
	"valve_handwheel": Vector3(0.219, 0.227, 0.074),
	"fuse_socket": Vector3(0.12, 0.25, 0.053),
	"fuse": Vector3(0.06, 0.18, 0.062),
	"card_reader": Vector3(0.2, 0.17, 0.063),
	"system_panel": Vector3(0.4, 0.5, 0.101),
	"cable_coil": Vector3(0.205, 0.082, 0.2),
	"relay": Vector3(0.15, 0.122, 0.2),
	"keycard": Vector3(0.18, 0.012, 0.189),
	"document": Vector3(0.24, 0.037, 0.32),
	"crate": Vector3(0.6, 0.6, 0.6),
}


func test_every_model_has_expected_size_and_triangles() -> void:
	var found := 0
	for file in DirAccess.get_files_at(FOLDER):
		if not file.ends_with(".glb"):
			continue
		found += 1
		var id := file.get_basename()
		check(SIZES.has(id), "%s sin medidas previstas" % id)
		var scene := load(FOLDER + file) as PackedScene
		check(scene != null, "%s carga" % id)
		if scene == null or not SIZES.has(id):
			continue
		var model := scene.instantiate() as Node3D
		add_child(model)
		_check_model(id, model)
		model.free()
	check_eq(found, SIZES.size(), "modelos presentes")


func _check_model(id: String, model: Node3D) -> void:
	var bounds := AABB()
	var triangles := 0
	for node: Node in model.find_children("*", "", true, false):
		# Un sufijo de importación no deseado crearía cuerpos físicos u otros nodos.
		check(node.get_class() in ["Node3D", "MeshInstance3D"], "%s: nodo %s" % [id, node.get_class()])
		var instance := node as MeshInstance3D
		if instance == null:
			continue
		var box := instance.global_transform * instance.get_aabb()
		bounds = box if triangles == 0 else bounds.merge(box)
		triangles += _count_triangles(instance.mesh)
	var expected: Vector3 = SIZES[id]
	check(bounds.size.distance_to(expected) < SIZE_TOLERANCE,
			"%s mide %s, no %s" % [id, bounds.size, expected])
	check(triangles > 0 and triangles <= MAX_TRIANGLES, "%s: %d triángulos" % [id, triangles])


func _count_triangles(mesh: Mesh) -> int:
	var total := 0
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		total += floori(indices.size() / 3.0)
	return total
