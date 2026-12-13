extends RefCounted
## 跑两圈后保留原物。稻田和钓台是目标，路径来自实际村庄。
const START := Vector3(7.95,0,4.05)
const FIELD := Vector3(-67,0,-31)
const PIER := Vector3(-30,0,42)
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

func restart() -> void:
	if data.owner=="hand" or data.owner=="tube": return
	data.owner = "dog"
	data.laps = 0
	data.next = 2
	data.wait = 1.5
	data.path = PackedVector3Array()
	data.node = 0
	data.follow = false
	data.guard = 0
	data.whistle = 0.0

func call_back() -> bool:
	if data.owner=="dog": return false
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
	if data.owner=="dog": data.owner = "dock"
	data.guard = 60.0
	data.wait = 0.0
	_sense = 0.0
	data.follow = true
	data.path = PackedVector3Array()
	data.node = 0
	data.wait = 0
	_sense = 0

func grab(at: Vector3) -> bool:
	if data.owner!="dog" or data.at.distance_to(at)>2.0: return false
	var to: Vector3 = at-data.at
	if to.length()>0.36 and to.normalized().dot(data.dir)<-0.2: return false
	data.owner = "hand"
	data.sniff = false
	data.scent = Vector3.INF
	data.path = PackedVector3Array()
	data.node = 0
	data.wait = 1.5
	return true

func _find(dest: Vector3) -> void:
	data.path = paths.route(data.at,paths.near(dest)) if paths else PackedVector3Array([dest])
	data.node = 0

func step(dt: float,feet: Vector3) -> void:
	data.guard = maxf(0,data.guard-dt)
	data.whistle = maxf(0,data.get("whistle",0.0)-dt)
	data.speed = 0.0
	if data.wait>0:
		data.wait -= dt
		return
	_sense -= dt
	if _sense<=0:
		_sense = 0.25
		var smell: bool = data.scent.is_finite() and data.at.distance_to(data.scent)<=12 and data.owner=="dog" and not data.follow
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
		elif smell and not data.sniff:
			data.sniff = true
			_find(data.scent)
		elif data.sniff and not smell:
			data.sniff = false
			_find(STOPS[data.next])
	if data.node>=data.path.size():
		if data.follow: return
		if data.sniff:
			data.wait = 1.0
			data.scent = Vector3.INF
			if data.owner=="dog" and data.at.distance_to(BUCKET)<2: data.owner="dock"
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
