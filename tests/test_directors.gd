extends TestCase


func _run(director: SpawnDirector, seconds: float, context: DirectorContext) -> int:
	var spawned := 0
	var steps := int(seconds * 60.0)
	for i in steps:
		var count := director.tick(1.0 / 60.0, context)
		spawned += count
		context.alive += count
	return spawned


func test_scripted_interval_shrinks_and_cap_grows() -> void:
	assert_true(ScriptedDirector.interval_for_wave(3) < ScriptedDirector.interval_for_wave(1))
	assert_true(ScriptedDirector.cap_for_wave(3) > ScriptedDirector.cap_for_wave(1))
	assert_almost(ScriptedDirector.interval_for_wave(50), ScriptedDirector.MIN_INTERVAL)


func test_scripted_never_exceeds_cap() -> void:
	var director := ScriptedDirector.new()
	director.reset_for_wave(1)
	var context := DirectorContext.new()
	_run(director, 60.0, context)
	assert_eq(context.alive, ScriptedDirector.cap_for_wave(1))


func test_scripted_is_deterministic() -> void:
	var a := ScriptedDirector.new()
	var b := ScriptedDirector.new()
	a.reset_for_wave(2)
	b.reset_for_wave(2)
	var ctx_a := DirectorContext.new()
	var ctx_b := DirectorContext.new()
	assert_eq(_run(a, 5.0, ctx_a), _run(b, 5.0, ctx_b))


func test_scripted_large_delta_does_not_burst_past_cap() -> void:
	var director := ScriptedDirector.new()
	director.reset_for_wave(1)
	var context := DirectorContext.new()
	var count := director.tick(30.0, context)
	assert_eq(count, ScriptedDirector.cap_for_wave(1))


func test_intensity_formula_bounds() -> void:
	assert_almost(AdaptiveDirector.compute_intensity(0.0, 1.0, 0, 10), 0.0)
	assert_almost(AdaptiveDirector.compute_intensity(1.0, 0.0, 10, 10), 1.0)
	assert_almost(AdaptiveDirector.compute_intensity(5.0, -3.0, 99, 10), 1.0, 0.001, "must clamp")


func test_adaptive_relaxes_after_heavy_damage() -> void:
	var director := AdaptiveDirector.new()
	director.reset_for_wave(1)
	var context := DirectorContext.new()
	context.light_ratio = 0.2
	context.damage_this_tick = 60.0
	director.tick(1.0 / 60.0, context)
	assert_eq(director.phase, AdaptiveDirector.Phase.RELAX)
	context.damage_this_tick = 0.0
	assert_eq(_run(director, 2.0, context), 0, "no spawns during relax")


func test_adaptive_resumes_building_when_calm() -> void:
	var director := AdaptiveDirector.new()
	director.reset_for_wave(1)
	var context := DirectorContext.new()
	context.damage_this_tick = 60.0
	context.light_ratio = 0.2
	director.tick(1.0 / 60.0, context)
	context.damage_this_tick = 0.0
	context.light_ratio = 1.0
	_run(director, AdaptiveDirector.RELAX_SECONDS + 6.0, context)
	assert_eq(director.phase, AdaptiveDirector.Phase.BUILD)


func test_calm_adaptive_spawns_faster_than_scripted() -> void:
	var scripted := ScriptedDirector.new()
	var adaptive := AdaptiveDirector.new()
	scripted.reset_for_wave(4)
	adaptive.reset_for_wave(4)
	var a := DirectorContext.new()
	var b := DirectorContext.new()
	var scripted_count := 0
	var adaptive_count := 0
	for i in 600:
		scripted_count += scripted.tick(1.0 / 60.0, a)
		adaptive_count += adaptive.tick(1.0 / 60.0, b)
	assert_true(adaptive_count > scripted_count, "%d vs %d" % [adaptive_count, scripted_count])
