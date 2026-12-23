class_name ParasiteProgression
extends RefCounted
## Capacidades del parásito. Se derivan de los recuerdos conocidos, así que no se guardan aparte.

const DIRECTORY := "res://resources/parasite_capabilities"
## Lo que puede afrontar por puro instinto, sin capacidades.
const INSTINCT_DIFFICULTY := 1

var _abilities: Dictionary[StringName, ParasiteAbilityData] = {}


func _init() -> void:
	for file in ResourceLoader.list_directory(DIRECTORY):
		var ability := load(DIRECTORY.path_join(file)) as ParasiteAbilityData
		if ability != null:
			_abilities[ability.id] = ability


func get_all() -> Array[ParasiteAbilityData]:
	return _abilities.values()


func get_data(ability_id: StringName) -> ParasiteAbilityData:
	return _abilities.get(ability_id)


func get_unlocked(known: Array[StringName]) -> Array[StringName]:
	var result: Array[StringName] = []
	for ability: ParasiteAbilityData in _abilities.values():
		if ability.required_memories.all(func(id: StringName) -> bool: return known.has(id)):
			result.append(ability.id)
	return result


func get_max_difficulty(known: Array[StringName]) -> int:
	var result := INSTINCT_DIFFICULTY
	for id in get_unlocked(known):
		result = maxi(result, _abilities[id].max_difficulty)
	return result
