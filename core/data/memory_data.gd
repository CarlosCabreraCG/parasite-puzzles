class_name MemoryData
extends Resource

enum Kind { EPISODIC, PROCEDURAL, SEMANTIC, EMOTIONAL }

@export var id: StringName
@export var kind := Kind.EPISODIC
@export var title: String
@export_multiline var text: String
