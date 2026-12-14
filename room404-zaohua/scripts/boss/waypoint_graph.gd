extends RefCounted
## Horizontal visibility graph for the four corridors. Rectangle bounds include
## clearance for the pursuer. Extra steering points route round the room props.

const WAYPOINTS: Array[Vector2] = [
	Vector2.ZERO, Vector2(0,4.8), Vector2(-6,5.4), Vector2(7.5,5.4),
	Vector2(7.8,1.2), Vector2(7.5,-5.5), Vector2(-6,-5.5), Vector2(-4.5,.8)
]
const STEERING: Array[Vector2] = [
	Vector2(-5.4,1.34), Vector2(-2,1.34), Vector2(0,2.6), Vector2(0,1.34),
	Vector2(1.73,1.34), Vector2(1.73,-1.44), Vector2(-1.73,-1.44),
	Vector2(-5.25,4.94), Vector2(5.35,4.94), Vector2(.0,-2.17),
	Vector2(-5.25,-5.0), Vector2(5.35,-5.0), Vector2(-2,2.6)
]

var _points: Array[Vector2] = []
var _walls: Array[Rect2] = []
var _cost: Array[PackedFloat32Array] = []
var _via: Array[PackedInt32Array] = []


func _block(left: float, top: float, right: float, bottom: float) -> void:
	_walls.append(Rect2(left,top,right-left,bottom-top))


func configure(breached: bool) -> void:
	_points.clear()
	_walls.clear()
	_cost.clear()
	_via.clear()
	_block(-4.62,-4.62,4.62,-3.64)
	_block(3.64,-4.62,4.62,4.62)
	_block(-4.62,3.64,-.72,4.62)
	_block(.72,3.64,4.62,4.62)
	if breached:
		_block(-4.62,-4.62,-3.64,-.35)
		_block(-4.62,1.92,-3.64,4.62)
		_block(-4.02,-2.57,-2.1,.4)
	else:
		_block(-4.62,-4.62,-3.64,4.62)
		_block(-8.1,3.42,-4.12,4.36)
		_block(4.,-4.59,9.55,-3.65)
		_block(-4.02,-1.9,-2.1,1.08)
	_block(-4.03,1.94,-2.23,3.78)
	_block(-1.49,-.67,-.39,.58)
	_block(.28,-.19,1.47,.91)
	_block(-.85,-1.05,.85,.69)
	_block(-1.1,-4.,1.5,-2.79)
	_block(2.34,-4.,4.,-2.62)
	# Take the open side of the 504 stairs and leave a turn-in from
	# both the laundry balcony and the corridor.
	_block(4.39,-1.48,6.32,3.01)
	_block(-8.1,4.22,-6.26,5.25)
	_block(2.41,5.59,4.59,6.86)
	_block(-8.1,-2.68,-6.59,-1.09)
	for point: Vector2 in WAYPOINTS + STEERING:
		# Some waypoints (notably room centre) can be occupied by furniture.
		if clear(point,point):
			_points.append(point)
	var count := _points.size()
	for i in count:
		var costs := PackedFloat32Array()
		var next := PackedInt32Array()
		for j in count:
			var reachable := clear(_points[i],_points[j])
			costs.append(_points[i].distance_to(_points[j]) if reachable else INF)
			next.append(j if reachable else -1)
		_cost.append(costs)
		_via.append(next)
	for k in count:
		for i in count:
			for j in count:
				var candidate := _cost[i][k]+_cost[k][j]
				if candidate+.001 < _cost[i][j]:
					_cost[i][j] = candidate
					_via[i][j] = _via[i][k]


func clear(start: Vector2, finish: Vector2) -> bool:
	var d := finish-start
	for block: Rect2 in _walls:
		if maxf(start.x,finish.x) < block.position.x or minf(start.x,finish.x) > block.end.x:
			continue
		if maxf(start.y,finish.y) < block.position.y or minf(start.y,finish.y) > block.end.y:
			continue
		var low := 0.
		var high := 1.
		if absf(d.x) > .00001:
			var u := (block.position.x-start.x)/d.x
			var v := (block.end.x-start.x)/d.x
			low = maxf(low,minf(u,v))
			high = minf(high,maxf(u,v))
		if absf(d.y) > .00001:
			var u := (block.position.y-start.y)/d.y
			var v := (block.end.y-start.y)/d.y
			low = maxf(low,minf(u,v))
			high = minf(high,maxf(u,v))
		if low <= high:
			return false
	return true


func next_step(start: Vector2, goal: Vector2) -> Vector2:
	if clear(start,goal):
		return goal
	var starts := PackedInt32Array()
	var ends := PackedInt32Array()
	var best := INF
	var choice := start
	for i in _points.size():
		if clear(start,_points[i]):
			starts.append(i)
		if clear(goal,_points[i]):
			ends.append(i)
	# A player can hug a prop more closely than the boss can. Approach the
	# best visible corner of that aisle without clipping the prop itself.
	if ends.is_empty():
		for i in _points.size():
			var distance := goal.distance_squared_to(_points[i])
			if distance < best:
				best = distance
				ends.resize(1)
				ends[0] = i
		best = INF
	for i in starts:
		var first := start.distance_to(_points[i])
		for j in ends:
			var cost := first+_cost[i][j]+_points[j].distance_to(goal)
			if cost >= best-.001:
				continue
			best = cost
			var next := _via[i][j]
			if first < .04 and next >= 0 and clear(start,_points[next]):
				choice = _points[next]
			else:
				choice = _points[i]
	return choice
