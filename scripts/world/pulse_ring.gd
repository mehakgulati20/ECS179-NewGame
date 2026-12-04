## Shows the exact radius a pulse covered.
class_name PulseRing
extends Node2D

var radius := 100.0
var animated := true
var _age := 0.0
var _duration := 0.3


func _ready() -> void:
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded
	_duration = 0.3 if animated else 0.18


func _process(delta: float) -> void:
	_age += delta
	if _age >= _duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := _age / _duration
	if animated:
		var r := radius * (0.35 + 0.65 * ease(t, 0.4))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 72, Color(1.0, 0.85, 0.5, 1.0 - t), 6.0 * (1.0 - t) + 1.0)
	else:
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 72, Color(1.0, 0.85, 0.5, 0.6), 1.5)
