## End-of-run summary: shows what happened so the next run can be played differently (the run loop's "learn" beat), plus where telemetry was saved for playtests.
class_name GameOverMenu
extends MenuPanel

signal restart_requested
signal title_requested


func open(wave: int, seconds: float, stats: Dictionary, telemetry_path: String) -> void:
	clear_column()
	add_label("The dark took your lantern.", 30, Color(0.85, 0.75, 1.0))
	add_label("Reached wave %d after %d:%02d" % [wave, floori(seconds / 60.0), int(seconds) % 60], 20)
	var accuracy := 0.0
	if int(stats["pulses"]) > 0:
		accuracy = float(stats["pulse_hits"]) / float(stats["pulses"])
	add_label("Shades banished %d    Embers gathered %d    Hits taken %d" % [
		stats["kills"], stats["embers"], stats["hits_taken"]], 16)
	add_label("Pulses %d  (%.1f shades per pulse)    Pulses refused %d" % [
		stats["pulses"], accuracy, stats["denied"]], 16)
	add_label(_tip(stats), 15, Color(1, 0.85, 0.55))
	add_label("Telemetry: %s" % telemetry_path, 11, Color(0.6, 0.6, 0.7))
	add_button("Sail again", restart_requested.emit)
	add_button("Title", title_requested.emit)
	show_menu()


## One concrete suggestion based on the run, so a loss teaches something.
func _tip(stats: Dictionary) -> String:
	if int(stats["denied"]) >= 5:
		return "Tip: pulses are refused when they would leave you with no light. Gather embers before you need a pulse."
	if int(stats["pulses"]) > 0 and float(stats["pulse_hits"]) / float(stats["pulses"]) < 1.0:
		return "Tip: let shades come into your light before pulsing - one pulse can catch several."
	if int(stats["hits_taken"]) >= 6:
		return "Tip: a pulse stuns everything it touches. Use it to make room, not only to kill."
	return "Tip: a brighter lantern burns more shades but draws them from further away."
