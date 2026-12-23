class_name ParasiteAbilityData
extends Resource

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var required_memories: Array[StringName] = []
## Dificultad máxima (0-5) que el parásito puede afrontar con esta capacidad.
@export_range(0, 5) var max_difficulty := 1
