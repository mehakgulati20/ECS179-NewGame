## Draws the water, scattered debris and the arena edge.
class_name ArenaBackdrop
extends Node2D

const WATER := Color(0.2, 0.3, 0.36)
const DEBRIS := Color(0.38, 0.5, 0.42)
const EDGE := Color(0.7, 0.55, 0.35)
const DEBRIS_COUNT := 220

var arena := Rect2(-1200, -800, 2400, 1600)
var _debris: Array[Vector3] = []


func setup(p_arena: Rect2, seed_value: int) -> void:
	arena = p_arena
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_debris.clear()
	for i in DEBRIS_COUNT:
		_debris.append(Vector3(
				rng.randf_range(arena.position.x, arena.end.x),
				rng.randf_range(arena.position.y, arena.end.y),
				rng.randf_range(4.0, 14.0)))
	queue_redraw()


func _draw() -> void:
	draw_rect(arena.grow(400.0), WATER.darkened(0.6))
	draw_rect(arena, WATER)
	for d in _debris:
		draw_circle(Vector2(d.x, d.y), d.z, DEBRIS)
		draw_arc(Vector2(d.x, d.y), d.z * 2.2, 0.2, 2.4, 12, Color(DEBRIS, 0.5), 1.5)
	draw_rect(arena, EDGE, false, 6.0)
