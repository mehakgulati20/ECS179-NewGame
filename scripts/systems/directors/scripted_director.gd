## Fixed schedule: each wave spawns on a shrinking interval up to a growing cap.
class_name ScriptedDirector
extends SpawnDirector

const BASE_INTERVAL := 1.7
const INTERVAL_DECAY := 0.85
const MIN_INTERVAL := 0.4
const BASE_CAP := 5
const CAP_PER_WAVE := 3
const FIRST_SPAWN_DELAY := 0.5

var _interval := BASE_INTERVAL
var _cap := BASE_CAP
var _timer := FIRST_SPAWN_DELAY


func get_display_name() -> String:
	return "Scripted"


func reset_for_wave(wave: int) -> void:
	_interval = interval_for_wave(wave)
	_cap = cap_for_wave(wave)
	_timer = FIRST_SPAWN_DELAY


static func interval_for_wave(wave: int) -> float:
	return maxf(MIN_INTERVAL, BASE_INTERVAL * pow(INTERVAL_DECAY, float(wave - 1)))


static func cap_for_wave(wave: int) -> int:
	return BASE_CAP + CAP_PER_WAVE * maxi(wave - 1, 0)


func tick(delta: float, context: DirectorContext) -> int:
	_timer -= delta
	var count := 0
	while _timer <= 0.0:
		_timer += _interval
		if context.alive + count < _cap:
			count += 1
	return count


func get_cap() -> int:
	return _cap


func debug_text() -> String:
	return "interval %.2fs  cap %d  next %.2fs" % [_interval, _cap, maxf(_timer, 0.0)]
