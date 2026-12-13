extends RefCounted
## 只在进村时建立。权重读取旧村地表的路网，房屋、树干、栅栏以实际碰撞为准。
const Roster = preload("roster.gd")
const EXTENT := 109
const Porch = preload("../activities/porch/footprint.gd")
var grid := AStarGrid2D.new()
var address := {}
var _cache := {}
# 可刨土真实边界，居民和狗优先绕行，坡口的硬路仍开放。
const DIG_ZONES := preload("../activities/crater/soil.gd").AREAS

func _init(street: Node3D) -> void:
	grid.region = Rect2i(-EXTENT,-EXTENT,EXTENT*2+1,EXTENT*2+1)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	var map: Image = street.terrain.get_image()
	if map.is_compressed(): map.decompress()
	var ratio := map.get_width()/256.0
	for z in range(-EXTENT,EXTENT+1):
		for x in range(-EXTENT,EXTENT+1):
			var cell := Vector2i(x,z)
			var sample := map.get_pixel(floori((x+128)*ratio),floori((z+128)*ratio))
			var soil := (DIG_ZONES.slope.has_point(cell) or DIG_ZONES.shoal.has_point(cell)) and sample.r<=0.55
			# countryside._docks 的十九块木板铺在水纹上方。只借中央一米，两侧留给木柱和钓具。
			var pier := x==-30 and z>=42 and z<=51
			if soil or (sample.b - sample.r*0.94 > 0.46 and not pier) or cell.distance_squared_to(Vector2i(55,58))<=49:
				grid.set_point_solid(cell)
			elif sample.r<0.65:
				grid.set_point_weight_scale(cell,1.85-sample.r)
	for collision: CollisionShape3D in street.get_node("ProtectedTerrain").get_children():
		if not collision.shape is BoxShape3D or collision.disabled: continue
		var sz: Vector3 = collision.shape.size
		var box := collision.transform * AABB(-sz*.5,sz)
		if box.end.y<0.18 or box.position.y>1.9: continue
		for z in range(ceili(box.position.z-0.68),floori(box.end.z+0.68)+1):
			for x in range(ceili(box.position.x-0.68),floori(box.end.x+0.68)+1):
				if grid.is_in_bounds(x,z): grid.set_point_solid(Vector2i(x,z))
	for row in Porch.FURNITURE+Roster.Chores.FURNITURE+preload("../activities/tour/grounds.gd").FURNITURE:
		var pos: Vector3=row[0]
		var half: Vector3=row[1]*0.5+Vector3(0.4,0,0.4)
		grid.set_point_solid(cell_of(pos))
		for z in range(ceili(pos.z-half.z),floori(pos.z+half.z)+1):
			for x in range(ceili(pos.x-half.x),floori(pos.x+half.x)+1): grid.set_point_solid(Vector2i(x,z))
	grid.set_point_solid(cell_of(preload("../activities/tour/grounds.gd").FRAME))
	grid.set_point_solid(Vector2i(-14,11)) # B008 榆木桌
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string("res://wu_village/world/old_hamlet.json")).buildings
	for row in rows:
		address[int(row.id.substr(1))] = row

func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x),roundi(p.z))

func walkable(p: Vector3) -> bool:
	return available(cell_of(p))

func available(c: Vector2i) -> bool:
	return grid.is_in_boundsv(c) and not grid.is_point_solid(c)

func at(i: int) -> Vector3:
	if i>=101:
		var point: Array = Roster.SITES[i]
		return Vector3(point[0],0,point[1])
	return Vector3(address[i].road_x,0,address[i].road_z)

func place(i: int) -> String:
	return Roster.SITES[i][2] if i>=101 else address[i].name

func near(p: Vector3, reserved: Array=[],distance:=1.52) -> Vector3:
	var origin := cell_of(p)
	for radius in 15:
		for z in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				if maxi(absi(x),absi(z))!=radius: continue
				var c := origin+Vector2i(x,z)
				if not available(c): continue
				var point := Vector3(c.x,0,c.y)
				var clear := true
				for other: Vector3 in reserved:
					if other.distance_squared_to(point)<distance*distance:
						clear = false
						break
				if clear: return point
	return Vector3.INF

func route(from: Vector3, to: Vector3, avoid:=Vector3.INF) -> PackedVector3Array:
	var a := cell_of(from)
	var b := cell_of(to)
	var key := Vector4i(a.x,a.y,b.x,b.y)
	if not available(a) or not available(b): return PackedVector3Array()
	if avoid==Vector3.INF and _cache.has(key): return _cache[key].duplicate()
	var obstacle := cell_of(avoid) if avoid.is_finite() else a
	var mark := obstacle!=a and obstacle!=b and available(obstacle)
	if mark: grid.set_point_solid(obstacle)
	var cells := grid.get_id_path(a,b)
	if mark: grid.set_point_solid(obstacle,false)
	var result := PackedVector3Array()
	for cell in cells:
		result.append(Vector3(cell.x,0,cell.y))
	if not avoid.is_finite():
		if _cache.size()>=700: _cache.clear()
		_cache[key] = result.duplicate()
	return result
