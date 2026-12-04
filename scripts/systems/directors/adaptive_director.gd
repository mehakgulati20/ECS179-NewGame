## Intensity-driven pacing: build pressure until the player is stressed, then back off for a short relax window.
class_name AdaptiveDirector
extends SpawnDirector

enum Phase { BUILD, RELAX }

const PEAK_THRESHOLD := 0.7
const RESUME_THRESHOLD := 0.4
const RELAX_SECONDS := 4.0
## How much one point of contact damage raises stress.
const STRESS_PER_DAMAGE := 0.025
const STRESS_DECAY_PER_SECOND := 0.08
## BUILD spawns a little faster than the scripted schedule to compensate for the pauses.
const BUILD_INTERVAL_SCALE := 0.8

var intensity := 0.0
var phase: Phase = Phase.BUILD
var _stress := 0.0
var _phase_time := 0.0
var _timer := ScriptedDirector.FIRST_SPAWN_DELAY
var _interval := ScriptedDirector.BASE_INTERVAL
var _cap := ScriptedDirector.BASE_CAP


func get_display_name() -> String:
	return "Adaptive"


func reset_for_wave(wave: int) -> void:
	_interval = ScriptedDirector.interval_for_wave(wave) * BUILD_INTERVAL_SCALE
	_cap = ScriptedDirector.cap_for_wave(wave)
	_timer = ScriptedDirector.FIRST_SPAWN_DELAY
	_stress = 0.0
	intensity = 0.0
	phase = Phase.BUILD
	_phase_time = 0.0


## Exposed (static) so tests and the simulator can check the formula on its own.
static func compute_intensity(stress: float, light_ratio: float, alive: int, cap: int) -> float:
	var crowding := clampf(float(alive) / float(maxi(cap, 1)), 0.0, 1.0)
	return clampf(0.45 * stress + 0.35 * (1.0 - light_ratio) + 0.2 * crowding, 0.0, 1.0)


func tick(delta: float, context: DirectorContext) -> int:
	_stress = clampf(
			_stress + context.damage_this_tick * STRESS_PER_DAMAGE - STRESS_DECAY_PER_SECOND * delta,
			0.0, 1.0)
	intensity = compute_intensity(_stress, context.light_ratio, context.alive, _cap)
	_phase_time += delta

	match phase:
		Phase.BUILD:
			if intensity >= PEAK_THRESHOLD:
				_enter(Phase.RELAX)
				return 0
		Phase.RELAX:
			if _phase_time >= RELAX_SECONDS and intensity < RESUME_THRESHOLD:
				_enter(Phase.BUILD)
			else:
				return 0

	_timer -= delta
	var count := 0
	while _timer <= 0.0:
		_timer += _interval
		if context.alive + count < _cap:
			count += 1
	return count


func _enter(new_phase: Phase) -> void:
	phase = new_phase
	_phase_time = 0.0
	if new_phase == Phase.BUILD:
		_timer = minf(_timer, _interval)


func get_cap() -> int:
	return _cap


func debug_text() -> String:
	return "%s  intensity %.2f  stress %.2f  cap %d" % [
		"BUILD" if phase == Phase.BUILD else "RELAX", intensity, _stress, _cap]
