## The player's single resource.
class_name LightReserve
extends RefCounted

signal changed(current: float, maximum: float)
signal depleted

var maximum: float
var current: float
var _depleted_emitted := false


func _init(max_value: float = 100.0, start_value: float = 100.0) -> void:
	maximum = maxf(max_value, 0.0)
	current = clampf(start_value, 0.0, maximum)


func ratio() -> float:
	return current / maximum if maximum > 0.0 else 0.0


func is_empty() -> bool:
	return current <= 0.0


## A voluntary spend must leave some light behind.
func can_spend(amount: float) -> bool:
	return amount >= 0.0 and current - amount > 0.0


func try_spend(amount: float) -> bool:
	if not can_spend(amount):
		return false
	_set_current(current - amount)
	return true


## Involuntary loss (passive drain, shade contact).
func drain(amount: float) -> void:
	if amount <= 0.0:
		return
	_set_current(current - amount)


func restore(amount: float) -> void:
	if amount <= 0.0:
		return
	_set_current(current + amount)


## Raising the maximum (an upgrade) also grants the added capacity, so buying it feels immediately useful instead of handing the player an empty bucket.
func set_maximum(new_maximum: float) -> void:
	var added := new_maximum - maximum
	maximum = maxf(new_maximum, 0.0)
	_set_current(current + maxf(added, 0.0))


func _set_current(value: float) -> void:
	var clamped := clampf(value, 0.0, maximum)
	if is_equal_approx(clamped, current) and clamped > 0.0:
		return
	current = clamped
	changed.emit(current, maximum)
	if current <= 0.0 and not _depleted_emitted:
		_depleted_emitted = true
		depleted.emit()
