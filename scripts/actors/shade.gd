## A creature of the dark that is drawn to light.
class_name Shade
extends Area2D

signal died(shade: Shade, cause: StringName)

const BODY_RADIUS := 16.0
const STUN_PUSH_SPEED := 320.0
const WANDER_RETARGET_SECONDS := 1.6
const STEERING := 5.0
const BODY_COLOR := Color(0.32, 0.2, 0.48)

## Toggled by the F3 debug overlay for every shade at once.
static var debug_visible := false

var state: ShadeBrain.State = ShadeBrain.State.DRIFT
var hp := 3.0
var max_hp := 3.0
var speed := 95.0

var _target: Player
var _tuning: LightTuning
var _velocity := Vector2.ZERO
var _stun_left := 0.0
var _wander := Vector2.ZERO
var _wander_timer := 0.0
var _flash := 0.0

@onready var _label: Label = $StateLabel


func setup(target: Player, tuning: LightTuning, p_speed: float, p_hp: float) -> void:
	_target = target
	_tuning = tuning
	speed = p_speed
	hp = p_hp
	max_hp = p_hp


func is_alive() -> bool:
	return state != ShadeBrain.State.DYING


func is_stunned() -> bool:
	return state == ShadeBrain.State.STUNNED


func _physics_process(delta: float) -> void:
	if not is_alive() or _target == null:
		return
	var to_player := _target.global_position - global_position
	var distance := to_player.length()
	var radius := _target.lantern_radius()
	_stun_left = maxf(_stun_left - delta, 0.0)
	state = ShadeBrain.next_state(state, hp, _stun_left, distance, radius, radius * _tuning.aggro_factor)

	var desired := Vector2.ZERO
	match state:
		ShadeBrain.State.DRIFT:
			_wander_timer -= delta
			if _wander_timer <= 0.0:
				_wander_timer = WANDER_RETARGET_SECONDS
				_wander = Vector2.from_angle(randf() * TAU)
			desired = (_wander * 0.6 + to_player.normalized() * 0.4).normalized()
		ShadeBrain.State.STALK, ShadeBrain.State.BURNING:
			desired = to_player.normalized()

	if state == ShadeBrain.State.STUNNED:
		_velocity = _velocity.move_toward(Vector2.ZERO, 600.0 * delta)
	else:
		var target_velocity := desired * speed * ShadeBrain.speed_factor(state)
		_velocity = _velocity.lerp(target_velocity, 1.0 - exp(-STEERING * delta))

	if distance <= radius:
		take_damage(_tuning.burn_dps * delta, &"burn")

	position += _velocity * delta
	_flash = maxf(_flash - delta * 4.0, 0.0)
	_update_debug_label()
	queue_redraw()


func take_damage(amount: float, cause: StringName) -> void:
	if not is_alive():
		return
	hp -= amount
	if cause == &"pulse":
		_flash = 1.0
	if hp <= 0.0:
		_die(cause)


func stun(from_position: Vector2, seconds: float) -> void:
	if not is_alive():
		return
	_stun_left = maxf(_stun_left, seconds)
	state = ShadeBrain.State.STUNNED
	_velocity = (global_position - from_position).normalized() * STUN_PUSH_SPEED


## Removed without a kill (end of wave).
func dissolve() -> void:
	if not is_alive():
		return
	state = ShadeBrain.State.DYING
	_fade_out(0.6)


func _die(cause: StringName) -> void:
	state = ShadeBrain.State.DYING
	died.emit(self, cause)
	_fade_out(0.25)


func _fade_out(seconds: float) -> void:
	set_deferred(&"monitorable", false)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, ^"scale", Vector2(1.6, 1.6), seconds)
	tween.tween_property(self, ^"modulate:a", 0.0, seconds)
	tween.chain().tween_callback(queue_free)


func _update_debug_label() -> void:
	_label.visible = debug_visible
	if debug_visible:
		_label.text = "%s %.1f" % [ShadeBrain.state_name(state), hp]


func _draw() -> void:
	var wobble := sin(Time.get_ticks_msec() / 180.0 + get_instance_id()) * 2.0
	var color := BODY_COLOR.lerp(Color.WHITE, _flash)
	draw_circle(Vector2.ZERO, BODY_RADIUS + wobble, color)
	draw_circle(Vector2(0, 6), BODY_RADIUS * 0.7, color.darkened(0.3))
	if debug_visible and _target != null:
		var aggro := _target.lantern_radius() * _tuning.aggro_factor
		var to_player := _target.global_position - global_position
		draw_line(Vector2.ZERO, to_player.limit_length(40.0), Color(1, 0.3, 0.3, 0.7), 2.0)
		draw_arc(Vector2.ZERO, BODY_RADIUS + 4.0, 0.0, TAU * (hp / max_hp), 24, Color(0.3, 1, 0.4, 0.8), 2.0)
		if state == ShadeBrain.State.DRIFT and to_player.length() < aggro + 200.0:
			draw_string(ThemeDB.fallback_font, Vector2(-20, 30), "%.0f" % (to_player.length() - aggro), HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
