extends TestCase


func test_radius_is_linear_between_min_and_max() -> void:
	var tuning := LightTuning.new()
	assert_almost(tuning.radius_for(0.0), tuning.min_radius)
	assert_almost(tuning.radius_for(tuning.max_light), tuning.max_radius)
	assert_almost(tuning.radius_for(tuning.max_light / 2.0), (tuning.min_radius + tuning.max_radius) / 2.0)


func test_radius_clamps_out_of_range_light() -> void:
	var tuning := LightTuning.new()
	assert_almost(tuning.radius_for(-50.0), tuning.min_radius)
	assert_almost(tuning.radius_for(tuning.max_light * 3.0), tuning.max_radius)


func test_zero_max_light_does_not_divide_by_zero() -> void:
	var tuning := LightTuning.new()
	tuning.max_light = 0.0
	assert_almost(tuning.radius_for(10.0), tuning.min_radius)


func test_embers_restore_more_when_dim() -> void:
	var tuning := LightTuning.new()
	assert_almost(tuning.ember_restore_for(0.0), tuning.ember_value)
	assert_almost(tuning.ember_restore_for(1.0), tuning.ember_value * tuning.ember_full_light_factor)
	assert_true(tuning.ember_restore_for(0.2) > tuning.ember_restore_for(0.8))


func test_wave_scaling_starts_at_base_values() -> void:
	var tuning := LightTuning.new()
	assert_almost(tuning.shade_speed_for_wave(1), tuning.shade_speed)
	assert_almost(tuning.shade_hp_for_wave(1), tuning.shade_hp)
	assert_true(tuning.shade_speed_for_wave(5) > tuning.shade_speed)


func test_shipped_tuning_files_load() -> void:
	for path: String in ["res://resources/tuning/baseline.tres", "res://resources/tuning/no_drain.tres"]:
		var tuning := load(path) as LightTuning
		assert_true(tuning != null, path)
		if tuning:
			assert_true(tuning.start_light <= tuning.max_light, "%s starts above max" % path)
			assert_true(tuning.pulse_cost < tuning.start_light, "%s cannot pulse at start" % path)
