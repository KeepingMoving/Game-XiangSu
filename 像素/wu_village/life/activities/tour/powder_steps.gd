extends RefCounted
## R02。传送、上车和离地不补看不见的脚步。两个着色者都用这段距离计算。
const LENGTH:=0.60
const LIFE:=45.0
const LIMIT:=24
const TOLERANCE:=0.00001

static func reset(state: Dictionary,at: Vector3) -> void:
	state.previous=at
	state.remainder=0.0

static func steps(state: Dictionary,at: Vector3) -> PackedVector3Array:
	var output:=PackedVector3Array()
	if not state.has("previous"):
		reset(state,at)
		return output
	var previous: Vector3=state.previous
	var d:=previous.distance_to(at)
	if not is_finite(d) or d>1.85:
		reset(state,at)
		return output
	var along: float=LENGTH-state.remainder
	while along<=d+TOLERANCE:
		output.append(previous.move_toward(at,along))
		along+=LENGTH
	state.remainder=maxf(0.0,d+LENGTH-along)
	state.previous=at
	return output

static func advance(rows: Array,times: Array,dt: float) -> bool:
	var changed:=false
	for i in range(times.size()-1,-1,-1):
		times[i]-=dt
		if times[i]<=0.000001:
			times.remove_at(i)
			rows.remove_at(i)
			changed=true
		elif times[i]>LIFE-0.54: changed=true
	return changed
