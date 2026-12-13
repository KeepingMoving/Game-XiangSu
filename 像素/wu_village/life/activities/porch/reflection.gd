extends RefCounted
## R03。只有水平放稳的水面会成像，按 120 步 / 秒累积，不跨读档续半程。
const Gate = preload("../stories/conditions.gd")
var clock := Gate.new(240)

func feed(still: bool,shade: float,dt: float) -> bool:
	return clock.feed(still and shade>=0.5,dt)

func disturb() -> void:
	clock.reset()

func progress() -> float:
	return clock.steps/240.0
