extends RefCounted

const ORIGIN := Vector3(10, 0, -6)
const END := Vector3(24, 0, 18)
const WALK_TIME := 10.8
var elapsed: float = 0.0
var active: bool = false

func advance(elder: Node3D, delta: float, config: Dictionary) -> void:
	if not active:
		return
	elapsed += delta
	var t := minf(1.0, elapsed / WALK_TIME)
	elder.position = ORIGIN.lerp(END, t)
	if t < 1.0:
		elder.rotation.y = atan2(-14.0, -24.0)
		elder.set_motion(2.6, false)
		return
	elder.set_motion(0, false)
	var pause: float = config.patrol_pause
	var turn: float = config.patrol_turn
	var half := pause + turn
	var phase := fposmod(elapsed - WALK_TIME, half * 2.0)
	var weight := smoothstep(pause, half, fposmod(phase, half))
	elder.rotation.y = PI * (1.0 - weight if phase < half else weight)
