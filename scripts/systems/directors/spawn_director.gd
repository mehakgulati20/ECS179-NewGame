## Strategy interface for enemy pacing.
class_name SpawnDirector
extends RefCounted


func get_display_name() -> String:
	return "None"


func reset_for_wave(_wave: int) -> void:
	pass


## Returns how many shades to spawn this tick (usually 0 or 1).
func tick(_delta: float, _context: DirectorContext) -> int:
	return 0


## Maximum shades alive at once for the current wave.
func get_cap() -> int:
	return 0


## One line of state for the F3 debug overlay.
func debug_text() -> String:
	return ""
