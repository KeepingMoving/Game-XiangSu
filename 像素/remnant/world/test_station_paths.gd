extends SceneTree
## Flood-fill the level that Godot actually collides with. Each target needs a standing
## capsule, a traversable chain to it and a short unobstructed eye-to-item ray.
const Station := preload("res://remnant/world/station.gd")
const ADAPTATIONS := ["armored","anti_light","fire_resist","sound","route","hoard","gate"]
var station
var capsule := CapsuleShape3D.new()
var samples: Dictionary = {}
var reached: Dictionary = {}
var distance: Dictionary = {}
var failures: Array[String] = []
var checks := 0
var variants := 0
var longest_escape := 0.0

func _initialize() -> void:
	capsule.radius = 0.31
	capsule.height = 1.72
	call_deferred("_run")

func _run() -> void:
	for visit in range(1,4):
		var options: Array = [[]]
		if "--quick" not in OS.get_cmdline_user_args():
			for id: String in ADAPTATIONS: options.append([id])
			options.append(["route","hoard"])
		for traits: Array in options:
			station = Station.new()
			station.configure(visit,traits)
			root.add_child(station)
			await physics_frame
			await physics_frame
			station.set_recovery("C2")
			samples.clear()
			_fill(Vector2i(0,37))
			var ids: Dictionary = station.markers()
			var deployment: Dictionary=station.enemy_spawns()
			_expect(deployment.puppet.size()+deployment.dog.size()+deployment.guard.size()==[10,13,16][visit-1],"deployment budget")
			_expect(ids.has("root1")==(visit==2) and ids.has("root2")==(visit==2),"correct roots")
			_expect(ids.has("shaft2")==(visit==3) and ids.has("fuse")==(visit==3),"correct backup")
			for id: String in ids:
				var blocked := id in ["chest","jade","shrine","pillar","lift","sun","evidence"]
				if blocked or id=="corpse" or id in ["shaft","shaft2","root1","root2","backup","fuse","curio","battery1","battery2","station_key","boss_supply","compass","cache","lock","blast","gate","smg","toy","bell","pack"]:
					_expect(_can_see(station.marker(id))!=blocked,"initial access "+id)
			station.open_gate("blast")
			station.open_gate("lock")
			await physics_frame
			await physics_frame
			samples.clear()
			_fill(Vector2i(0,37))
			for id in ["pillar","shrine","evidence","chest","jade"]:
				_expect(_can_see(station.marker(id)),"open access "+id)
			_expect(not _can_see(station.marker("lift")),"X3 gated by core")
			station.close_gate("blast")
			station.open_gate("lift")
			await physics_frame
			await physics_frame
			samples.clear()
			_fill(Vector2i(-4,-58))
			for id in ["sun","lift"]:
				_expect(_can_see(station.marker(id)),"escape access "+id)
			_expect(not _can_see(station.marker("station_key")),"sealed chamber")
			var direct := _shortest_to(station.marker("lift"))
			_expect(direct>50 and direct<115,"escape walking distance")
			longest_escape=maxf(longest_escape,direct)
			variants+=1

			if not failures.is_empty():
				for msg in failures: print(msg)
				quit(1)
				return
			root.remove_child(station)
			station.free()
	print("STATION_PATHS variants=%d checks=%d failures=%d longest_escape_grid_m=%.1f"%[variants,checks,failures.size(),longest_escape])
	quit(0)

func _expect(success: bool,label: String) -> void:
	checks+=1
	if not success:
		failures.append("FAIL visit=%d traits=%s %s" % [station.visit,str(station.traits),label])

func _fill(start: Vector2i) -> void:
	reached.clear()
	distance.clear()
	var queue: Array[Vector2i]=[start]
	reached[start]=_height(start)
	distance[start]=0
	var i:=0
	while i<queue.size():
		var pos:=queue[i]
		i+=1
		for shift: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var next:=pos+shift
			if reached.has(next) or next.x < -49 or next.x>47 or next.y < -98 or next.y>43: continue
			var h:=_height(next)
			if h < -7 or absf(h-float(reached[pos]))>0.47: continue
			reached[next]=h
			distance[next]=int(distance[pos])+1
			queue.append(next)

func _height(pos: Vector2i) -> float:
	if samples.has(pos): return samples[pos]
	var origin:=Vector3(pos.x,8.0,pos.y)
	var space: PhysicsDirectSpaceState3D=station.get_world_3d().direct_space_state
	var ray:=PhysicsRayQueryParameters3D.create(origin,origin+Vector3.DOWN*15,1)
	var hit:=space.intersect_ray(ray)
	var h:=-10.0
	if not hit.is_empty() and hit.normal.y>0.68:
		var feet: float=hit.position.y
		var params:=PhysicsShapeQueryParameters3D.new()
		params.shape=capsule
		params.collision_mask=1
		params.transform.origin=Vector3(pos.x,feet+0.94,pos.y)
		if space.intersect_shape(params,1).is_empty():
			h=feet
	samples[pos]=h
	return h

func _can_see(obj:Vector3) -> bool:
	return is_finite(_shortest_to(obj))

func _shortest_to(obj:Vector3) -> float:
	var best:=INF
	for x in range(roundi(obj.x)-2,roundi(obj.x)+3):
		for z in range(roundi(obj.z)-2,roundi(obj.z)+3):
			var p:=Vector2i(x,z)
			if not reached.has(p):continue
			var from:=Vector3(x,float(reached[p])+1.20,z)
			if from.distance_to(obj)>2.45:continue
			var ray:=PhysicsRayQueryParameters3D.create(from,obj,1)
			var hit: Dictionary=station.get_world_3d().direct_space_state.intersect_ray(ray)
			if hit.is_empty() or obj.distance_to(hit.position)<=0.25:
				best=minf(best,float(distance[p]))
	return best
