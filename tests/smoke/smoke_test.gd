## End-to-end smoke test: loads the real main scene with autoloads, plays it with a crude bot and checks the run loop transitions (wave -> harbor -> buy -> next wave -> pause -> death -> summary).
extends Node

const MAIN_SCENE := preload("res://scenes/main.tscn")

var _failures: Array[String] = []


func _ready() -> void:
	RunSettings.seed_value = 42
	Telemetry.enabled = false
	_run.call_deferred()


func _run() -> void:
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	var player := main.get_node("World/Player") as Player
	var harbor := main.get_node("HarborMenu") as HarborMenu
	var game_over := main.get_node("GameOverMenu") as GameOverMenu
	await _frames(2)
	_check(int(main.get("wave")) == 1, "run starts on wave 1")

	Input.action_press(&"move_right")
	var pulses := 0
	for frame in 900:
		if frame % 120 == 0:
			Input.action_release(&"move_right" if frame % 240 == 0 else &"move_up")
			Input.action_press(&"move_up" if frame % 240 == 0 else &"move_right")
		if frame % 45 == 0 and _shade_near(player, player.pulse_radius()):
			if player.try_pulse():
				pulses += 1
		await get_tree().physics_frame
	Input.action_release(&"move_up")
	Input.action_release(&"move_right")
	var stats: Dictionary = main.get("stats")
	_check(main.get_node("World/Shades").get_child_count() > 0 or int(stats["kills"]) > 0, "director spawned shades")
	print("  bot: pulses %d, stats %s, light %.1f" % [pulses, str(stats), player.reserve.current])

	main.set("wave_time", main.get("WAVE_SECONDS"))
	await _frames(70)
	_check(harbor.is_open(), "harbor opens after the wave timer")
	_check(main.get_node("World").process_mode == Node.PROCESS_MODE_DISABLED, "world frozen in harbor")

	main.set("purse", 20)
	var wick := load("res://resources/upgrades/wide_wick.tres") as UpgradeDefinition
	var tuning := main.get("tuning") as LightTuning
	var radius_before := tuning.max_radius
	harbor.refresh(20)
	_press_button(harbor, wick.display_name)
	_check(tuning.max_radius > radius_before, "upgrade changes the run's tuning")
	_check(int(main.get("purse")) == 20 - wick.cost_for_level(0), "upgrade charges the purse")
	var disk := load("res://resources/tuning/baseline.tres") as LightTuning
	_check(is_equal_approx(disk.max_radius, radius_before), "upgrade did not edit the .tres on disk")

	_press_button(harbor, "Set sail")
	await _frames(2)
	_check(int(main.get("wave")) == 2, "set sail starts wave 2")
	_check(not harbor.is_open(), "harbor closes")

	get_tree().paused = true
	var t0: float = main.get("wave_time")
	await _frames(30)
	_check(is_equal_approx(float(main.get("wave_time")), t0), "wave clock frozen while paused")
	get_tree().paused = false

	player.reserve.drain(10000.0)
	await _frames(70)
	_check(int(main.get("phase")) == 2, "phase is GAME_OVER after light hits zero")
	_check(game_over.is_open(), "game over summary shown")
	_check(is_equal_approx(Engine.time_scale, 1.0), "time scale restored after hit-stops")

	if _failures.is_empty():
		print("SMOKE TEST PASSED")
		get_tree().quit(0)
	else:
		for failure in _failures:
			printerr("  FAIL  ", failure)
		print("SMOKE TEST FAILED (%d)" % _failures.size())
		get_tree().quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  PASS  ", label)
	else:
		_failures.append(label)


## Presses the menu button whose text starts with `prefix`, exactly as a click would.
func _press_button(menu: MenuPanel, prefix: String) -> void:
	for child in menu.column.get_children():
		var button := child as Button
		if button != null and button.text.begins_with(prefix):
			_check(not button.disabled, "button '%s' is enabled" % prefix)
			button.pressed.emit()
			return
	_failures.append("no button starting with '%s'" % prefix)


func _shade_near(player: Player, radius: float) -> bool:
	for node in get_tree().get_nodes_in_group(&"shades"):
		var shade := node as Shade
		if shade.is_alive() and shade.global_position.distance_to(player.global_position) <= radius:
			return true
	return false


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
