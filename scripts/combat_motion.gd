extends RefCounted

const CONTACT := {&"attack": 0.16, &"eat": 0.20}
const RECOIL_TIME := 0.20
const HIT_TINT := Color("#ffab97")

static func recoil_weight(remaining: float) -> float:
	var elapsed := RECOIL_TIME - remaining
	return smoothstep(0.0, 0.04, elapsed) * (1.0 - smoothstep(0.04, RECOIL_TIME, elapsed))
