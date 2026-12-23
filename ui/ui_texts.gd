class_name UiTexts
extends RefCounted
## Textos visibles de ids compartidos. Sin traducción se muestra el propio id.

const NAMES: Dictionary[StringName, String] = {
	Ids.ITEM_FUSE: "Fusible",
	Ids.ITEM_CABLE: "Cable",
	Ids.ITEM_RELAY: "Relé",
	Ids.ITEM_KEYCARD: "Tarjeta de acceso",
	Ids.ITEM_GEAR: "Engranaje",
	Ids.OBJECTIVE_SEAL_DECON: "Sella la puerta de descontaminación",
	Ids.PUZZLE_POWER: "Distribución eléctrica",
	Ids.PUZZLE_SECURITY: "Control de seguridad",
	Ids.PUZZLE_DECON: "Cierre de descontaminación",
	Ids.PUZZLE_OPTICS: "Banco óptico",
	Ids.PUZZLE_WEIGHTS: "Balanza de especímenes",
	Ids.PUZZLE_ARCHIVE: "Cerradura del archivo",
	Ids.PUZZLE_COOLING: "Circuito de refrigeración",
	Ids.PUZZLE_CORE: "Barras de control",
}


static func name_of(id: StringName) -> String:
	return NAMES.get(id, String(id))
