class_name PuzzleComponentData
extends Resource

enum Category { ELECTRICAL, MECHANICAL, ELECTRONIC, STRUCTURAL, TEMPORAL }

@export var id: StringName
@export var display_name: String
@export var category := Category.ELECTRICAL
@export var item_cost: Dictionary[StringName, int] = {}
@export var max_inputs := 2
@export var max_outputs := 1
