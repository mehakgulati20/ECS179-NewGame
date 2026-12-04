## Headless test runner.
extends SceneTree

const TEST_DIR := "res://tests/"


func _initialize() -> void:
	var total := 0
	var failed := 0
	var files := Array(DirAccess.get_files_at(TEST_DIR))
	files.sort()
	for file: String in files:
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		var script := load(TEST_DIR + file) as GDScript
		if script == null:
			printerr("  LOAD FAILED ", file)
			failed += 1
			continue
		for method: Dictionary in script.get_script_method_list():
			var method_name: String = method["name"]
			if not method_name.begins_with("test_"):
				continue
			var test := script.new() as TestCase
			test.current_test = "%s::%s" % [file.get_basename(), method_name]
			test.call(method_name)
			total += 1
			if test.failures.is_empty():
				print("  PASS  ", test.current_test)
			else:
				failed += 1
				for failure in test.failures:
					printerr("  FAIL  ", failure)
	print("\n%d tests, %d failed" % [total, failed])
	quit(1 if failed > 0 else 0)
