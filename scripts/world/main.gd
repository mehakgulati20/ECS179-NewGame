## Run manager.
extends Node2D

enum Phase { WAVE, HARBOR, GAME_OVER }

const ARENA := Rect2(-1200, -800, 2400, 1600)
const WAVE_SECONDS := 45.0
const SPAWN_DISTANCE_MIN := 650.0
const SPAWN_DISTANCE_MAX := 850.0
const EMBER_SCATTER := 90.0
const SHADE_SCENE := preload("res://scenes/shade.tscn")

var tuning: LightTuning
var reserve: LightReserve
var director: SpawnDirector
var shop := UpgradeShop.new()
var upgrades: Array[UpgradeDefinition] = []
var phase: Phase = Phase.WAVE
var wave := 0
var wave_time := 0.0
var run_time := 0.0
var purse := 0
var stats := {"kills": 0, "pulses": 0, "pulse_hits": 0, "hits_taken": 0, "embers": 0, "denied": 0}

var _context := DirectorContext.new()
var _damage_since_tick := 0.0
var _rng := RandomNumberGenerator.new()

@onready var _world: Node2D = $World
@onready var _backdrop: ArenaBackdrop = $World/Backdrop
@onready var _pickups: Node2D = $World/Pickups
@onready var _shades: Node2D = $World/Shades
@onready var _effects: Node2D = $World/Effects
@onready var _player: Player = $World/Player
@onready var _feedback: Feedback = $Feedback
@onready var _hud: Hud = $Hud
@onready var _harbor: HarborMenu = $HarborMenu
@onready var _game_over: GameOverMenu = $GameOverMenu
@onready var _debug: DebugOverlay = $DebugOverlay


func _ready() -> void:
	Engine.time_scale = 1.0
	if RunSettings.seed_value != 0:
		_rng.seed = RunSettings.seed_value
	else:
		_rng.randomize()
	seed(_rng.seed)

	tuning = RunSettings.load_tuning()
	upgrades = RunSettings.load_upgrades()
	reserve = LightReserve.new(tuning.max_light, tuning.start_light)
	reserve.changed.connect(_hud.set_light)
	reserve.depleted.connect(_on_light_depleted)
	director = RunSettings.make_director(RunSettings.director_kind)

	_backdrop.setup(ARENA, _rng.seed)
	_player.setup(tuning, reserve, ARENA)
	_player.global_position = ARENA.get_center()
	_feedback.setup(_player.camera(), _hud, _effects)
	_debug.setup(self)
	_harbor.purchase_requested.connect(_on_purchase_requested)
	_harbor.set_sail_requested.connect(_on_set_sail)
	_game_over.restart_requested.connect(_restart)
	_game_over.title_requested.connect(_to_title)

	Events.player_hit.connect(_on_player_hit)
	Events.pulse_fired.connect(_on_pulse_fired)
	Events.pulse_denied.connect(_on_pulse_denied)

	_hud.set_light(reserve.current, reserve.maximum)
	_hud.set_purse(purse)
	var settings := RunSettings.describe()
	settings["seed"] = _rng.seed
	Events.run_started.emit(settings)
	_start_wave(1)


func _physics_process(delta: float) -> void:
	if phase != Phase.WAVE or get_tree().paused:
		return
	wave_time += delta
	run_time += delta
	_context.wave = wave
	_context.wave_time = wave_time
	_context.alive = _alive_shades()
	_context.light_ratio = reserve.ratio()
	_context.damage_this_tick = _damage_since_tick
	_damage_since_tick = 0.0
	for _i in director.tick(delta, _context):
		_spawn_shade()
	_hud.set_wave(wave, maxf(WAVE_SECONDS - wave_time, 0.0))
	_hud.set_pulse_status(PulseStatus.evaluate(_player.pulse_cooldown_left(), reserve, tuning.pulse_cost), tuning.pulse_cost)
	if wave_time >= WAVE_SECONDS:
		_end_wave()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and phase == Phase.WAVE:
		get_tree().paused = not get_tree().paused
		_hud.set_paused(get_tree().paused)
	elif OS.is_debug_build() and phase == Phase.WAVE:
		if event.is_action_pressed(&"debug_add_light"):
			reserve.restore(50.0)
		elif event.is_action_pressed(&"debug_end_wave"):
			wave_time = WAVE_SECONDS


func _start_wave(number: int) -> void:
	wave = number
	wave_time = 0.0
	phase = Phase.WAVE
	director.reset_for_wave(wave)
	_world.process_mode = Node.PROCESS_MODE_PAUSABLE
	_player.controls_enabled = true
	_hud.show_message("Wave %d" % wave, 1.6)
	Events.wave_started.emit(wave)


func _end_wave() -> void:
	phase = Phase.HARBOR
	for node in _shades.get_children():
		(node as Shade).dissolve()
	for node in _pickups.get_children():
		(node as Ember).collect()
	Events.wave_cleared.emit(wave, reserve.current, purse)
	_player.controls_enabled = false
	await get_tree().create_timer(0.7).timeout
	_world.process_mode = Node.PROCESS_MODE_DISABLED
	_harbor.open(wave, purse, tuning.harbor_restore, shop, upgrades)


func _on_purchase_requested(upgrade: UpgradeDefinition) -> void:
	var cost := shop.next_cost(upgrade)
	var remaining := shop.buy(upgrade, tuning, purse)
	if remaining < 0:
		return
	purse = remaining
	if upgrade.stat == &"max_light":
		reserve.set_maximum(tuning.max_light)
	_hud.set_purse(purse)
	Events.upgrade_bought.emit(upgrade.id, shop.level_of(upgrade), cost)
	_harbor.refresh(purse)


func _on_set_sail() -> void:
	reserve.restore(tuning.harbor_restore)
	_start_wave(wave + 1)


func _spawn_shade() -> void:
	var shade := SHADE_SCENE.instantiate() as Shade
	var angle := _rng.randf() * TAU
	var distance := _rng.randf_range(SPAWN_DISTANCE_MIN, SPAWN_DISTANCE_MAX)
	var at := _player.global_position + Vector2.from_angle(angle) * distance
	shade.position = at.clamp(ARENA.position, ARENA.end)
	shade.setup(_player, tuning, tuning.shade_speed_for_wave(wave), tuning.shade_hp_for_wave(wave))
	shade.died.connect(_on_shade_died)
	_shades.add_child(shade)
	Events.shade_spawned.emit(shade.position)


func _on_shade_died(shade: Shade, cause: StringName) -> void:
	stats["kills"] += 1
	Events.shade_killed.emit(shade.global_position, cause)
	for _i in tuning.embers_per_kill:
		var ember := Ember.new()
		ember.position = shade.global_position
		ember.setup(_player, Vector2.from_angle(_rng.randf() * TAU) * EMBER_SCATTER)
		ember.collected.connect(_on_ember_collected)
		_pickups.add_child.call_deferred(ember)


func _on_ember_collected(_ember: Ember) -> void:
	purse += 1
	stats["embers"] += 1
	reserve.restore(tuning.ember_restore_for(reserve.ratio()))
	_hud.set_purse(purse)
	Events.ember_collected.emit(purse)


func _on_player_hit(amount: float, _from: Vector2) -> void:
	stats["hits_taken"] += 1
	_damage_since_tick += amount


func _on_pulse_fired(origin: Vector2, radius: float, hits: int) -> void:
	stats["pulses"] += 1
	stats["pulse_hits"] += hits
	var ring := PulseRing.new()
	ring.position = origin
	ring.radius = radius
	ring.animated = RunSettings.feedback_enabled
	_effects.add_child(ring)


func _on_pulse_denied(reason: StringName) -> void:
	stats["denied"] += 1
	if reason == &"low_light":
		_hud.show_message(PulseStatus.label_for(PulseStatus.State.TOO_DIM, tuning.pulse_cost), 1.2)


func _on_light_depleted() -> void:
	if phase == Phase.GAME_OVER:
		return
	phase = Phase.GAME_OVER
	_player.controls_enabled = false
	Engine.time_scale = 1.0
	Events.player_died.emit(wave, run_time, stats)
	await get_tree().create_timer(0.8).timeout
	_world.process_mode = Node.PROCESS_MODE_DISABLED
	_game_over.open(wave, run_time, stats, Telemetry.readable_path())


func _alive_shades() -> int:
	var count := 0
	for node in _shades.get_children():
		if (node as Shade).is_alive():
			count += 1
	return count


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _to_title() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/title.tscn")


## Lines for the F3 overlay.
func debug_lines() -> PackedStringArray:
	return PackedStringArray([
		"FPS %d   time_scale %.2f" % [Engine.get_frames_per_second(), Engine.time_scale],
		"Condition %s" % str(RunSettings.describe()),
		"Wave %d  t=%.1f  phase %s" % [wave, wave_time, Phase.keys()[phase]],
		"Light %.1f / %.1f  radius %.0f  pulse r %.0f" % [
			reserve.current, reserve.maximum, _player.lantern_radius(), _player.pulse_radius()],
		"Shades alive %d / cap %d   pickups %d" % [_alive_shades(), director.get_cap(), _pickups.get_child_count()],
		"Director %s: %s" % [director.get_display_name(), director.debug_text()],
		"Stats %s" % str(stats),
		"F5 +50 light   F6 end wave   F3 hide",
	])
