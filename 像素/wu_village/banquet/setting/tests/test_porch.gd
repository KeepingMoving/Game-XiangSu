extends SceneTree
## Use the assembled venue: the street stays at world origin and only B027's
## serving shelf is rotated. The four pots move the dish along world Z.
const Supper := preload("../../rules/supper.gd")
const Route := preload("../../route.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _run() -> void:
	var stage = load("res://wu_village/banquet/banquet.tscn").instantiate()
	root.add_child(stage)
	await physics_frame
	await physics_frame
	var porch := stage.get_node("Porch") as Node3D
	var tip := porch.get_node("PondTip") as Marker3D
	var at := tip.global_position
	_check(stage.game.water_check.call(at), "Ripple must land on the live pond")
	_check(Supper.POND.has_point(Vector2(at.x, at.z)), "Water marker missed the rule fixture")
	_check(not stage.game.water_check.call(Supper.UNCLE), "Fishing pier must stay dry")
	_check(porch.find_children("*", "CollisionShape3D", true, false).is_empty(), "Blocked passage")
	_check_shelf(porch)
	_check_access(stage.body)
	stage.free()
	print("Banquet sites and serving shelf failures ", failures)
	quit(int(failures > 0))


func _check_shelf(porch: Node3D) -> void:
	var hamlet: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(
			"res://wu_village/world/old_hamlet.json"))
	var wall: Dictionary
	for house: Dictionary in hamlet.buildings:
		if house.id == "B027": wall = house
	var anchor := porch.to_global(Vector3(6, 4, -3.1))
	_check(not wall.is_empty() and is_equal_approx(wall.entry_x, anchor.x)
			and absf(anchor.z - wall.z) < wall.d / 2, "Serving shelf missed B027's east wall")
	var shelf := (porch.get_node("ServingShelf") as MeshInstance3D).get_aabb()
	var game := Supper.new()
	for pot in Supper.EAVES.size():
		var base := porch.to_local(game.bowls[1] - Vector3.UP * 0.40)
		_check(shelf.has_point(base) and absf(shelf.end.y - base.y) < 0.01,
				"Dish is off the serving shelf in pot %d" % game.pot)
		game.complete = true
		game.next_pot()


func _check_access(player: CharacterBody3D) -> void:
	var space := player.get_world_3d().direct_space_state
	var body := player.get_node("Body") as CollisionShape3D
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body.shape
	query.collision_mask = player.collision_mask
	query.exclude = [player.get_rid()]
	var sites := [Supper.LIFT, Supper.UNCLE, Supper.BELOW_EAVES, Supper.CAT, Supper.COOK]
	sites.append_array(Supper.LOW_SPOTS)
	for stop: Dictionary in Route.STOPS:
		sites.append(stop.feet)
	for site: Vector3 in sites:
		site.y = 0.0
		# Leave 2 cm under the capsule to avoid counting the floor as a wall.
		query.transform.origin = site + body.position + Vector3.UP * 0.02
		_check(space.intersect_shape(query, 1).is_empty(), "Blocked site %s" % site)
		var floor_ray := PhysicsRayQueryParameters3D.create(
				site + Vector3.UP * 0.1, site - Vector3.UP * 0.1, 1)
		_check(not space.intersect_ray(floor_ray).is_empty(), "Missing ground at %s" % site)
