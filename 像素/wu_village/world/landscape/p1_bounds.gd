extends RefCounted
## Shared P1 limits for movement recovery, checkpoint loading and roadworks.
const EDGE := 112.0

static func contains(p: Vector3) -> bool:
	return p.is_finite() and maxf(absf(p.x), absf(p.z)) <= EDGE
