## The lantern boat.
class_name Player
extends CharacterBody2D

signal hit_taken(amount: float)

## PointLight2D texture is 256 px wide, so texture_scale 1.0 lights a 128 px radius.
const LIGHT_TEXTURE_RADIUS := 128.0
const CONTACT_KNOCKBACK := 340.0
const SHADE_PUSHBACK_STUN := 0.6
const HULL_COLOR := Color(0.55, 0.38, 0.22)
const LANTERN_COLOR := Color(1.0, 0.9, 0.65)

var tuning: LightTuning
var reserve: LightReserve
var arena: Rect2
var controls_enabled := true

var _pulse_cooldown := 0.0
var _invulnerable := 0.0
var _display_radius := 0.0
var _sputter := 0.0
var _flicker_time := 0.0

@onready var _lantern: PointLight2D = $Lantern
@onready var _hurtbox: Area2D = $Hurtbox
@onready var _camera: ShakeCamera = $Camera


func _ready() -> void:
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded


func setup(p_tuning: LightTuning, p_reserve: LightReserve, p_arena: Rect2) -> void:
	tuning = p_tuning
	reserve = p_reserve
	arena = p_arena
	_display_radius = lantern_radius()
	_camera.limit_left = int(arena.position.x) - 200
	_camera.limit_top = int(arena.position.y) - 200
	_camera.limit_right = int(arena.end.x) + 200
	_camera.limit_bottom = int(arena.end.y) + 200


func lantern_radius() -> float:
	return tuning.radius_for(reserve.current)


func pulse_radius() -> float:
	return lantern_radius() * tuning.pulse_radius_factor


func pulse_cooldown_left() -> float:
	return maxf(_pulse_cooldown, 0.0)


func camera() -> ShakeCamera:
	return _camera


func _physics_process(delta: float) -> void:
	if tuning == null:
		return
	_move(delta)
	reserve.drain(tuning.passive_drain * delta)
	_pulse_cooldown -= delta
	_invulnerable -= delta
	if controls_enabled and Input.is_action_just_pressed("pulse"):
		try_pulse()
	_check_contact()
	_update_lantern(delta)
	queue_redraw()


func _move(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down") if controls_enabled else Vector2.ZERO
	if input != Vector2.ZERO:
		velocity = velocity.move_toward(input * tuning.move_speed, tuning.acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, tuning.friction * delta)
	move_and_slide()
	global_position = global_position.clamp(arena.position, arena.end)


## Returns true if the pulse fired.
func try_pulse() -> bool:
	if _pulse_cooldown > 0.0:
		Events.pulse_denied.emit(&"cooldown")
		return false
	var radius := pulse_radius()
	if not reserve.try_spend(tuning.pulse_cost):
		_sputter = 0.35
		Events.pulse_denied.emit(&"low_light")
		return false
	_pulse_cooldown = tuning.pulse_cooldown
	var hits := 0
	for node in get_tree().get_nodes_in_group(&"shades"):
		var shade := node as Shade
		if shade == null or not shade.is_alive():
			continue
		if shade.global_position.distance_to(global_position) <= radius:
			shade.stun(global_position, tuning.pulse_stun)
			shade.take_damage(tuning.pulse_damage, &"pulse")
			hits += 1
	Events.pulse_fired.emit(global_position, radius, hits)
	return true


func _check_contact() -> void:
	if _invulnerable > 0.0:
		return
	for area in _hurtbox.get_overlapping_areas():
		var shade := area as Shade
		if shade != null and shade.is_alive() and not shade.is_stunned():
			_take_hit(shade)
			return


func _take_hit(shade: Shade) -> void:
	_invulnerable = tuning.invulnerable_time
	var away := (global_position - shade.global_position).normalized()
	velocity += away * CONTACT_KNOCKBACK
	shade.stun(global_position, SHADE_PUSHBACK_STUN)
	reserve.drain(tuning.contact_drain)
	hit_taken.emit(tuning.contact_drain)
	Events.player_hit.emit(tuning.contact_drain, shade.global_position)


## Smooths the visible radius so drains and pulses read as motion, not popping.
func _update_lantern(delta: float) -> void:
	var target := lantern_radius()
	_display_radius = lerpf(_display_radius, target, 1.0 - exp(-10.0 * delta))
	_flicker_time += delta
	var flicker := 1.0
	if RunSettings.feedback_enabled:
		flicker = 1.0 + 0.04 * sin(_flicker_time * 11.0) + 0.03 * sin(_flicker_time * 23.0)
	if _sputter > 0.0:
		_sputter -= delta
		flicker *= 0.55 + 0.45 * absf(sin(_flicker_time * 60.0))
	_lantern.texture_scale = (_display_radius / LIGHT_TEXTURE_RADIUS) * flicker
	_lantern.energy = lerpf(1.3, 2.2, reserve.ratio())


func _draw() -> void:
	var alpha := 0.35 if _invulnerable > 0.0 and int(_invulnerable * 20.0) % 2 == 0 else 1.0
	var facing := velocity.angle() if velocity.length() > 10.0 else -PI / 2.0
	var hull := PackedVector2Array([
		Vector2(18, 0).rotated(facing),
		Vector2(-12, 10).rotated(facing),
		Vector2(-8, 0).rotated(facing),
		Vector2(-12, -10).rotated(facing),
	])
	var ring_color := Color(1.0, 0.85, 0.55, 0.22)
	if reserve != null and reserve.ratio() <= 0.25:
		ring_color = Color(1.0, 0.4, 0.3, 0.35)
	draw_arc(Vector2.ZERO, _display_radius, 0.0, TAU, 96, ring_color, 1.5, true)
	draw_colored_polygon(hull, Color(HULL_COLOR, alpha))
	draw_circle(Vector2.ZERO, 5.0, Color(LANTERN_COLOR, alpha))
