extends SceneTree

const Districts := preload("res://wu_village/first_day/districts/district_world.gd")
const Layout := preload("res://wu_village/first_day/districts/district_layout.gd")

var failures := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main_path: String = ProjectSettings.get_setting_with_override("application/run/main_scene")
	var game = load(main_path).instantiate()
	game.profile_path = ""
	root.add_child(game)
	for i in 8:
		await physics_frame
	var world: Node3D = game.world
	var space := world.get_world_3d().direct_space_state
	var probe := PhysicsShapeQueryParameters3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.70
	probe.shape = capsule
	probe.collision_mask = 1
	var old_cells := _sample(space,probe,null,false)
	game._choose(&"morning")
	for i in 8:
		await physics_frame
	var district := world.find_child("Districts",true,false) as Districts
	_check(district != null,"The public title action mounts the district map")
	if district:
		var no_ticket := _sample(space,probe,district,false)
		var with_ticket := _sample(space,probe,district,true)
		print("DISTRICT SURVEY: old connected=%d m2; free connected=%d m2; ticket connected=%d m2; " % [old_cells,no_ticket,with_ticket],
				"old floor=%.0f m2; whole floor=%.0f m2; works=%.0f m2" %
				[Layout.CORE.get_area(),Layout.CORE.get_area()+Layout.EXTENSION.get_area(),Layout.WORKS.get_area()])
		_check(no_ticket>old_cells and with_ticket>no_ticket,"Each ticket state has distinct connected land")
		_check(with_ticket>20.0*Layout.CORE.get_area(),"Connected ticket land exceeds twenty entire original village floors")
		_check(district.gate_at(district.ticket_at)==&"" and district.gate_at(Vector3(0,0,46.01))==&"market",
				"Ticket counter and crossing are on opposite sides")
		_check(district.gate_at(Vector3(97,0,190))==&"works" and district.gate_at(Vector3(0,0,249))==&"outside",
				"Reserved levee and cut-off after the last field remain distinct")
		for landmark in [^"DyeCounter",^"TeaCounter"]:
			var position: Vector3 = district.get_node(landmark).global_position
			_check(_walkable(space,probe,Vector2(position.x,position.z)),str(landmark)+" can be stood at without clipping its shop")
	game.queue_free()
	for i in 5:
		await physics_frame
	print("DISTRICT AREA: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)


func _sample(space: PhysicsDirectSpaceState3D, probe: PhysicsShapeQueryParameters3D,
		district: Districts, permit: bool) -> int:
	# One square metre per centre. Keep only the component connected to the village entrance.
	var area := district.minimap_bounds() if district else Layout.CORE
	var cells: Dictionary[Vector2i,bool] = {}
	for x in range(int(area.position.x),int(area.end.x)):
		for z in range(int(area.position.y),int(area.end.y)):
			var centre := Vector2(x+0.5,z+0.5)
			if district:
				var status := district.gate_at(Vector3(centre.x,0,centre.y))
				if status != &"" and (not permit or status != &"market"):
					continue
			if _walkable(space,probe,centre):
				cells[Vector2i(x,z)]=true
	var next: Array[Vector2i] = [Vector2i(0,9)]
	cells.erase(next.front())
	var cursor := 0
	while cursor < next.size():
		var current := next[cursor]
		cursor += 1
		for direction: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var adjacent := current+direction
			if cells.erase(adjacent):
				next.append(adjacent)
	return next.size()


func _walkable(space: PhysicsDirectSpaceState3D, probe: PhysicsShapeQueryParameters3D, centre: Vector2) -> bool:
	var at := Vector3(centre.x,0,centre.y)
	probe.transform = Transform3D(Basis.IDENTITY,at+Vector3.UP*0.88)
	if not space.intersect_shape(probe,1).is_empty():
		return false
	var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.22,at-Vector3.UP*0.12,1)
	var hit := space.intersect_ray(ray)
	return not hit.is_empty() and hit.normal.y > 0.9


func _check(value: bool, reason: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL district: ",reason)
