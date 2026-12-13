extends RefCounted
## 在老村现有路网一步步前进。进度在各自的活动数据里，图和临时拥堵由现场提供。
var data: Dictionary
var game
var name: String
var walking:=false

func _init(scene,live: Dictionary,guest: String,origin: Vector3) -> void:
	data=live
	game=scene
	name=guest
	data.merge({"at":origin,"road":PackedVector3Array(),"node":0,"destination":origin,
		"yaw":0.0,"wait":0.0,"job":"home"})

func _path(avoid:=Vector3.INF) -> void:
	var first: Vector3=game.paths.near(data.at)
	var end: Vector3=game.paths.near(data.destination)
	var route: PackedVector3Array=game.paths.route(first,end,avoid)
	if route.is_empty() and avoid.is_finite(): route=game.paths.route(first,end)
	if not route.is_empty() and data.destination.distance_to(end)<0.6 and end!=data.destination: route.append(data.destination)
	data.road=route
	data.node=1 if not route.is_empty() and data.at.distance_to(route[0])<0.018 else 0
	data.wait=0.0

func go(to: Vector3) -> bool:
	data.destination=to
	_path()
	return not data.road.is_empty()

func _obstacle(next: Vector3) -> Vector3:
	var dir: Vector3=next-data.at
	for villager in game.people.all.values():
		var d: Vector3=villager.p-next
		if d.length_squared()<0.47 and d.dot(dir)>0: return villager.p
	for id in game.people.passing:
		if id==name: continue
		var d: Vector3=game.people.passing[id]-next
		if d.length_squared()<0.43 and d.dot(dir)>0: return game.people.passing[id]
	if next.distance_squared_to(game.feet)<0.43 and (game.feet-next).dot(dir)>0: return game.feet
	return Vector3.INF

func advance(dt: float,speed: float) -> bool:
	walking=false
	if data.road.is_empty():
		data.wait+=dt
		if data.wait>0.66: _path()
		return false
	var length:=maxf(0,dt*speed)
	while length>0.00001 and data.node<data.road.size():
		var goal: Vector3=data.road[data.node]
		var next: Vector3=data.at.move_toward(goal,length)
		var obstruction:=_obstacle(next)
		if obstruction.is_finite():
			if data.at.distance_to(data.destination)<1.0: return true
			data.wait+=dt
			if data.wait>=0.47: _path(obstruction)
			return false
		var d: Vector3=next-data.at
		if d.length_squared()>0.000001:
			data.yaw=lerp_angle(data.yaw,atan2(d.x,d.z),minf(1.0,dt*16.0))
			walking=true
		data.at=next
		data.wait=0.0
		length-=d.length()
		if next.distance_to(goal)>0.0001: return false
		data.node+=1
	return data.node>=data.road.size()

func pose(actor: Node3D,front: float) -> void:
	actor.position=data.at
	actor.rotation.y=front if data.job=="home" else data.yaw
