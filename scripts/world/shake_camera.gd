## Trauma-based screen shake: shake strength is trauma squared, so small hits are subtle and big ones are dramatic and it decays smoothly instead of stopping dead.
class_name ShakeCamera
extends Camera2D

const MAX_OFFSET := 18.0
const DECAY_PER_SECOND := 1.6

var trauma := 0.0
var _noise_time := 0.0


func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)


func _process(delta: float) -> void:
	if trauma <= 0.0:
		offset = Vector2.ZERO
		return
	_noise_time += delta * 40.0
	var strength := trauma * trauma * MAX_OFFSET
	offset = Vector2(sin(_noise_time * 1.3), cos(_noise_time * 1.7)) * strength
	trauma = maxf(trauma - DECAY_PER_SECOND * delta, 0.0)
