extends TestCase

const S := ShadeBrain.State


func test_far_shade_drifts() -> void:
	assert_eq(ShadeBrain.next_state(S.DRIFT, 3.0, 0.0, 500.0, 100.0, 150.0), S.DRIFT)


func test_shade_in_aggro_ring_stalks() -> void:
	assert_eq(ShadeBrain.next_state(S.DRIFT, 3.0, 0.0, 120.0, 100.0, 150.0), S.STALK)


func test_shade_inside_light_burns() -> void:
	assert_eq(ShadeBrain.next_state(S.STALK, 3.0, 0.0, 80.0, 100.0, 150.0), S.BURNING)


func test_stun_overrides_burning() -> void:
	assert_eq(ShadeBrain.next_state(S.BURNING, 3.0, 0.5, 80.0, 100.0, 150.0), S.STUNNED)


func test_death_overrides_everything() -> void:
	assert_eq(ShadeBrain.next_state(S.STUNNED, 0.0, 0.5, 80.0, 100.0, 150.0), S.DYING)


func test_dying_is_terminal() -> void:
	assert_eq(ShadeBrain.next_state(S.DYING, 5.0, 0.0, 500.0, 100.0, 150.0), S.DYING)


func test_shrinking_light_releases_shade_back_to_stalking() -> void:
	assert_eq(ShadeBrain.next_state(S.BURNING, 3.0, 0.0, 90.0, 70.0, 105.0), S.STALK)


func test_burning_is_slower_than_stalking() -> void:
	assert_true(ShadeBrain.speed_factor(S.BURNING) < ShadeBrain.speed_factor(S.STALK))
	assert_almost(ShadeBrain.speed_factor(S.STUNNED), 0.0)
