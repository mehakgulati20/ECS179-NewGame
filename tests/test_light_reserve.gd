extends TestCase


func test_starts_clamped_to_maximum() -> void:
	var reserve := LightReserve.new(100.0, 150.0)
	assert_almost(reserve.current, 100.0)


func test_spend_succeeds_and_reduces_light() -> void:
	var reserve := LightReserve.new(100.0, 50.0)
	assert_true(reserve.try_spend(12.0))
	assert_almost(reserve.current, 38.0)


func test_spend_that_would_empty_reserve_is_refused() -> void:
	var reserve := LightReserve.new(100.0, 12.0)
	assert_false(reserve.try_spend(12.0), "spending exactly all light must be refused")
	assert_almost(reserve.current, 12.0, 0.001, "refused spend must not change light")


func test_negative_spend_is_refused() -> void:
	var reserve := LightReserve.new(100.0, 50.0)
	assert_false(reserve.try_spend(-10.0))
	assert_almost(reserve.current, 50.0)


func test_drain_can_empty_and_emits_depleted_once() -> void:
	var reserve := LightReserve.new(100.0, 10.0)
	var count := [0]
	reserve.depleted.connect(func() -> void: count[0] += 1)
	reserve.drain(25.0)
	reserve.drain(5.0)
	assert_almost(reserve.current, 0.0)
	assert_true(reserve.is_empty())
	assert_eq(count[0], 1, "depleted must fire exactly once")


func test_restore_clamps_to_maximum() -> void:
	var reserve := LightReserve.new(100.0, 90.0)
	reserve.restore(30.0)
	assert_almost(reserve.current, 100.0)


func test_raising_maximum_grants_the_added_capacity() -> void:
	var reserve := LightReserve.new(100.0, 40.0)
	reserve.set_maximum(120.0)
	assert_almost(reserve.maximum, 120.0)
	assert_almost(reserve.current, 60.0)


func test_changed_signal_reports_new_value() -> void:
	var reserve := LightReserve.new(100.0, 50.0)
	var seen := []
	reserve.changed.connect(func(current: float, _maximum: float) -> void: seen.append(current))
	reserve.drain(5.0)
	assert_eq(seen.size(), 1)
	assert_almost(float(seen[0]), 45.0)
