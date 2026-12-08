extends SceneTree

const Art = preload("res://wu_village/art_review/street_actor_visual.gd")
const Person = preload("res://wu_village/world/villager_model.gd")
const Dog = preload("res://wu_village/world/friendly_dog.gd")

var failures := 0
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _check_rig(parts: Array[Node3D], actor: Node3D, paths: Array[String]) -> bool:
	_check(parts.size() == paths.size(), "%s part count" % actor.name)
	if parts.size() != paths.size():
		return false
	var valid := true
	for i in paths.size():
		var expected := actor.get_node_or_null(paths[i])
		var matches := expected is MeshInstance3D and expected == parts[i]
		_check(matches, "%s maps controller slot %d to %s" % [actor.name, i, paths[i]])
		valid = valid and matches
	for node in actor.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		var material := part.get_active_material(0) as BaseMaterial3D
		_check(part.mesh.get_surface_count() == 1 and material and material.vertex_color_use_as_albedo,
			"%s renders its single vertex palette" % node.name)
		var colors: PackedColorArray = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		_check(not colors.is_empty() and colors[0] != Color.WHITE, "%s stores its authored colors" % node.name)
	return valid


func _player() -> void:
	var person := Person.new()
	root.add_child(person)
	var parts := Art.build_player(person)
	var actor := person.get_child(0).get_node_or_null("char_tourist") as Node3D
	_check(actor != null, "imported tourist preserves its Blender rig root")
	if actor and _check_rig(parts, actor, ["ArmLeft", "LegLeft", "ArmRight", "LegRight",
			"ArmRight/CaneSocket", "ArmLeft/WaterBottle", "ArmLeft/EnergyCan"]):
		person.bind_player_rig(parts)
		_check(not parts[4].visible and not parts[5].visible and not parts[6].visible, "empty hands on spawn")
		var at_rest := parts[4].global_position
		person.carried.show()
		person.animate(0.12, 4.0)
		_check(parts[4].is_visible_in_tree() and at_rest.distance_to(parts[4].global_position) > 0.1,
			"walking with cane lifts its right-hand attachment")
		_check(parts[1].rotation.x * parts[3].rotation.x < 0, "walking poses opposing legs")
		person.play_drink(false)
		person.animate(0.25, 0.0)
		_check(parts[5].visible and not parts[6].visible and parts[0].rotation.x > 1.0,
			"water follows the raised left hand")
		person.play_drink(true)
		_check(not parts[5].visible and parts[6].visible, "energy can replaces the water bottle")
		person.animate(0.8, 0.0)
		_check(not parts[6].visible and not parts[5].visible, "drink props clear after the animation")
		person.animate(0.05, 4.0, true)
		_check(parts[1].rotation.x > 0 and parts[3].rotation.x < 0, "jump bends both leg pivots")
	person.free()


func _dog() -> void:
	var dog := Dog.new()
	root.add_child(dog)
	var parts := Art.build_dog(dog)
	var actor := dog.get_child(0).get_node_or_null("char_dahuang") as Node3D
	_check(actor != null, "imported Dahuang preserves its Blender rig root")
	if actor and _check_rig(parts, actor, ["Head", "Tail"]):
		dog.bind_rig(parts)
		dog.reset_pose(0.0)
		dog.feed(Vector3.RIGHT * 3.0)
		dog.tick(0.1)
		_check(parts[0].rotation.x > 0.05, "feeding pitches the actual head")
		_check(absf(parts[1].rotation.y) > 0.3, "feeding wags the actual tail")
		_check(dog.rotation.y < -0.1, "feeding turns toward the player")
		dog.reset_pose(0.4)
		_check(is_equal_approx(dog.rotation.y, 0.4) and parts[0].rotation.is_zero_approx(), "reset restores pose")
	dog.free()


func _run() -> void:
	_player()
	_dog()
	var portrait := load("res://wu_village/art_review/ui/player_portrait.png") as Texture2D
	_check(portrait and portrait.get_size() == Vector2(96, 96), "HUD model portrait is available")
	print("STREET_ACTORS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
