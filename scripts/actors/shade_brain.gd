## Decision logic for a Shade, separated from the node so it can be tested directly.
class_name ShadeBrain
extends RefCounted

enum State { DRIFT, STALK, BURNING, STUNNED, DYING }

const STATE_NAMES := {
	State.DRIFT: "drift",
	State.STALK: "stalk",
	State.BURNING: "burning",
	State.STUNNED: "stunned",
	State.DYING: "dying",
}


## Priority order matters: death beats stun, stun beats burning, burning beats stalking.
static func next_state(
		state: State,
		hp: float,
		stun_left: float,
		distance: float,
		lantern_radius: float,
		aggro_radius: float) -> State:
	if state == State.DYING or hp <= 0.0:
		return State.DYING
	if stun_left > 0.0:
		return State.STUNNED
	if distance <= lantern_radius:
		return State.BURNING
	if distance <= aggro_radius:
		return State.STALK
	return State.DRIFT


## Fraction of base speed per state.
static func speed_factor(state: State) -> float:
	match state:
		State.DRIFT:
			return 0.4
		State.STALK:
			return 1.0
		State.BURNING:
			return 0.55
		_:
			return 0.0


static func state_name(state: State) -> String:
	return STATE_NAMES.get(state, "?")
