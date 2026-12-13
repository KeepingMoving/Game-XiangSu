extends RefCounted
## 跑两圈后保留原物。稻田和钓台是目标，路径来自实际村庄。
const START := Vector3(7.95,0,4.05)
const FIELD := Vector3(-67,0,-31)
const PIER := Vector3(-30,0,42)
const GRASS:=Vector3(-31,0,42)
const BUCKET := Vector3(-29,0,47)
const STOPS := [Vector3(-4,0,-12),Vector3(-32,0,-22),FIELD,Vector3(-57,0,4),PIER,Vector3(-42,0,14)]
var paths
var data: Dictionary
var _sense := 0.0

func _init(book,roads=null) -> void:
	paths = roads
	data = book.state.world.get_or_add("dog",{"at":START,"laps":0,"owner":"dog","uid":"cane:1","guard":0.0,
		"next":0,"wait":6.0,"path":PackedVector3Array(),"node":0,"dir":Vector3.LEFT,"scent":Vector3.INF,
		"sniff":false,"look":0.0,"speed":0.0,"follow":false,"angle":0.0})

	data.merge({"nose":"scent" if data.sniff else "","side_scent":Vector3.INF,"ears":0.0,"dive":"","splash_day":0,"dive_time":0.0,"fish":0.0,"help":0.0,
		"look":0.0,"whistle":0.0,"shore":PIER,"wet_at":Vector3.ZERO,"saved_dir":Vector3.LEFT})

func look_back(toward: Vector3) -> bool:
	if data.owner!="dog" or data.look>0 or data.help>0 or data.follow or data.dive!="": return false
	data.saved_dir=data.dir
	data.dir=data.at.direction_to(toward)
	data.look=1.5
	data.help=8.0
	return true

func splash(day: int,at: Vector3) -> bool:
	if at.distance_to(PIER)>16 or data.guard>0 or data.dive!="": return false
	var dock:=Vector3(-30.0,0,clampf(at.z,46.0,49.8))
	var edge:=Vector3(-32.62 if at.x< -30 else -27.14,-0.22,dock.z)
	var shore: Vector3=paths.near(dock) if paths else dock
	if not shore.is_finite() or shore.distance_to(dock)>1.64: return false
	_find(shore)
	if data.path.is_empty(): return false
	data.shore=shore
	data.wet_at=edge
	data.splash_day=day
	data.dive="approach"
	data.fish=0.0
	data.look=0.0
	data.dive_time=0.0
	data.wait=0.0
	_clear_trail()
	return true

func _swim(dt: float) -> void:
	data.dive_time+=dt
	var t:=clampf(data.dive_time/1.36,0,1)
	if data.dive=="out":
		data.dir=data.shore.direction_to(data.wet_at)
		data.at=data.shore.lerp(data.wet_at,t)+Vector3.UP*0.79*sin(t*PI)
		if t>=1:
			data.dive="return"
			data.dive_time=0.0
			data.fish=9.6
	else:
		data.dir=data.wet_at.direction_to(data.shore)
		data.at=data.wet_at.lerp(data.shore,t)+Vector3.UP*0.28*sin(t*PI)
		if t>=1:
			data.dive=""
			data.wait=4.0
			data.path=PackedVector3Array()
			data.node=0
			data.at=data.shore
			data.dir=Vector3.FORWARD

func restart() -> void:
	if data.owner in ["hand","tube","pup"] or data.dive!="": return
	data.owner = "dog"
	data.laps = 0
	data.next = 2
	data.wait = 1.5
	data.path = PackedVector3Array()
	data.node = 0
	data.follow = false
	data.guard = 0
	_clear_trail()
	data.look=0.0
	data.fish=0.0
	data.whistle = 0.0

func call_back() -> bool:
	if data.owner=="dog" or data.dive!="": return false
	data.follow = true
	data.whistle = 32.0
	data.wait = 0.0
	data.path = PackedVector3Array()
	data.node = 0
	_sense = 0.0
	return true

func guarding(at: Vector3) -> bool:
	return data.guard>0 and data.follow and data.at.distance_to(at)<=12.0

func guard() -> void:
	if data.dive=="approach": data.dive=""
	data.look=0.0
	if data.owner=="dog": data.owner = "dock"
	data.guard = 60.0
	data.wait = 0.0
	_sense = 0.0
	data.follow = true
	data.path = PackedVector3Array()
	data.node = 0
	_clear_trail()

func grab(at: Vector3) -> bool:
	if data.owner!="dog" or data.at.distance_to(at)>2.0: return false
	var to: Vector3 = at-data.at
	if to.length()>0.36 and to.normalized().dot(data.dir)<-0.2: return false
	data.owner = "hand"
	data.look=0.0
	_clear_trail()
	if data.dive!="approach":
		data.path = PackedVector3Array()
		data.node = 0
	data.wait = 1.5
	return true

func _find(dest: Vector3) -> void:
	data.path = paths.route(data.at,paths.near(dest)) if paths else PackedVector3Array([dest])
	data.node = 0

func _clear_trail() -> void:
	data.sniff=false
	data.nose=""
	data.ears=0.0
	data.scent=Vector3.INF
	data.side_scent=Vector3.INF

## 气味半径取直线，选择按实际可走的路程。栈桥的桶在栏杆外，鼻子可从边上探到。
func _pick_scent() -> void:
	var best:=""
	var best_length:=INF
	var found:=PackedVector3Array()
	var original:String=data.nose
	if data.wait>0.0 and not data.sniff: return
	for key in ["scent","side_scent"] if original!="side_scent" else ["side_scent","scent"]:
		var p:Vector3=data[key]
		if not p.is_finite() or p.distance_to(data.at)>12.0: continue
		var q:Vector3=paths.near(p) if paths else p
		if not q.is_finite() or q.distance_to(p)>1.45: continue
		var route:PackedVector3Array=paths.route(data.at,q) if paths else PackedVector3Array([q])
		if route.is_empty(): continue
		var d:=0.0
		var x:Vector3=data.at
		for y in route:
			d+=x.distance_to(y)
			x=y
		if best==original and best!="" and d>best_length-1.0: continue
		if d>=best_length: continue
		best=key
		best_length=d
		found=route
	if best==original and (best=="" or (not data.path.is_empty() and found[-1]==data.path[-1])): return
	data.nose=best
	data.sniff=best!=""
	data.ears=0.0
	if best=="":
		_find(STOPS[data.next])
		return
	data.path=found
	data.node=0
	data.ears=0.105

func step(dt: float,feet: Vector3) -> void:
	data.guard = maxf(0,data.guard-dt)
	data.whistle = maxf(0,data.get("whistle",0.0)-dt)
	data.speed = 0.0
	data.help=maxf(0,data.help-dt)
	data.fish=maxf(0,data.fish-dt)
	if data.look>0:
		data.look=maxf(0,data.look-dt)
		if data.look<=0: data.dir=data.saved_dir
		return
	if data.dive in ["out","return"]:
		_swim(dt)
		return
	if data.dive=="approach" and data.node>=data.path.size():
		if data.at.distance_to(data.shore)>0.06:
			_find(data.shore)
			if data.path.is_empty(): data.dive=""
			return
		data.dive="out"
		if data.owner=="dog": data.owner="dock"
		return
	_sense-=dt
	if data.nose!="" and not data[data.nose].is_finite():
		_sense=0.0
	if _sense<=0.000001 and data.dive=="":
		_sense=0.25
		if data.follow and data.guard<=0 and data.whistle<=0:
			data.follow = false
			data.path = PackedVector3Array()
			data.node = 0
		if data.follow:
			if data.at.distance_to(feet)<2.1:
				data.path = PackedVector3Array()
				data.node = 0
				return
			if data.path.is_empty() or data.path[-1].distance_to(feet)>2: _find(feet)
		elif data.owner=="dog":
			_pick_scent()
	if data.ears>0:
		data.ears=maxf(0,data.ears-dt)
		return
	if data.wait>0:
		data.wait -= dt
		return
	if data.node>=data.path.size():
		if data.follow: return
		if data.sniff and data.nose!="":
			var here:String=data.nose
			data[here]=Vector3.INF
			data.wait=2.5 if here=="side_scent" else 1.0
			data.nose=""
			data.sniff=false
			data.ears=0.0
			data.node=0
			data.path=PackedVector3Array()
			if here=="scent" and data.owner=="dog" and data.at.distance_to(BUCKET)<2:
				data.owner="dock"
				_clear_trail()
			return
		if not data.path.is_empty():
			if data.next==4 and data.laps<2:
				data.laps += 1
				data.wait = 2.0
				if data.laps>=2 and data.owner=="dog": data.owner = "dock"
			if data.laps>=2:
				data.next = 5 if data.next==4 else 4
				data.wait = 8.0 if data.next==4 else 14.0
			else:
				data.next = (data.next+1)%STOPS.size()
		_find(STOPS[data.next])
		if data.path.is_empty(): data.wait = 2.0; return
		var to: Vector3 = data.path[mini(1,data.path.size()-1)]-data.at
		if to.length()>0.02: data.dir = to.normalized()
		if data.wait>0: return
	var speed := 4.0 if data.at.distance_to(FIELD)<8 or data.laps>=2 else 11.0
	if data.follow: speed = 6.6
	if data.dive=="approach": speed=11.0
	var distance := speed*dt
	while distance>0 and data.node<data.path.size():
		var p: Vector3 = data.path[data.node]
		var dir: Vector3 = p-data.at
		if dir.length()>0.02: data.dir = dir.normalized()
		var end: Vector3 = data.at.move_toward(p,distance)
		distance -= end.distance_to(data.at)
		data.at = end
		data.speed = speed
		if end.distance_to(p)>0.001: break
		data.node += 1
