## Every piece of "juice" (screen shake, hit-stop, particles, flashes, sound) lives in this one node and reacts to the Events bus.
class_name Feedback
extends Node

const HIT_TRAUMA := 0.55
const PULSE_TRAUMA := 0.12
const PULSE_TRAUMA_PER_HIT := 0.05
const HIT_STOP_SECONDS := 0.07
const KILL_STOP_SECONDS := 0.025
const HIT_STOP_SCALE := 0.05

var enabled := true
var camera: ShakeCamera
var hud: Hud
var effects_root: Node2D
var _hit_stops_active := 0


func setup(p_camera: ShakeCamera, p_hud: Hud, p_effects_root: Node2D) -> void:
	camera = p_camera
	hud = p_hud
	effects_root = p_effects_root
	enabled = RunSettings.feedback_enabled
	Sfx.muted = not enabled
	Events.player_hit.connect(_on_player_hit)
	Events.pulse_fired.connect(_on_pulse_fired)
	Events.pulse_denied.connect(_on_pulse_denied)
	Events.shade_killed.connect(_on_shade_killed)
	Events.ember_collected.connect(_on_ember_collected)
	Events.upgrade_bought.connect(_on_upgrade_bought)


func _on_player_hit(_amount: float, source_position: Vector2) -> void:
	if not enabled:
		return
	camera.add_trauma(HIT_TRAUMA)
	hud.flash_damage()
	Sfx.play(&"hit")
	_burst(source_position, Color(0.6, 0.4, 0.9), 18)
	_hit_stop(HIT_STOP_SECONDS)


func _on_pulse_fired(_origin: Vector2, _radius: float, hits: int) -> void:
	if not enabled:
		return
	camera.add_trauma(PULSE_TRAUMA + PULSE_TRAUMA_PER_HIT * hits)
	Sfx.play(&"pulse")


func _on_pulse_denied(reason: StringName) -> void:
	if enabled and reason == &"low_light":
		Sfx.play(&"denied", 0.0)


func _on_shade_killed(position: Vector2, _cause: StringName) -> void:
	if not enabled:
		return
	Sfx.play(&"kill", 0.15)
	_burst(position, Color(0.85, 0.75, 1.0), 26)
	_hit_stop(KILL_STOP_SECONDS)


func _on_upgrade_bought(_id: StringName, _level: int, _cost: int) -> void:
	Sfx.play(&"buy", 0.0)


func _on_ember_collected(_purse: int) -> void:
	if enabled:
		Sfx.play(&"ember", 0.12)


## Briefly slows time so impacts register.
func _hit_stop(seconds: float) -> void:
	_hit_stops_active += 1
	Engine.time_scale = HIT_STOP_SCALE
	await get_tree().create_timer(seconds, true, false, true).timeout
	_hit_stops_active -= 1
	if _hit_stops_active <= 0:
		_hit_stops_active = 0
		Engine.time_scale = 1.0


func _burst(at: Vector2, color: Color, amount: int) -> void:
	var particles := CPUParticles2D.new()
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	particles.material = unshaded
	particles.position = at
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = amount
	particles.lifetime = 0.5
	particles.spread = 180.0
	particles.gravity = Vector2.ZERO
	particles.initial_velocity_min = 80.0
	particles.initial_velocity_max = 240.0
	particles.damping_min = 120.0
	particles.damping_max = 200.0
	particles.scale_amount_min = 2.0
	particles.scale_amount_max = 4.0
	particles.color = color
	effects_root.add_child(particles)
	particles.emitting = true
	particles.finished.connect(particles.queue_free)


func _exit_tree() -> void:
	Engine.time_scale = 1.0
