class_name RequestCheck
extends RefCounted
## Tipos y tamaños admitidos en las peticiones que llegan por red.

const MAX_TEXT := 64
const MAX_ENTRIES := 8
const MAX_DEPTH := 3


static func is_id(value: Variant) -> bool:
	return (value is String or value is StringName) and not value.is_empty() \
			and value.length() <= MAX_TEXT


static func is_params(value: Variant) -> bool:
	return value is Dictionary and _is_plain(value, 0)


static func _is_plain(value: Variant, depth: int) -> bool:
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_INT:
			return true
		TYPE_FLOAT:
			return is_finite(value)
		TYPE_STRING, TYPE_STRING_NAME:
			return value.length() <= MAX_TEXT
		TYPE_ARRAY:
			return depth < MAX_DEPTH and value.size() <= MAX_ENTRIES \
					and value.all(func(item: Variant) -> bool: return _is_plain(item, depth + 1))
		TYPE_DICTIONARY:
			return depth < MAX_DEPTH and value.size() <= MAX_ENTRIES \
					and value.keys().all(is_id) \
					and value.values().all(func(item: Variant) -> bool: return _is_plain(item, depth + 1))
	return false
