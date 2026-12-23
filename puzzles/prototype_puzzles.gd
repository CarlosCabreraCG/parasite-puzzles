class_name PrototypePuzzles
extends RefCounted
## Definiciones de los mecanismos de la instalación. `label` es el nombre visible en paneles.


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
		Ids.PUZZLE_OPTICS: optics(),
		Ids.PUZZLE_WEIGHTS: weights(),
		Ids.PUZZLE_ARCHIVE: archive(),
		Ids.PUZZLE_COOLING: cooling(),
		Ids.PUZZLE_CORE: core(),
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
		"allowed_types": PuzzleTypes.BUILDABLE.duplicate(),
		"max_components": 12,
		"locked_components": [&"fuse_power", &"valve_pressure", &"sensor_auth", &"and_door"],
		"base_difficulty": 2,
	}


## Llevar el haz hasta el receptor girando los espejos y apartando lo que lo tape.
static func optics() -> Dictionary:
	return _fixed({
		&"beam_receiver": {"type": PuzzleTypes.BEAM, "label": "Receptor del haz"},
		&"relay_output": {"type": PuzzleTypes.RELAY, "label": "Cierre del bioarchivo"},
	}, [[&"beam_receiver", &"relay_output"]], &"relay_output", 2)


## Peso en los dos platos de los extremos y nada en el central.
static func weights() -> Dictionary:
	return _fixed({
		&"plate_north": {"type": PuzzleTypes.PLATE, "label": "Plato norte"},
		&"plate_middle": {"type": PuzzleTypes.PLATE, "label": "Plato central"},
		&"plate_south": {"type": PuzzleTypes.PLATE, "label": "Plato sur"},
		&"balance_pans": {"type": PuzzleTypes.BALANCE, "label": "Balanza"},
		&"not_middle": {"type": PuzzleTypes.NOT, "label": "Plato central vacío"},
		&"and_lock": {"type": PuzzleTypes.AND, "label": "Paso al archivo"},
	}, [
		[&"plate_north", &"balance_pans"],
		[&"plate_middle", &"balance_pans"],
		[&"plate_south", &"balance_pans"],
		[&"plate_middle", &"not_middle"],
		[&"balance_pans", &"and_lock"],
		[&"not_middle", &"and_lock"],
	], &"and_lock", 2)


## Clave de tres símbolos; las pistas están repartidas por la instalación (WorldContent.DOCUMENTS).
static func archive() -> Dictionary:
	return _fixed({
		&"dial_first": {"type": PuzzleTypes.DIAL, "code": 1, "label": "Primera rueda"},
		&"dial_second": {"type": PuzzleTypes.DIAL, "code": 5, "value": 2, "label": "Segunda rueda"},
		&"dial_third": {"type": PuzzleTypes.DIAL, "code": 3, "value": 4, "label": "Tercera rueda"},
		&"and_lock": {"type": PuzzleTypes.AND, "label": "Cerradura del archivo"},
	}, [
		[&"dial_first", &"and_lock"],
		[&"dial_second", &"and_lock"],
		[&"dial_third", &"and_lock"],
	], &"and_lock", 3)


## Abrir las cuatro válvulas en el orden del procedimiento.
static func cooling() -> Dictionary:
	return _fixed({
		&"valve_intake": {"type": PuzzleTypes.VALVE, "label": "Toma de agua"},
		&"valve_return": {"type": PuzzleTypes.VALVE, "label": "Retorno"},
		&"valve_purge": {"type": PuzzleTypes.VALVE, "label": "Purga de vapor"},
		&"valve_exchanger": {"type": PuzzleTypes.VALVE, "label": "Intercambiador"},
		&"sequencer_start": {"type": PuzzleTypes.SEQUENCER, "label": "Secuencia de arranque"},
		&"relay_output": {"type": PuzzleTypes.RELAY, "label": "Caudal al núcleo"},
	}, [
		[&"valve_purge", &"sequencer_start"],
		[&"valve_intake", &"sequencer_start"],
		[&"valve_exchanger", &"sequencer_start"],
		[&"valve_return", &"sequencer_start"],
		[&"sequencer_start", &"relay_output"],
	], &"relay_output", 3)


## Cada barra arrastra a sus vecinas; hay que insertar las cuatro.
static func core() -> Dictionary:
	return _fixed({
		&"rod_1": {"type": PuzzleTypes.SWITCH, "label": "Barra 1"},
		&"rod_2": {"type": PuzzleTypes.SWITCH, "active": true, "label": "Barra 2"},
		&"rod_3": {"type": PuzzleTypes.SWITCH, "label": "Barra 3"},
		&"rod_4": {"type": PuzzleTypes.SWITCH, "label": "Barra 4"},
		&"gear_a": {"type": PuzzleTypes.GEAR, "label": "Acoplamiento A"},
		&"gear_b": {"type": PuzzleTypes.GEAR, "label": "Acoplamiento B"},
		&"gear_c": {"type": PuzzleTypes.GEAR, "label": "Acoplamiento C"},
		&"and_rods": {"type": PuzzleTypes.AND, "label": "Barras insertadas"},
	}, [
		[&"rod_1", &"gear_a"], [&"rod_2", &"gear_a"],
		[&"rod_2", &"gear_b"], [&"rod_3", &"gear_b"],
		[&"rod_3", &"gear_c"], [&"rod_4", &"gear_c"],
		[&"rod_1", &"and_rods"], [&"rod_2", &"and_rods"],
		[&"rod_3", &"and_rods"], [&"rod_4", &"and_rods"],
	], &"and_rods", 3)


## Mecanismo de la instalación que se resuelve pero no se amplía.
static func _fixed(components: Dictionary, connections: Array, output: StringName,
		difficulty: int) -> Dictionary:
	return {
		"components": components, "connections": connections, "output": output,
		"allowed_types": [], "max_components": components.size(),
		"locked_components": components.keys(), "base_difficulty": difficulty,
	}
