## Global event bus (Observer).
extends Node

signal run_started(settings: Dictionary)
signal wave_started(wave: int)
signal wave_cleared(wave: int, light: float, purse: int)
signal player_hit(amount: float, source_position: Vector2)
signal pulse_fired(origin: Vector2, radius: float, hits: int)
signal pulse_denied(reason: StringName)
signal shade_spawned(position: Vector2)
signal shade_killed(position: Vector2, cause: StringName)
signal ember_collected(purse: int)
signal upgrade_bought(upgrade_id: StringName, level: int, cost: int)
signal player_died(wave: int, survived_seconds: float, stats: Dictionary)
