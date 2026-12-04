## Dropped by a killed shade.
class_name Ember
extends Node2D

signal collected(ember: Ember)

const LIFETIME := 14.0
const FADE_SECONDS := 3.0
const PICKUP_DISTANCE := 20.0
const MAGNET_ACCELERATION := 900.0
const MAX_SPEED := 420.0
const COLOR := Color(1.0, 0.75, 0.3)

var _player: Player
var _velocity := Vector2.ZERO
var _age := 0.0
var _taken := false


func setup(player: Player, scatter: Vector2) -> void:
	_player = player
	_velocity = scatter
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded


func _physics_process(delta: float) -> void:
	if _taken or _player == null:
		return
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	var to_player := _player.global_position - global_position
	var distance := to_player.length()
	if distance <= PICKUP_DISTANCE:
		collect()
		return
	if distance <= _player.lantern_radius():
		_velocity += to_player.normalized() * MAGNET_ACCELERATION * delta
	else:
		_velocity = _velocity.move_toward(Vector2.ZERO, 300.0 * delta)
	_velocity = _velocity.limit_length(MAX_SPEED)
	position += _velocity * delta
	modulate.a = clampf((LIFETIME - _age) / FADE_SECONDS, 0.0, 1.0)
	queue_redraw()


func collect() -> void:
	if _taken:
		return
	_taken = true
	collected.emit(self)
	queue_free()


func _draw() -> void:
	var pulse := 1.0 + 0.25 * sin(_age * 8.0)
	draw_circle(Vector2.ZERO, 7.0 * pulse, Color(COLOR, 0.25))
	draw_circle(Vector2.ZERO, 3.5, COLOR)
