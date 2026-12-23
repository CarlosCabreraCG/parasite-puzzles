extends Node
## Uso: godot --headless --path . res://tests/run_tests.tscn -- --only=core
## Descubre tests/test_*.gd; --only filtra por el nombre exacto tras "test_".

var _errors := ErrorCounter.new()


func _ready() -> void:
	OS.add_logger(_errors)
	var only := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--only="):
			only = argument.trim_prefix("--only=")
	var ran := 0
	var failed := 0
	for file in DirAccess.get_files_at("res://tests"):
		if not file.begins_with("test_") or not file.ends_with(".gd") or file == "test_case.gd":
			continue
		if only != "" and file != "test_%s.gd" % only:
			continue
		var script := load("res://tests/" + file) as GDScript
		if script == null or not script.can_instantiate():
			printerr("FAIL %s: no compila" % file)
			failed += 1
			continue
		for method in script.get_script_method_list():
			if method.name.begins_with("test_"):
				ran += 1
				if not await _run(script, file, method.name):
					failed += 1
	print("RESULT ran=%d failed=%d" % [ran, failed])
	OS.remove_logger(_errors)
	get_tree().quit(0 if ran > 0 and failed == 0 else 1)


func _run(script: GDScript, file: String, method: String) -> bool:
	var test := script.new() as TestCase
	GameState.reset()
	ConsciousnessManager.transition_seconds = 0.0
	_errors.take()
	add_child(test)
	await test.before_each()
	await test.call(method)
	await test.after_each()
	var problems := test.failures.duplicate()
	var error_count := _errors.take()
	if error_count != test.expected_errors:
		problems.append("errores de motor: %d (esperados %d)" % [error_count, test.expected_errors])
	if test.assertions == 0:
		problems.append("sin comprobaciones")
	test.queue_free()
	await get_tree().process_frame
	print("%s %s::%s" % ["ok  " if problems.is_empty() else "FAIL", file, method])
	for problem: String in problems:
		print("       ", problem)
	return problems.is_empty()
