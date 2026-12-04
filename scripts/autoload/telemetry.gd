## Writes one JSON object per line for every gameplay event during a run, so playtest sessions can be compared across conditions with tools/analyze_telemetry.py.
extends Node

const DIRECTORY := "user://telemetry"

var enabled := true
var current_path := ""
var _file: FileAccess
var _run_start_msec := 0


func _ready() -> void:
	if "--no-telemetry" in OS.get_cmdline_user_args():
		enabled = false
	Events.run_started.connect(_on_run_started)
	Events.wave_started.connect(func(wave: int) -> void: record("wave_started", {"wave": wave}))
	Events.wave_cleared.connect(_on_wave_cleared)
	Events.player_hit.connect(func(amount: float, _from: Vector2) -> void: record("player_hit", {"amount": amount}))
	Events.pulse_fired.connect(func(_at: Vector2, radius: float, hits: int) -> void:
		record("pulse", {"radius": snappedf(radius, 0.1), "hits": hits}))
	Events.pulse_denied.connect(func(reason: StringName) -> void: record("pulse_denied", {"reason": reason}))
	Events.shade_killed.connect(func(_at: Vector2, cause: StringName) -> void: record("shade_killed", {"cause": cause}))
	Events.ember_collected.connect(func(purse: int) -> void: record("ember", {"purse": purse}))
	Events.upgrade_bought.connect(func(id: StringName, level: int, cost: int) -> void:
		record("upgrade", {"id": id, "level": level, "cost": cost}))
	Events.player_died.connect(_on_player_died)


func _on_run_started(settings: Dictionary) -> void:
	_close()
	if not enabled:
		return
	DirAccess.make_dir_recursive_absolute(DIRECTORY)
	var stamp := Time.get_datetime_string_from_system(false, true).replace(":", "-").replace(" ", "_")
	current_path = "%s/run_%s.jsonl" % [DIRECTORY, stamp]
	var suffix := 2
	while FileAccess.file_exists(current_path):
		current_path = "%s/run_%s_%d.jsonl" % [DIRECTORY, stamp, suffix]
		suffix += 1
	_file = FileAccess.open(current_path, FileAccess.WRITE)
	if _file == null:
		push_warning("Telemetry disabled: cannot open %s (%s)" % [current_path, FileAccess.get_open_error()])
		return
	_run_start_msec = Time.get_ticks_msec()
	record("run_started", settings)


func _on_wave_cleared(wave: int, light: float, purse: int) -> void:
	record("wave_cleared", {"wave": wave, "light": snappedf(light, 0.1), "purse": purse})
	if _file:
		_file.flush()


func _on_player_died(wave: int, survived_seconds: float, stats: Dictionary) -> void:
	var data := stats.duplicate()
	data["wave"] = wave
	data["survived"] = snappedf(survived_seconds, 0.01)
	record("player_died", data)
	_close()


func record(event_name: String, data: Dictionary = {}) -> void:
	if _file == null:
		return
	var entry := data.duplicate()
	entry["e"] = event_name
	entry["t"] = (Time.get_ticks_msec() - _run_start_msec) / 1000.0
	_file.store_line(JSON.stringify(entry))


## Absolute OS path, shown on the game-over screen so playtest helpers can find it.
func readable_path() -> String:
	return ProjectSettings.globalize_path(current_path) if current_path != "" else "(telemetry off)"


func _close() -> void:
	if _file:
		_file.flush()
		_file.close()
	_file = null


func _exit_tree() -> void:
	record("session_closed")
	_close()
