## Which experimental condition the next run uses.
extends Node

enum DirectorKind { SCRIPTED, ADAPTIVE }

const TUNINGS := {
	"baseline": "res://resources/tuning/baseline.tres",
	"no_drain": "res://resources/tuning/no_drain.tres",
}
const UPGRADE_PATHS: Array[String] = [
	"res://resources/upgrades/wide_wick.tres",
	"res://resources/upgrades/deep_reservoir.tres",
	"res://resources/upgrades/focused_pulse.tres",
	"res://resources/upgrades/light_oars.tres",
	"res://resources/upgrades/hot_flame.tres",
	"res://resources/upgrades/steady_flame.tres",
]

var tuning_key := "baseline"
var director_kind: DirectorKind = DirectorKind.SCRIPTED
var feedback_enabled := true
## 0 means "pick a random seed per run".
var seed_value := 0


func _ready() -> void:
	apply_arguments(OS.get_cmdline_user_args())


func apply_arguments(args: PackedStringArray) -> void:
	for arg in args:
		var parts := arg.trim_prefix("--").split("=", true, 1)
		if parts.size() != 2:
			continue
		var key := parts[0]
		var value := parts[1]
		match key:
			"tuning":
				if TUNINGS.has(value):
					tuning_key = value
				else:
					push_warning("Unknown tuning '%s'; keeping '%s'" % [value, tuning_key])
			"director":
				director_kind = DirectorKind.ADAPTIVE if value == "adaptive" else DirectorKind.SCRIPTED
			"feedback":
				feedback_enabled = value != "off"
			"seed":
				seed_value = value.to_int()


## Returns a fresh copy so upgrades bought during a run never edit the .tres on disk.
func load_tuning() -> LightTuning:
	var base := load(TUNINGS[tuning_key]) as LightTuning
	return base.duplicate() as LightTuning


func load_upgrades() -> Array[UpgradeDefinition]:
	var result: Array[UpgradeDefinition] = []
	for path in UPGRADE_PATHS:
		result.append(load(path) as UpgradeDefinition)
	return result


static func make_director(kind: DirectorKind) -> SpawnDirector:
	if kind == DirectorKind.ADAPTIVE:
		return AdaptiveDirector.new()
	return ScriptedDirector.new()


func director_name() -> String:
	return "adaptive" if director_kind == DirectorKind.ADAPTIVE else "scripted"


func describe() -> Dictionary:
	return {
		"tuning": tuning_key,
		"director": director_name(),
		"feedback": "on" if feedback_enabled else "off",
	}


func cycle_tuning() -> void:
	var keys := TUNINGS.keys()
	tuning_key = keys[(keys.find(tuning_key) + 1) % keys.size()]


func cycle_director() -> void:
	director_kind = DirectorKind.ADAPTIVE if director_kind == DirectorKind.SCRIPTED else DirectorKind.SCRIPTED
