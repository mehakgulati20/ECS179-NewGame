## Minimal unit-test base class.
class_name TestCase
extends RefCounted

var failures: Array[String] = []
var current_test := ""


func assert_true(condition: bool, message: String = "") -> void:
	if not condition:
		_fail("expected true. %s" % message)


func assert_false(condition: bool, message: String = "") -> void:
	if condition:
		_fail("expected false. %s" % message)


func assert_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	if actual != expected:
		_fail("expected %s, got %s. %s" % [str(expected), str(actual), message])


func assert_almost(actual: float, expected: float, tolerance: float = 0.001, message: String = "") -> void:
	if absf(actual - expected) > tolerance:
		_fail("expected %.4f +/- %.4f, got %.4f. %s" % [expected, tolerance, actual, message])


func _fail(text: String) -> void:
	failures.append("%s: %s" % [current_test, text])
