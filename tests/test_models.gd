extends TestCase
## Cada modelo de assets/models carga, mide lo previsto y respeta su presupuesto de triángulos.

const FOLDER := "res://assets/models/"
const MAX_TRIANGLES := 2000
const FIGURE_MAX_TRIANGLES := 8000
## Piezas únicas que dominan su sala.
const LANDMARKS: Array[String] = ["analyzer", "reactor_core"]
const LANDMARK_MAX_TRIANGLES := 3500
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
	"lab_table": Vector3(3.2, 0.9, 0.804),
	"narrow_table": Vector3(1.5, 0.9, 0.404),
	"chair": Vector3(0.537, 0.947, 0.575),
	"shelf": Vector3(1.63, 2.0, 0.45),
	"electrical_cabinet": Vector3(0.804, 3.0, 0.368),
	"containment_chamber": Vector3(1.2, 2.5, 1.211),
	"pipe_run": Vector3(4.11, 0.34, 0.17),
	"ceiling_lamp": Vector3(1.2, 0.09, 0.32),
	"scientist": Vector3(0.587, 1.759, 0.372),
	"microscope": Vector3(0.18, 0.424, 0.25),
	"workstation": Vector3(0.528, 0.451, 0.36),
	"glassware": Vector3(0.497, 0.156, 0.222),
	"centrifuge": Vector3(0.357, 0.478, 0.478),
	"symbol_dial": Vector3(0.274, 0.302, 0.042),
	"dial_ring": Vector3(0.250, 0.250, 0.043),
	"gear": Vector3(0.184, 0.052, 0.181),
	"mirror_base": Vector3(0.474, 0.160, 0.474),
	"light_mirror": Vector3(0.442, 1.060, 0.150),
	"light_emitter": Vector3(0.360, 0.585, 0.370),
	"light_receiver": Vector3(0.360, 0.615, 0.360),
	"pressure_plate": Vector3(0.940, 0.044, 0.940),
	"analyzer": Vector3(2.981, 3.200, 2.981),
	"control_desk": Vector3(1.100, 0.240, 0.360),
	"server_rack": Vector3(0.800, 2.100, 0.695),
	"whiteboard": Vector3(1.700, 1.010, 0.106),
	"archive_cabinet": Vector3(1.500, 2.000, 0.541),
	"stele": Vector3(1.100, 2.300, 0.600),
	"coolant_tank": Vector3(1.590, 3.506, 1.612),
	"pump": Vector3(1.200, 1.100, 0.800),
	"reactor_core": Vector3(2.787, 4.600, 2.787),
	"rail_track": Vector3(1.300, 0.035, 4.000),
	"rail_cart": Vector3(1.330, 1.108, 1.820),
	"vending_machine": Vector3(1.000, 1.940, 0.782),
	"kitchenette": Vector3(2.400, 1.270, 0.600),
	"mess_table": Vector3(0.994, 0.850, 0.994),
	"sofa": Vector3(2.000, 0.805, 0.865),
	"specimen_tank": Vector3(0.990, 2.632, 1.015),
	"parasite": Vector3(4.162, 3.262, 4.208),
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


## ParasiteForm anima estas piezas por nombre.
func test_parasite_form_shows_its_states() -> void:
	var form := ParasiteForm.new()
	add_child(form)
	var model := form.get_child(0)
	var core := model.get_node("Core") as MeshInstance3D
	var ribs := model.get_node("RibsR") as Node3D
	var rest := core.position
	form.set_look(Color.RED, Color.CYAN, 5.0, 1.0)
	form._process(0.0)
	check(core.position.z < rest.z - 0.4, "el núcleo sale al frente")
	check(ribs.rotation.y < -1.0, "las costillas se abren")
	check_eq((core.material_override as StandardMaterial3D).emission, Color.CYAN, "el núcleo brilla")
	form.set_look(Color.RED, Color.CYAN, 0.4, 0.0)
	form._process(0.0)
	check(core.position.is_equal_approx(rest) and absf(ribs.rotation.y) < 0.1, "vuelve a replegarse")
	form.free()


## ScientistFigure anima estas piezas por nombre.
func test_scientist_figure_runs_and_idles() -> void:
	var figure := ScientistFigure.new()
	add_child(figure)
	var model := figure.get_child(0)
	var left := model.get_node("ThighL") as Node3D
	var right := model.get_node("ThighR") as Node3D
	figure.pose_run(PI / 2.0, 1.0)
	check(left.rotation.x < -0.5 and right.rotation.x > 0.3, "una pierna delante y otra detrás")
	figure.pose_run(-PI / 2.0, 1.0)
	check(left.rotation.x > 0.3 and right.rotation.x < -0.5, "se alternan")
	check((model.get_node("Body/Infection") as Node3D).visible, "el cuerpo poseído lleva raíces")
	figure.pose_possessed(1.0)
	check(absf(left.rotation.x) < 0.2, "de pie al reposar")
	figure.make_spectral(Color(1, 1, 1, 0.2))
	check(not (model.get_node("Body/Infection") as Node3D).visible, "el falso científico no")
	figure.free()


## El mobiliario no invade los sitios desde los que se usa cada marcador, las puertas ni los centros.
func test_furniture_leaves_room_to_stand() -> void:
	var level := (load("res://scenes/facility/facility_level.tscn") as PackedScene).instantiate() as FacilityLevel
	add_child(level)
	for _i in 3:
		await get_tree().physics_frame
	var spots := {}
	for room: StringName in FacilityLayout.ROOMS:
		spots[room] = level.get_room_center(room)
		for marker_name in level.get_marker_names(room):
			var marker := level.get_marker(marker_name)
			var spot := marker.global_position
			# Las cajas se colocan en su marcador; lo demás se usa desde delante.
			spot += Vector3.ZERO if marker_name.begins_with("crate_") else marker.global_basis.z * 0.9
			spots[marker_name] = Vector3(spot.x, 0, spot.z)
	for door: StringName in FacilityLayout.DOORS:
		for side: float in [-0.7, 0.7]:
			spots["%s %s" % [door, side]] = level.get_door(door).to_global(Vector3(0, 0, side))
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.36
	capsule.height = 1.8
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.collision_mask = 1
	for spot_name: Variant in spots:
		query.transform.origin = spots[spot_name] + Vector3.UP * 0.95
		var hits := level.get_world_3d().direct_space_state.intersect_shape(query, 1)
		check(hits.is_empty(), "sitio libre en %s" % spot_name)
	level.free()
	for door: StringName in FacilityLayout.DOORS:
		FacilityManager.unregister_door(door)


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
	var limit := FIGURE_MAX_TRIANGLES if id in ["parasite", "scientist"] else MAX_TRIANGLES
	if id in LANDMARKS:
		limit = LANDMARK_MAX_TRIANGLES
	check(triangles > 0 and triangles <= limit, "%s: %d triángulos" % [id, triangles])


func _count_triangles(mesh: Mesh) -> int:
	var total := 0
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		total += floori(indices.size() / 3.0)
	return total
