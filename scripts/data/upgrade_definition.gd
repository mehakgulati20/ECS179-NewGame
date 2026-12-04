## One purchasable harbor upgrade.
class_name UpgradeDefinition
extends Resource

@export var id: StringName
@export var display_name := ""
@export_multiline var description := ""
## Name of the LightTuning property this upgrade changes.
@export var stat: StringName
@export var amount := 0.0
@export var base_cost := 4
@export var cost_growth := 1.6
@export var max_level := 4


func cost_for_level(level: int) -> int:
	return int(round(float(base_cost) * pow(cost_growth, float(level))))
