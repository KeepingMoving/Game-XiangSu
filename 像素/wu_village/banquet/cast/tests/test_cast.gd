extends SceneTree

const Supper := preload("../../rules/supper.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene = load("res://wu_village/banquet/cast/cast.tscn")
	if not scene:
		quit(1)
		return
	var cast = scene.instantiate()
	root.add_child(cast)
	var game := Supper.new()
	cast.sync(game,Vector3.ZERO,0.0,0.1)
	var count: int = cast.find_children("*","MeshInstance3D",true,false).size()
	var ok: bool = count > 15
	ok = ok and cast.lift.position == Supper.LIFT and cast.cook.position == Supper.COOK
	ok = ok and cast.uncle.position == Supper.UNCLE and cast.visitor.position == Supper.GUEST
	ok = ok and cast.cat.position.distance_to(Supper.CAT) < 0.8
	ok = ok and cast.cook.basis.z.z < -0.9
	ok = ok and cast.uncle.basis.z.z < -0.6
	ok = ok and cast.visitor.basis.z.x < -0.8 and cast.visitor.basis.z.z < 0.0
	# Keep thighs on the shelf and dangling shoes past its eastern edge.
	for side in ["LeftHip","RightHip"]:
		var hip: Node3D = cast.visitor.rig.get_node(side)
		var knee: Node3D = hip.get_node("Knee")
		var shoe: Node3D = knee.get_node("Shoe")
		ok = ok and is_equal_approx(hip.global_position.y,knee.global_position.y)
		ok = ok and absf(hip.global_position.y - Supper.GUEST.y - 0.11) < 0.02
		ok = ok and shoe.global_position.x > Supper.GUEST.x + 0.29
		ok = ok and shoe.global_position.y < Supper.GUEST.y - 0.08
	cast.sync(game,Supper.LIFT,0.0,0.02)
	ok = ok and cast.lift.platform.get_child(0).material_override != null
	cast.sync(game,game.bowls[0] - Vector3.UP * 1.42,0.0,0.02)
	ok = ok and cast.bowls[0].rim.material_override.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA
	game.ball = Vector3(-25,3.2,33)
	game.mode = "cat"
	game.wide = true
	game.leaf = Vector3(-24,0,31)
	game.pause_left = 18
	game.served[1] = true
	cast.react({"type":"bounce","where":game.leaf})
	for i in 20:
		cast.sync(game,Vector3.ZERO,3.55,1.0/60.0)
	ok = ok and cast.cat.to_global(cast.cat.MOUTH).is_equal_approx(game.ball)
	ok = ok and cast.leaf.position == game.leaf and cast.bowls[1].food.visible
	ok = ok and is_equal_approx(cast.lift.top(),3.55)
	for i in 3:
		ok = ok and cast.bowls[i].position == game.bowls[i] and cast.bowls[i].hoop.visible
		ok = ok and is_equal_approx(cast.bowls[i].rim.scale.x,game.radius(i))
	ok = ok and cast.lift.platform.get_child(0).material_override == null
	ok = ok and cast.bowls[0].rim.material_override.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
	ok = ok and count == cast.find_children("*","MeshInstance3D",true,false).size()
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	var here := Supper.LIFT + Vector3(2.6,0,0)
	camera.position = here + Vector3(-6,3,0)
	camera.look_at(here + Vector3.UP)
	cast.sync(game,here,0,0.02)
	ok = ok and cast.lift.platform.get_child(0).material_override != null
	camera.position = here + Vector3(5,3,0)
	camera.look_at(here + Vector3.UP)
	cast.sync(game,here,0,0.02)
	ok = ok and cast.lift.platform.get_child(0).material_override == null
	var toward: Vector3 = camera.global_position-game.ball
	toward.y = 0
	ok = ok and cast.cat.global_basis.z.dot(toward.normalized())>0.99
	ok = ok and cast.cat.to_global(cast.cat.MOUTH).is_equal_approx(game.ball)
	game.mode = "ready"
	cast.sync(game,here,0,0.02)
	ok = ok and cast.cat.position.distance_to(Supper.CAT) < 0.8
	for i in 16:
		cast.sync(game,here,0,0.4)
		ok = ok and cast.cat.position.distance_to(Supper.CAT) < 0.18
		ok = ok and cast.cat.basis.z.dot(Vector3.FORWARD) > 0.9
	here = cast.cat.position - Vector3(0,0,1.10)
	camera.position = here + Vector3(0,2.4,5.0)
	camera.look_at(here + Vector3.UP)
	cast.sync(game,here,0,0.02)
	ok = ok and cast.cat.get_child(0).material_override.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA
	# Pass the sight line just across the seated guest's dangling shoes.
	here = Supper.GUEST + Vector3(-1,-0.81,0)
	camera.position = here + Vector3(4,0.65,0)
	camera.look_at(here + Vector3.UP*0.65)
	cast.sync(game,here,0,0.02)
	ok = ok and cast.visitor.rig.body.material_override.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA
	camera.position = here + Vector3(-4,0.65,0)
	camera.look_at(here + Vector3.UP*0.65)
	cast.sync(game,here,0,0.02)
	ok = ok and cast.visitor.rig.body.material_override.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
	camera.free()
	print("Banquet cast sync: ", ok, ", meshes: ",count)
	cast.free()
	quit(int(not ok))
