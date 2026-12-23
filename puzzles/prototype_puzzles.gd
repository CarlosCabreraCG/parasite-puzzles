class_name PrototypePuzzles
extends RefCounted
## Definiciones de los tres mecanismos del prototipo. `label` es el nombre visible en paneles.


## Llamar al iniciar partida y tras EventBus.state_restored: conserva los que ya existan.
static func create_all() -> bool:
	var created := true
	var definitions := get_definitions()
	for id: StringName in definitions:
		created = PuzzleManager.create_mechanism(id, definitions[id]) and created
	return created


static func get_definitions() -> Dictionary[StringName, Dictionary]:
	return {
		Ids.PUZZLE_POWER: power(),
		Ids.PUZZLE_SECURITY: security(),
		Ids.PUZZLE_DECON: decon(),
	}


## Colocar el fusible, cerrar el interruptor y retirar la carga auxiliar que corta la línea.
static func power() -> Dictionary:
	return {
		"components": {
			&"fuse_main": {"type": PuzzleTypes.FUSE, "active": false, "label": "Fusible principal"},
			&"switch_main": {"type": PuzzleTypes.SWITCH, "active": false, "label": "Interruptor general"},
			&"switch_overload": {"type": PuzzleTypes.SWITCH, "active": true, "label": "Carga auxiliar"},
			&"not_overload": {"type": PuzzleTypes.NOT, "label": "Protección de sobrecarga"},
			&"and_line": {"type": PuzzleTypes.AND, "label": "Cuadro de línea"},
			&"relay_output": {"type": PuzzleTypes.RELAY, "label": "Suministro eléctrico"},
		},
		"connections": [
			[&"fuse_main", &"and_line"],
			[&"switch_main", &"and_line"],
			[&"switch_overload", &"not_overload"],
			[&"not_overload", &"and_line"],
			[&"and_line", &"relay_output"],
		],
		"output": &"relay_output",
		"allowed_types": [PuzzleTypes.SWITCH, PuzzleTypes.FUSE, PuzzleTypes.RELAY, PuzzleTypes.AND],
		"max_components": 9,
		"locked_components": [&"fuse_main", &"switch_main", &"switch_overload", &"not_overload",
				&"and_line", &"relay_output"],
		"base_difficulty": 1,
	}


## Silenciar la alarma y mantener la petición de apertura hasta que venza el retardo.
static func security() -> Dictionary:
	return {
		"components": {
			&"switch_request": {"type": PuzzleTypes.SWITCH, "active": false, "label": "Petición de apertura"},
			&"sensor_alarm": {"type": PuzzleTypes.SENSOR, "active": true, "label": "Sensor de alarma"},
			&"timer_delay": {"type": PuzzleTypes.TIMER, "duration": 4.0, "label": "Retardo de seguridad"},
			&"not_alarm": {"type": PuzzleTypes.NOT, "label": "Inversor de alarma"},
			&"and_release": {"type": PuzzleTypes.AND, "label": "Comprobación"},
			&"relay_output": {"type": PuzzleTypes.RELAY, "label": "Relé de apertura"},
		},
		"connections": [
			[&"switch_request", &"timer_delay"],
			[&"timer_delay", &"and_release"],
			[&"sensor_alarm", &"not_alarm"],
			[&"not_alarm", &"and_release"],
			[&"and_release", &"relay_output"],
		],
		"output": &"relay_output",
		"allowed_types": [PuzzleTypes.SWITCH, PuzzleTypes.SENSOR, PuzzleTypes.RELAY, PuzzleTypes.AND,
				PuzzleTypes.NOT, PuzzleTypes.TIMER],
		"max_components": 10,
		"locked_components": [&"switch_request", &"sensor_alarm", &"timer_delay", &"not_alarm",
				&"and_release", &"relay_output"],
		"base_difficulty": 2,
	}


## La puerta exige las tres condiciones. El científico la sella añadiendo condiciones a la salida.
static func decon() -> Dictionary:
	return {
		"components": {
			&"fuse_power": {"type": PuzzleTypes.FUSE, "active": false, "label": "Alimentación"},
			&"valve_pressure": {"type": PuzzleTypes.VALVE, "active": false, "label": "Presurización"},
			&"sensor_auth": {"type": PuzzleTypes.SENSOR, "active": false, "label": "Autorización"},
			&"and_door": {"type": PuzzleTypes.AND, "label": "Cierre de descontaminación"},
		},
		"connections": [
			[&"fuse_power", &"and_door"],
			[&"valve_pressure", &"and_door"],
			[&"sensor_auth", &"and_door"],
		],
		"output": &"and_door",
		"allowed_types": PuzzleTypes.ALL.duplicate(),
		"max_components": 12,
		"locked_components": [&"fuse_power", &"valve_pressure", &"sensor_auth", &"and_door"],
		"base_difficulty": 2,
	}
