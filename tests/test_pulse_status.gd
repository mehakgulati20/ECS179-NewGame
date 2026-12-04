extends TestCase


func test_ready_when_cooled_and_bright() -> void:
	var reserve := LightReserve.new(100.0, 50.0)
	assert_eq(PulseStatus.evaluate(0.0, reserve, 10.0), PulseStatus.State.READY)


func test_cooldown_wins_over_low_light() -> void:
	var reserve := LightReserve.new(100.0, 5.0)
	assert_eq(PulseStatus.evaluate(0.3, reserve, 10.0), PulseStatus.State.COOLDOWN)


func test_too_dim_when_pulse_would_empty_reserve() -> void:
	var reserve := LightReserve.new(100.0, 10.0)
	assert_eq(PulseStatus.evaluate(0.0, reserve, 10.0), PulseStatus.State.TOO_DIM)


func test_labels_are_distinct_and_show_cost() -> void:
	var ready := PulseStatus.label_for(PulseStatus.State.READY, 10.0)
	var cooling := PulseStatus.label_for(PulseStatus.State.COOLDOWN, 10.0)
	var dim := PulseStatus.label_for(PulseStatus.State.TOO_DIM, 10.0)
	assert_true(ready != cooling and cooling != dim and ready != dim)
	assert_true(ready.contains("10"), ready)
	assert_true(dim.contains("10"), dim)
