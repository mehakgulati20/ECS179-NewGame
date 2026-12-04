## Works out why a pulse can or cannot fire so the HUD and the refusal message say the same thing.
class_name PulseStatus
extends RefCounted

enum State { READY, COOLDOWN, TOO_DIM }


static func evaluate(cooldown_left: float, reserve: LightReserve, cost: float) -> State:
	if cooldown_left > 0.0:
		return State.COOLDOWN
	if not reserve.can_spend(cost):
		return State.TOO_DIM
	return State.READY


static func label_for(state: State, cost: float) -> String:
	match state:
		State.COOLDOWN:
			return "Pulse cooling down"
		State.TOO_DIM:
			return "Too dim to pulse (needs %d light) - collect embers" % ceili(cost)
	return "Pulse ready (costs %d light)" % ceili(cost)
