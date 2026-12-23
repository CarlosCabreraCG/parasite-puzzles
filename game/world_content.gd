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
}
const SOURCES := {
	&"source_power": [Ids.PUZZLE_POWER, &"fuse_main"],
	&"source_electrical": [Ids.PUZZLE_POWER, &"switch_main"],
	&"terminal_electrical": [Ids.PUZZLE_POWER, &"switch_overload"],
	&"source_corridor": [Ids.PUZZLE_DECON, &"fuse_power"],
	&"source_storage": [Ids.PUZZLE_DECON, &"valve_pressure"],
	&"source_security": [Ids.PUZZLE_DECON, &"sensor_auth"],
}
## Los relés, necesarios para sellar la puerta, solo están tras el puzle de seguridad.
const ITEMS := {
	&"item_lab_1": [Ids.ITEM_CABLE, 1],
	&"item_storage_1": [Ids.ITEM_FUSE, 1],
	&"item_storage_2": [Ids.ITEM_CABLE, 2],
	&"item_electrical_1": [Ids.ITEM_FUSE, 1],
	&"item_electrical_2": [Ids.ITEM_CABLE, 1],
	&"item_security_1": [Ids.ITEM_RELAY, 3],
	&"item_security_2": [Ids.ITEM_KEYCARD, 1],
}
const ITEM_MODELS := {
	Ids.ITEM_FUSE: preload("res://assets/models/fuse.glb"),
	Ids.ITEM_CABLE: preload("res://assets/models/cable_coil.glb"),
	Ids.ITEM_RELAY: preload("res://assets/models/relay.glb"),
	Ids.ITEM_KEYCARD: preload("res://assets/models/keycard.glb"),
}
const DOCUMENT_MODEL := preload("res://assets/models/document.glb")
const ITEM_SIZE := Vector3(0.22, 0.14, 0.22)
const DOCUMENT_SIZE := Vector3(0.24, 0.04, 0.32)
## El fusible está modelado de pie, como va en el zócalo; sobre la mesa se tumba.
const FUSE_POSE := Transform3D(Basis(Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1)),
		Vector3(0, 0.031, 0))
const CRATES: Array[StringName] = [
	&"crate_lab", &"crate_corridor", &"crate_storage_1", &"crate_storage_2", &"crate_storage_3",
	&"crate_electrical", &"crate_security",
]
const DOCUMENTS := {
	&"document_lab": ["Nota con tu letra", "No recuerdo haber escrito esto.\n\nCuando duermo, algo usa mis manos. Conoce lo que yo conozco: esconder una llave no sirve de nada.\n\nQuiere llegar a la sala de aislamiento, al otro lado de descontaminación. Tengo que hacer que esa puerta le cueste más de lo que dura mi sueño."],
	&"document_corridor": ["Protocolo del pasillo", "La cámara de seguridad necesita energía. El cuadro está en la sala eléctrica y su puerta siempre se abre a mano.\n\nFalta un fusible: hay repuestos en el almacén."],
	&"document_electrical": ["Aviso de mantenimiento", "Coloque el fusible, cierre el interruptor general y retire la carga auxiliar. Con la carga puesta, la protección corta la línea."],
	&"document_security": ["Cierre de descontaminación", "El cierre admite condiciones nuevas desde su terminal, en el pasillo.\n\nUn inversor (un relé) conectado a un interruptor (un cable) y a la cerradura basta para que nadie la abra sin entender primero el circuito. Conecte siempre el inversor a su fuente antes que a la cerradura."],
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
