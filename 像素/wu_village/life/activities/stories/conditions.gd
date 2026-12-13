extends RefCounted
## 连续保持统一按 120Hz 子步计时。移动、跳段、场景重载均不继承未完成的持续时间。
var steps := 0
var limit := 0
var _part := 0.0
var settled:=false

func _init(count: int) -> void:
	limit = count

func feed(valid: bool,seconds: float) -> bool:
	if not valid:
		reset()
		return false
	_part += maxf(seconds,0)*120
	var whole := floori(_part+0.0000001)
	steps = mini(limit,steps+whole)
	_part -= whole
	return steps>=limit

func reset() -> void:
	steps = 0
	_part = 0

func shade(area:float,seconds:float) -> bool:
	if area<0.6: settled=false
	if feed(area>=0.8,seconds): settled=true
	return settled

func leave() -> void:
	reset()
	settled=false

static func parking(at: Vector3,park: Vector3,speed: float,nest: Vector3,cat_home: bool) -> bool:
	return cat_home and at.distance_to(park)<=0.3 and speed<=0.05 and at.distance_to(nest)>1.65

static func coverage(offset: float,patch: float,foot: float) -> float:
	var left := maxf(-patch*0.5,offset-foot*0.5)
	var right := minf(patch*0.5,offset+foot*0.5)
	return maxf(0,right-left)/maxf(0.01,foot)

static func movie(shade: float,rows: int,light: bool) -> bool:
	return light and shade>=0.80 and rows>0

static func paper(moisture: float,safe: bool,speed: float) -> bool:
	return safe and speed<=0.05 and moisture<=0.20

static func linked(spots: Array,radius: float) -> int:
	if spots.is_empty(): return 0
	for i in range(1,spots.size()):
		if spots[i].distance_to(spots[i-1])>2*radius: return i
	return spots.size()
