extends RefCounted


func select(player: CharacterBody3D, heading: Vector3, points: Dictionary[StringName, Vector3],
		maximum: float, allow_cane: bool) -> StringName:
	var best: StringName = &""
	var best_score := -INF
	for target: StringName in points:
		if target == &"cane" and not allow_cane:
			continue
		var origin := player.global_position
		var toward := points[target] - origin
		var range_to := toward.length()
		if range_to > maximum:
			continue
		var direction := Vector3(toward.x, 0.0, toward.z).normalized()
		var aim := heading.dot(direction) if not direction.is_zero_approx() else 1.0
		if aim < 0.24 and range_to > 0.75:
			continue
		var eye := origin + Vector3.UP * 1.18
		var point := points[target] + Vector3.UP * 1.18
		if not clear_line(player.get_world_3d(), eye, point):
			continue
		var score := aim * 2.0 - range_to * 0.75
		if score > best_score:
			best = target
			best_score = score
	return best


static func clear_line(world: World3D, origin: Vector3, target: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(origin, target, 1)
	return world.direct_space_state.intersect_ray(query).is_empty()
