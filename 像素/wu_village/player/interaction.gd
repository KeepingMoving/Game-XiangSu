extends RefCounted

var reach := 2.5
var cycle := 0
var chosen := ""
var nearby: Array[String] = []

func select(space: PhysicsDirectSpaceState3D, eye: Vector3, gaze: Vector3,
		points: Dictionary, camera: Camera3D = null) -> String:
	var ranked: Array[Dictionary] = []
	for id: String in points:
		var point: Vector3 = points[id]
		var offset := point - eye
		var distance := offset.length()
		if distance > reach:
			continue
		var dot := gaze.dot(offset.normalized())
		if dot < -0.36 and distance > 0.7:
			continue
		if space and distance > 0.05:
			var ray := PhysicsRayQueryParameters3D.create(eye, point, 1 | 8 | 32)
			var hit := space.intersect_ray(ray)
			if not hit.is_empty() and not id in hit.collider.get_meta("allows",[]):
				continue
		var score := distance * 0.18 - dot
		if camera:
			var center := camera.get_viewport().get_visible_rect().size * 0.5
			score = camera.unproject_position(point).distance_to(center) / center.y + distance * 0.055
		# The rope remains accessible via the wheel selector without stealing a crank.
		if id == "reset": score += 0.42
		ranked.append({"id":id, "score":score, "distance":distance})
	ranked.sort_custom(func(a,b): return a.score < b.score if a.score != b.score else a.id < b.id)
	nearby.clear()
	for row in ranked:
		nearby.append(row.id)
	if nearby.is_empty():
		chosen = ""
	elif cycle and chosen in nearby:
		chosen = nearby[posmod(nearby.find(chosen) + cycle,nearby.size())]
	elif chosen not in nearby or not _manual:
		chosen = nearby[0]
		_manual = false
	cycle = 0
	return chosen

var _manual := false

func scroll(direction: int) -> void:
	cycle = direction
	_manual = true

func prefer(id: String) -> void:
	if id in nearby:
		chosen = id
		_manual = true
		cycle = 0

func auto_aim() -> void:
	_manual = false
