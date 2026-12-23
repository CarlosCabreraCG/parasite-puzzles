class_name WorldContent
extends Node3D
## Coloca en los marcadores del nivel los terminales, fuentes, objetos, documentos y cajas.

signal panel_requested(mechanism_id: StringName)

const TERMINAL_SCENE := preload("res://scenes/puzzles/puzzle_terminal.tscn")
const SOURCE_SCENE := preload("res://scenes/puzzles/puzzle_source.tscn")
const CRATE_SCENE := preload("res://scenes/player/movable_crate.tscn")
const POST_MODEL := preload("res://assets/models/source_post.glb")
const LAYER_INTERACTABLE := 4
const SOURCE_HEIGHT := 1.2

const TERMINALS := {
	&"terminal_puzzle_power": [Ids.PUZZLE_POWER, "Distribución eléctrica"],
	&"terminal_puzzle_security": [Ids.PUZZLE_SECURITY, "Control de seguridad"],
	&"terminal_puzzle_decon": [Ids.PUZZLE_DECON, "Cierre de descontaminación"],
	&"terminal_puzzle_optics": [Ids.PUZZLE_OPTICS, "Banco óptico"],
	&"terminal_puzzle_weights": [Ids.PUZZLE_WEIGHTS, "Balanza de especímenes"],
	&"terminal_puzzle_cooling": [Ids.PUZZLE_COOLING, "Refrigeración"],
	&"terminal_puzzle_core": [Ids.PUZZLE_CORE, "Barras de control"],
}
const SOURCES := {
	&"source_power": [Ids.PUZZLE_POWER, &"fuse_main"],
	&"source_electrical": [Ids.PUZZLE_POWER, &"switch_main"],
	&"terminal_electrical": [Ids.PUZZLE_POWER, &"switch_overload"],
	&"source_corridor": [Ids.PUZZLE_DECON, &"fuse_power"],
	&"source_storage": [Ids.PUZZLE_DECON, &"valve_pressure"],
	&"source_security": [Ids.PUZZLE_DECON, &"sensor_auth"],
	&"dial_lab_1": [Ids.PUZZLE_ARCHIVE, &"dial_first"],
	&"dial_lab_2": [Ids.PUZZLE_ARCHIVE, &"dial_second"],
	&"dial_lab_3": [Ids.PUZZLE_ARCHIVE, &"dial_third"],
	&"source_cooling_1": [Ids.PUZZLE_COOLING, &"valve_intake"],
	&"source_cooling_2": [Ids.PUZZLE_COOLING, &"valve_return"],
	&"source_cooling_3": [Ids.PUZZLE_COOLING, &"valve_purge"],
	&"source_cooling_4": [Ids.PUZZLE_COOLING, &"valve_exchanger"],
	&"source_core_1": [Ids.PUZZLE_CORE, &"rod_1"],
	&"source_core_2": [Ids.PUZZLE_CORE, &"rod_2"],
	&"source_core_3": [Ids.PUZZLE_CORE, &"rod_3"],
	&"source_core_4": [Ids.PUZZLE_CORE, &"rod_4"],
}
## Los relés están tras algún puzle (seguridad, archivo o núcleo). Los engranajes, en las salas nuevas,
## dan otra forma de sellar la puerta: acoplar su válvula en vez de invertir una señal.
const ITEMS := {
	&"item_lab_1": [Ids.ITEM_CABLE, 1],
	&"item_storage_1": [Ids.ITEM_FUSE, 1],
	&"item_storage_2": [Ids.ITEM_CABLE, 2],
	&"item_electrical_1": [Ids.ITEM_FUSE, 1],
	&"item_electrical_2": [Ids.ITEM_CABLE, 1],
	&"item_security_1": [Ids.ITEM_RELAY, 3],
	&"item_security_2": [Ids.ITEM_KEYCARD, 1],
	&"item_test_1": [Ids.ITEM_GEAR, 1],
	&"item_test_2": [Ids.ITEM_CABLE, 1],
	&"item_specimens_1": [Ids.ITEM_GEAR, 1],
	&"item_specimens_2": [Ids.ITEM_FUSE, 1],
	&"item_archive_1": [Ids.ITEM_GEAR, 2],
	&"item_archive_2": [Ids.ITEM_RELAY, 2],
	&"item_cooling_1": [Ids.ITEM_CABLE, 2],
	&"item_cooling_2": [Ids.ITEM_GEAR, 1],
	&"item_tunnel": [Ids.ITEM_CABLE, 1],
	&"item_core_1": [Ids.ITEM_GEAR, 2],
	&"item_core_2": [Ids.ITEM_RELAY, 2],
	&"item_break": [Ids.ITEM_FUSE, 1],
}
const ITEM_MODELS := {
	Ids.ITEM_FUSE: preload("res://assets/models/fuse.glb"),
	Ids.ITEM_CABLE: preload("res://assets/models/cable_coil.glb"),
	Ids.ITEM_RELAY: preload("res://assets/models/relay.glb"),
	Ids.ITEM_KEYCARD: preload("res://assets/models/keycard.glb"),
	Ids.ITEM_GEAR: preload("res://assets/models/gear.glb"),
}
const DOCUMENT_MODEL := preload("res://assets/models/document.glb")
const ITEM_SIZE := Vector3(0.22, 0.14, 0.22)
const DOCUMENT_SIZE := Vector3(0.24, 0.04, 0.32)
## El fusible está modelado de pie, como va en el zócalo; sobre la mesa se tumba.
const FUSE_POSE := Transform3D(Basis(Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1)),
		Vector3(0, 0.031, 0))
const CRATES: Array[StringName] = [
	&"crate_lab", &"crate_corridor", &"crate_storage_1", &"crate_storage_2", &"crate_storage_3",
	&"crate_electrical", &"crate_security", &"crate_test_1", &"crate_test_2",
	&"crate_specimens_1", &"crate_specimens_2", &"crate_tunnel",
]
const DOCUMENTS := {
	&"document_lab": ["Nota con tu letra", "No recuerdo haber escrito esto.\n\nCuando duermo, algo usa mis manos. Conoce lo que yo conozco: esconder una llave no sirve de nada.\n\nQuiere llegar a la sala de aislamiento, al otro lado de descontaminación. Tengo que hacer que esa puerta le cueste más de lo que dura mi sueño."],
	&"document_corridor": ["Protocolo del pasillo", "La cámara de seguridad necesita energía. El cuadro está en la sala eléctrica y su puerta siempre se abre a mano.\n\nFalta un fusible: hay repuestos en el almacén."],
	&"document_electrical": ["Aviso de mantenimiento", "Coloque el fusible, cierre el interruptor general y retire la carga auxiliar. Con la carga puesta, la protección corta la línea."],
	&"document_security": ["Cierre de descontaminación", "El cierre admite condiciones nuevas desde su terminal, en el pasillo.\n\nUn inversor (un relé) conectado a un interruptor (un cable) y a la cerradura basta para que nadie la abra sin entender primero el circuito. Conecte siempre el inversor a su fuente antes que a la cerradura."],
	&"document_storage": ["Inventario de la estela, hoja 1", "Tres ruedas cierran el archivo. Copiamos los símbolos de la piedra que venía dentro del meteorito: Espiral, Ojo, Garra, Luna, Colmena, Raíz.\n\nPara la primera elegimos lo que nos miraba desde el otro lado del cristal.\n\nLa segunda la eligió óptica. La tercera, refrigeración."],
	&"document_test": ["Cuaderno de óptica", "El haz sale del emisor del oeste y tiene que acabar en el receptor. Tres espejos bastan si nadie deja cajas en medio. Mientras llegue luz, el bioarchivo no se cierra.\n\nP. D.: para la segunda rueda del archivo pusimos lo que crece hacia abajo cuando nadie lo ve."],
	&"document_specimens": ["Balanza de especímenes", "El paso trasero al archivo se abre por peso, como en las tumbas viejas: carga en los dos platos de los extremos y nada en el central.\n\nUna caja llena basta. Un científico quieto, también, pero entonces no puede cruzar."],
	&"document_archive": ["Mecánica prestada", "La estela no describe una cerradura, sino una costumbre: mover una pieza y que otra, lejos, se mueva también.\n\nUn engranaje conectado a dos interruptores o válvulas los une. Si la válvula de presurización arrastra otra pieza, quien la abra estropeará algo sin saber qué.\n\nUna rueda recuerda el símbolo que se le grabe. Un secuenciador solo cede si se respeta el orden. Eso no lo sabe quien solo recuerda dónde están las cosas."],
	&"document_cooling": ["Arranque en frío", "Nunca abra el agua con vapor en las líneas. Primero se purga; después, la toma. Cuando el agua corra, el intercambiador. El retorno, siempre al final.\n\nSi se equivoca, ciérrelas todas y empiece de nuevo. El núcleo no abre sin caudal.\n\n(Tercera rueda del archivo: la que mueve las mareas.)"],
	&"document_tunnel": ["Parte de carga", "Vagoneta 3 detenida desde el incidente. La puerta del núcleo depende del caudal de refrigeración, al otro lado de la cámara de ensayos.\n\nLa puerta del fondo da a la sala de descanso. Solo se libera con las barras insertadas."],
	&"document_core": ["Barras de control", "Las barras están acopladas: cada una arrastra a sus vecinas. Hay que dejar las cuatro insertadas a la vez.\n\nCon el núcleo en calma baja el zumbido. Dicen que con él se duerme peor. Yo creo que es al revés: algo duerme mejor."],
	&"document_break": ["Pizarra de turnos", "Quien se termine el café, que lo reponga.\n\nQuien hable dormido, que lo apunte. Van cuatro esta semana y todos dicen lo mismo."],
}


func populate(level: FacilityLevel) -> void:
	for marker: StringName in TERMINALS:
		var terminal := TERMINAL_SCENE.instantiate() as PuzzleTerminal
		terminal.mechanism_id = TERMINALS[marker][0]
		terminal.title = TERMINALS[marker][1]
		terminal.panel_requested.connect(panel_requested.emit)
		_place(terminal, level, marker, 0.0)
	for marker: StringName in SOURCES:
		var source := SOURCE_SCENE.instantiate() as PuzzleSource
		source.mechanism_id = SOURCES[marker][0]
		source.component_id = SOURCES[marker][1]
		if String(marker).begins_with("source_"):
			var post := POST_MODEL.instantiate() as Node3D
			post.position.y = -SOURCE_HEIGHT
			source.add_child(post)
		_place(source, level, marker, SOURCE_HEIGHT)
	for marker: StringName in ITEMS:
		var pickup := PickupItem.new()
		pickup.target_id = marker
		pickup.item_id = ITEMS[marker][0]
		pickup.amount = ITEMS[marker][1]
		pickup.prompt = "Recoger: %s ×%d" % [UiTexts.name_of(pickup.item_id), pickup.amount]
		var model := ITEM_MODELS[pickup.item_id].instantiate() as Node3D
		if pickup.item_id == Ids.ITEM_FUSE:
			model.transform = FUSE_POSE
		_place(_create_body(pickup, ITEM_SIZE, model), level, marker, 0.97)
	for marker: StringName in DOCUMENTS:
		var document := DocumentInteractable.new()
		document.title = DOCUMENTS[marker][0]
		document.body = DOCUMENTS[marker][1]
		document.prompt = "Leer: %s" % document.title
		_place(_create_body(document, DOCUMENT_SIZE, DOCUMENT_MODEL.instantiate() as Node3D),
				level, marker, 0.92)
	for marker in CRATES:
		var crate := CRATE_SCENE.instantiate() as MovableObject
		crate.object_id = marker
		_place(crate, level, marker, 0.31)
	_add_physical_puzzles(level)


## Piezas de los puzles físicos: banco óptico y platos de la balanza.
func _add_physical_puzzles(level: FacilityLevel) -> void:
	for id: StringName in FacilityLayout.MIRRORS:
		var data: Array = FacilityLayout.MIRRORS[id]
		_place_at(LightMirror.create(id, data[1]), level, data[0], 0.0)
	var beam := LightBeam.create(Ids.PUZZLE_OPTICS, &"beam_receiver", FacilityLayout.BEAM_HEIGHT)
	_place_at(beam.receiver, level, FacilityLayout.BEAM_RECEIVER[0], FacilityLayout.BEAM_RECEIVER[1])
	_place_at(beam, level, FacilityLayout.BEAM_EMITTER[0], FacilityLayout.BEAM_EMITTER[1])
	for component: StringName in FacilityLayout.PLATES:
		_place_at(PressurePlate.create(Ids.PUZZLE_WEIGHTS, component), level,
				FacilityLayout.PLATES[component], 0.0)


func _place_at(node: Node3D, level: FacilityLevel, at: Vector3, yaw: float) -> void:
	var place := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	node.transform = global_transform.affine_inverse() * level.global_transform * place
	add_child(node)


func _place(node: Node3D, level: FacilityLevel, marker_name: StringName, height: float) -> void:
	var marker := level.get_marker(marker_name)
	node.transform = global_transform.affine_inverse() * marker.global_transform
	node.position.y = height
	add_child(node)


## El modelo se apoya en la base de la caja de colisión.
func _create_body(interactable: Interactable, size: Vector3, model: Node3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_INTERACTABLE
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	model.position.y -= size.y * 0.5
	body.add_child(model)
	body.add_child(interactable)
	return body
