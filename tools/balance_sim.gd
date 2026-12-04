## Headless balance simulator.
extends SceneTree

const STEP := 0.1
const WAVE_SECONDS := 45.0
const MAX_WAVES := 15
const SPAWN_DISTANCE := 750.0
const CONTACT_DISTANCE := 30.0
const STUN_PUSH := 110.0
const EMBER_PICKUP_CHANCE := 0.75
const PULSE_LIGHT_FLOOR := 20.0

var runs := 200
var dodge_chance := 0.5
var csv := false
var only_tuning := ""
## Ad-hoc overrides for exploration, e.g.
var overrides: Dictionary = {}


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=", true, 1)
		match parts[0]:
			"runs":
				runs = parts[1].to_int()
			"dodge":
				dodge_chance = parts[1].to_float()
			"csv":
				csv = true
			"tuning":
				only_tuning = parts[1]
			"set":
				for pair in parts[1].split(","):
					var kv := pair.split(":")
					overrides[kv[0]] = kv[1].to_float()

	var upgrades: Array[UpgradeDefinition] = []
	for path: String in DirAccess.get_files_at("res://resources/upgrades/"):
		if path.ends_with(".tres"):
			upgrades.append(load("res://resources/upgrades/" + path) as UpgradeDefinition)

	var rows: Array[Dictionary] = []
	for tuning_key: String in ["baseline", "no_drain"]:
		if only_tuning != "" and tuning_key != only_tuning:
			continue
		for director_name: String in ["scripted", "adaptive"]:
			rows.append(_evaluate(tuning_key, director_name, upgrades))
	_print(rows)
	quit()


func _evaluate(tuning_key: String, director_name: String, upgrades: Array[UpgradeDefinition]) -> Dictionary:
	var base := (load("res://resources/tuning/%s.tres" % tuning_key) as LightTuning).duplicate() as LightTuning
	for key: String in overrides:
		if key in base:
			base.set(key, overrides[key])
		else:
			push_error("Unknown tuning property '%s'" % key)
	var waves: Array[float] = []
	var hits_per_wave: Array[float] = []
	var low_light_share: Array[float] = []
	var pulses_per_min: Array[float] = []
	var spawn_gaps: Array[float] = []
	var kills_per_wave: Array[float] = []
	var income_per_wave: Array[float] = []
	for i in runs:
		var result := _simulate(base.duplicate() as LightTuning, director_name, upgrades, 1000 + i)
		waves.append(result["waves"])
		hits_per_wave.append(result["hits"] / maxf(result["waves_played"], 1.0))
		low_light_share.append(result["low_time"] / maxf(result["time"], 0.001))
		pulses_per_min.append(result["pulses"] / maxf(result["time"] / 60.0, 0.001))
		spawn_gaps.append(result["longest_gap"])
		kills_per_wave.append(result["kills"] / maxf(result["waves_played"], 1.0))
		income_per_wave.append(result["income"] / maxf(result["waves_played"], 1.0))
	waves.sort()
	return {
		"tuning": tuning_key,
		"director": director_name,
		"waves_mean": _mean(waves),
		"waves_p10": waves[int(runs * 0.1)],
		"waves_median": waves[runs / 2],
		"waves_p90": waves[int(runs * 0.9)],
		"hits_per_wave": _mean(hits_per_wave),
		"low_light_pct": _mean(low_light_share) * 100.0,
		"pulses_per_min": _mean(pulses_per_min),
		"longest_calm_s": _mean(spawn_gaps),
		"kills_per_wave": _mean(kills_per_wave),
		"ember_light_per_wave": _mean(income_per_wave),
	}


func _simulate(tuning: LightTuning, director_name: String, upgrades: Array[UpgradeDefinition], seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var reserve := LightReserve.new(tuning.max_light, tuning.start_light)
	var director: SpawnDirector = AdaptiveDirector.new() if director_name == "adaptive" else ScriptedDirector.new()
	var shop := UpgradeShop.new()
	var context := DirectorContext.new()
	var purse := 0
	var time := 0.0
	var low_time := 0.0
	var hits := 0
	var pulses := 0
	var cooldown := 0.0
	var invulnerable := 0.0
	var longest_gap := 0.0
	var waves_cleared := 0
	var waves_played := 0
	var kills := 0
	var income := 0.0

	for wave in range(1, MAX_WAVES + 1):
		waves_played = wave
		director.reset_for_wave(wave)
		var shades: Array[Array] = []
		var wave_time := 0.0
		var damage_this_tick := 0.0
		var since_spawn := 0.0
		while wave_time < WAVE_SECONDS and not reserve.is_empty():
			wave_time += STEP
			time += STEP
			cooldown -= STEP
			invulnerable -= STEP
			since_spawn += STEP
			reserve.drain(tuning.passive_drain * STEP)
			if reserve.ratio() <= 0.25:
				low_time += STEP

			context.wave = wave
			context.wave_time = wave_time
			context.alive = shades.size()
			context.light_ratio = reserve.ratio()
			context.damage_this_tick = damage_this_tick
			damage_this_tick = 0.0
			var spawn_count := director.tick(STEP, context)
			for s in spawn_count:
				shades.append([SPAWN_DISTANCE * rng.randf_range(0.85, 1.15), tuning.shade_hp_for_wave(wave), 0.0, ShadeBrain.State.DRIFT])
			if spawn_count > 0:
				longest_gap = maxf(longest_gap, since_spawn) if wave_time > 5.0 else longest_gap
				since_spawn = 0.0

			var radius := tuning.radius_for(reserve.current)
			var aggro := radius * tuning.aggro_factor
			var speed := tuning.shade_speed_for_wave(wave)

			var pulse_radius := radius * tuning.pulse_radius_factor
			var in_range := 0
			var imminent := false
			for shade in shades:
				if shade[0] <= pulse_radius:
					in_range += 1
				if shade[0] <= CONTACT_DISTANCE * 3.0:
					imminent = true
			if cooldown <= 0.0 and (in_range >= 2 or imminent) and reserve.current - tuning.pulse_cost >= PULSE_LIGHT_FLOOR:
				if reserve.try_spend(tuning.pulse_cost):
					pulses += 1
					cooldown = tuning.pulse_cooldown
					for shade in shades:
						if shade[0] <= pulse_radius:
							shade[1] -= tuning.pulse_damage
							shade[2] = tuning.pulse_stun
							shade[0] += STUN_PUSH

			var survivors: Array[Array] = []
			for shade in shades:
				shade[2] = maxf(shade[2] - STEP, 0.0)
				shade[3] = ShadeBrain.next_state(shade[3], shade[1], shade[2], shade[0], radius, aggro)
				if shade[0] <= radius:
					shade[1] -= tuning.burn_dps * STEP
				shade[0] -= speed * ShadeBrain.speed_factor(shade[3]) * STEP
				if shade[1] <= 0.0:
					kills += 1
					for e in tuning.embers_per_kill:
						if rng.randf() < EMBER_PICKUP_CHANCE:
							purse += 1
							var restored := tuning.ember_restore_for(reserve.ratio())
							income += restored
							reserve.restore(restored)
					continue
				if shade[0] <= CONTACT_DISTANCE and shade[2] <= 0.0 and invulnerable <= 0.0:
					shade[0] += STUN_PUSH
					shade[2] = 0.6
					if rng.randf() >= dodge_chance:
						reserve.drain(tuning.contact_drain)
						damage_this_tick += tuning.contact_drain
						invulnerable = tuning.invulnerable_time
						hits += 1
				survivors.append(shade)
			shades = survivors

		if reserve.is_empty():
			break
		waves_cleared = wave
		var spend := shop.buy_cheapest_until_broke(upgrades, tuning, purse)
		purse = spend["purse"]
		if reserve.maximum != tuning.max_light:
			reserve.set_maximum(tuning.max_light)
		reserve.restore(tuning.harbor_restore)

	return {
		"waves": float(waves_cleared),
		"waves_played": float(waves_played),
		"time": time,
		"low_time": low_time,
		"hits": float(hits),
		"pulses": float(pulses),
		"longest_gap": longest_gap,
		"kills": float(kills),
		"income": income,
	}


func _mean(values: Array[float]) -> float:
	var total := 0.0
	for v in values:
		total += v
	return total / maxf(values.size(), 1.0)


func _print(rows: Array[Dictionary]) -> void:
	var columns := ["tuning", "director", "waves_mean", "waves_p10", "waves_median", "waves_p90",
			"hits_per_wave", "low_light_pct", "pulses_per_min", "longest_calm_s",
			"kills_per_wave", "ember_light_per_wave"]
	if csv:
		print(",".join(columns))
		for row in rows:
			var cells: Array[String] = []
			for c: String in columns:
				cells.append(str(row[c]))
			print(",".join(cells))
		return
	print("Balance simulation: %d runs per condition, dodge_chance %.2f, max %d waves, overrides %s\n" % [
			runs, dodge_chance, MAX_WAVES, str(overrides)])
	print("| " + " | ".join(columns) + " |")
	print("|" + "---|".repeat(columns.size()))
	for row in rows:
		var cells: Array[String] = []
		for c: String in columns:
			var value: Variant = row[c]
			cells.append("%.2f" % value if value is float else str(value))
		print("| " + " | ".join(cells) + " |")
