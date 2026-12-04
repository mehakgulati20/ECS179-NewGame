extends TestCase


func _upgrade(stat: StringName = &"max_radius", amount: float = 10.0, max_level: int = 2) -> UpgradeDefinition:
	var upgrade := UpgradeDefinition.new()
	upgrade.id = &"test_upgrade"
	upgrade.stat = stat
	upgrade.amount = amount
	upgrade.base_cost = 4
	upgrade.cost_growth = 2.0
	upgrade.max_level = max_level
	return upgrade


func test_cost_grows_per_level() -> void:
	var upgrade := _upgrade()
	assert_eq(upgrade.cost_for_level(0), 4)
	assert_eq(upgrade.cost_for_level(1), 8)


func test_buy_applies_stat_and_charges() -> void:
	var shop := UpgradeShop.new()
	var tuning := LightTuning.new()
	var before := tuning.max_radius
	var purse := shop.buy(_upgrade(), tuning, 10)
	assert_eq(purse, 6)
	assert_almost(tuning.max_radius, before + 10.0)
	assert_eq(shop.level_of(_upgrade()), 1)


func test_cannot_buy_when_broke() -> void:
	var shop := UpgradeShop.new()
	var tuning := LightTuning.new()
	assert_eq(shop.buy(_upgrade(), tuning, 3), -1)
	assert_eq(shop.level_of(_upgrade()), 0)


func test_cannot_exceed_max_level() -> void:
	var shop := UpgradeShop.new()
	var tuning := LightTuning.new()
	var upgrade := _upgrade(&"max_radius", 10.0, 1)
	shop.buy(upgrade, tuning, 100)
	assert_true(shop.is_maxed(upgrade))
	assert_eq(shop.buy(upgrade, tuning, 100), -1)


func test_buying_does_not_modify_shared_tuning_resource() -> void:
	var original := load("res://resources/tuning/baseline.tres") as LightTuning
	var before := original.max_radius
	var copy := original.duplicate() as LightTuning
	UpgradeShop.new().buy(_upgrade(), copy, 100)
	assert_almost(original.max_radius, before)


func test_every_shipped_upgrade_targets_a_real_stat() -> void:
	var tuning := LightTuning.new()
	for path: String in DirAccess.get_files_at("res://resources/upgrades/"):
		if not path.ends_with(".tres"):
			continue
		var upgrade := load("res://resources/upgrades/" + path) as UpgradeDefinition
		assert_true(upgrade != null, path)
		if upgrade:
			assert_true(upgrade.stat in tuning, "%s -> %s" % [path, upgrade.stat])
			assert_true(upgrade.base_cost > 0, path)


func test_steady_flame_lowers_contact_drain_to_its_cap() -> void:
	var upgrade := load("res://resources/upgrades/steady_flame.tres") as UpgradeDefinition
	var shared := load("res://resources/tuning/baseline.tres") as LightTuning
	var shared_before := shared.contact_drain
	var tuning := shared.duplicate() as LightTuning
	var shop := UpgradeShop.new()
	assert_eq(shop.next_cost(upgrade), 4)
	var purse := shop.buy(upgrade, tuning, 4)
	assert_eq(purse, 0)
	assert_almost(tuning.contact_drain, shared_before - 3.0)
	shop.buy(upgrade, tuning, 100)
	shop.buy(upgrade, tuning, 100)
	assert_true(shop.is_maxed(upgrade))
	assert_eq(shop.buy(upgrade, tuning, 100), -1)
	assert_almost(tuning.contact_drain, shared_before - 9.0)
	assert_true(tuning.contact_drain > 0.0)
	assert_almost(shared.contact_drain, shared_before)


func test_steady_flame_is_offered_in_harbor() -> void:
	var settings := load("res://scripts/autoload/run_settings.gd") as GDScript
	var paths: Array = settings.get_script_constant_map()["UPGRADE_PATHS"]
	assert_true(paths.has("res://resources/upgrades/steady_flame.tres"))


func test_cheapest_policy_spends_down() -> void:
	var shop := UpgradeShop.new()
	var tuning := LightTuning.new()
	var upgrades: Array[UpgradeDefinition] = [_upgrade(&"max_radius", 10.0, 5)]
	var result := shop.buy_cheapest_until_broke(upgrades, tuning, 13)
	assert_eq(int(result["purse"]), 1)
	assert_eq((result["bought"] as Array).size(), 2)
