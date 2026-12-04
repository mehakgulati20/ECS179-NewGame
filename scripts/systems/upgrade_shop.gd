## Tracks upgrade levels and applies purchases to a LightTuning.
class_name UpgradeShop
extends RefCounted

var _levels: Dictionary = {}


func level_of(upgrade: UpgradeDefinition) -> int:
	return int(_levels.get(upgrade.id, 0))


func is_maxed(upgrade: UpgradeDefinition) -> bool:
	return level_of(upgrade) >= upgrade.max_level


func next_cost(upgrade: UpgradeDefinition) -> int:
	return upgrade.cost_for_level(level_of(upgrade))


func can_buy(upgrade: UpgradeDefinition, purse: int) -> bool:
	return not is_maxed(upgrade) and purse >= next_cost(upgrade)


## Applies one level of `upgrade` to `tuning` and returns the remaining purse or -1 if the purchase was not allowed (purse unchanged in that case).
func buy(upgrade: UpgradeDefinition, tuning: LightTuning, purse: int) -> int:
	if not can_buy(upgrade, purse):
		return -1
	if not (upgrade.stat in tuning):
		push_error("Upgrade %s targets unknown stat '%s'" % [upgrade.id, upgrade.stat])
		return -1
	var cost := next_cost(upgrade)
	var old_value: float = tuning.get(upgrade.stat)
	tuning.set(upgrade.stat, old_value + upgrade.amount)
	_levels[upgrade.id] = level_of(upgrade) + 1
	return purse - cost


## Simple bot policy shared by the simulator: buy the cheapest affordable upgrade repeatedly.
func buy_cheapest_until_broke(upgrades: Array[UpgradeDefinition], tuning: LightTuning, purse: int) -> Dictionary:
	var bought: Array[StringName] = []
	while true:
		var best: UpgradeDefinition = null
		for upgrade in upgrades:
			if can_buy(upgrade, purse) and (best == null or next_cost(upgrade) < next_cost(best)):
				best = upgrade
		if best == null:
			break
		purse = buy(best, tuning, purse)
		bought.append(best.id)
	return {"purse": purse, "bought": bought}
