extends RefCounted

# Terrain, villagers and props block both the shoulder camera and the player's reach.
const SIGHT_MASK := 1 | 2 | 8 | 32
const AIM_MARGIN := Vector2(0.065, 0.03)
const STANDING_HEIGHT := 1.8
var player: CharacterBody3D
var targets: Dictionary

func _init(walker: CharacterBody3D, points: Dictionary) -> void:
	player = walker
	targets = points

static func unobstructed(world: World3D, a: Vector3, b: Vector3, ignore: RID = RID()) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(a, b, SIGHT_MASK)
	if ignore.is_valid():
		ray.exclude = [ignore]
	ray.hit_from_inside = true
	return world.direct_space_state.intersect_ray(ray).is_empty()

func _in_reticle(camera: Camera3D, collider: CollisionShape3D) -> bool:
	# Give low lids the same reach above ground as a standing villager. Project
	# the actual box into camera space, then allow a small angular margin.
	var size: Vector3 = collider.shape.size
	var bounds := AABB(-0.5 * size, size)
	bounds.size.y = maxf(STANDING_HEIGHT, size.y)
	var relative := camera.global_transform.affine_inverse() * collider.global_transform
	var projected := relative * bounds
	var center := projected.get_center()
	var extent := Vector2(projected.size.x, projected.size.y) * 0.5 - center.z * AIM_MARGIN
	return center.z < 0.0 and absf(center.x) <= extent.x and absf(center.y) <= extent.y

func sample_target(max_m: float) -> Dictionary:
	var camera: Camera3D = player.camera
	var origin := player.global_position + Vector3.UP * 1.2
	var view := -camera.global_basis.z
	var best: Dictionary = {"target":"", "clear":false, "distance":INF}
	var best_score := INF
	for id: String in targets:
		var node: Node3D = targets[id]
		if not node.visible:
			continue
		var point := node.global_position + Vector3.UP * (0.8 if id == "bin" else 1.2)
		var offset := point - origin
		var dist := offset.length()
		var limit: float = max_m if id == "quest_prop_steel_coil" else player.tuning.interact_range
		if dist > limit:
			continue
		if Vector2(offset.x, offset.z).dot(Vector2(view.x, view.z)) < -0.38:
			continue
		var solid: StaticBody3D = node.get_node("Solid")
		if not _in_reticle(camera, solid.get_node("Collider")):
			continue
		var aim := (point - camera.global_position).normalized().dot(view)
		var score := (1.0 - aim) * 25.0 + dist * 0.09
		if score >= best_score:
			continue
		var world := player.get_world_3d()
		if not unobstructed(world, origin, point, solid.get_rid()):
			continue
		if not unobstructed(world, camera.global_position, point, solid.get_rid()):
			continue
		best_score = score
		best = {"target":id, "distance":dist, "clear":true}
	return best
