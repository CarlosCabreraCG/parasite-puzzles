class_name TestCase
extends Node
## Base de las pruebas. Los métodos test_* pueden usar await. El estado global se reinicia antes de cada uno.

var failures: Array[String] = []
var assertions := 0
## Número exacto de errores de motor que la prueba provoca a propósito.
var expected_errors := 0


func before_each() -> void:
	pass


func after_each() -> void:
	pass


func check(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures.append(message)


func check_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	assertions += 1
	if typeof(actual) != typeof(expected) or actual != expected:
		failures.append("%s: esperado <%s>, obtenido <%s>" % [message, expected, actual])
