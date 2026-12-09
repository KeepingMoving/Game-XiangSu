extends SceneTree

const PondScene := preload("res://wu_village/first_day/fishing/fishing.tscn")
const Fishing := preload("res://wu_village/first_day/fishing/fishing.gd")
var errors: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
		push_error(message)


func _pond() -> Fishing:
	var pond := PondScene.instantiate() as Fishing
	pond.position = Vector3(-10.4, 0, -26.0)
	root.add_child(pond)
	return pond


func _spot(pond: Fishing, path: NodePath) -> Vector3:
	return (pond.get_node(path) as Node3D).global_position


func _cast(pond: Fishing, site: NodePath) -> Vector3:
	var ask := _spot(pond, ^"BorrowRod")
	var at := _spot(pond, site)
	_check(not pond.primary_hint(ask).is_empty(), "Rod can be borrowed at the near bank")
	pond.primary(ask)
	pond.tick_activity(0.08, 540, at)
	_check(pond.get_node("CastMark").visible, "Moving to a cast site shows that target in the water")
	pond.primary(at)
	pond.tick_activity(0.28, 540, at)
	var flying: Node3D = pond.get_node("RodAndLine/Float")
	_check(flying.position.y > 0.90, "A cast sends the physical float above the water")
	pond.primary(at)
	_check(pond.stage == Fishing.Stage.CAST, "A second press cannot catch something before the float settles")
	pond.tick_activity(2.0, 540, at)
	_check(pond.stage == Fishing.Stage.DRIFT, "The same float settles into a readable drift")
	return at


func _run() -> void:
	var exploration := Camera3D.new()
	root.add_child(exploration)
	exploration.make_current()
	var pond := _pond()
	var shallow := _cast(pond, ^"ShallowCast")
	_check(root.get_camera_3d() == pond.get_node("AnglingCamera"), "Borrowing frames the float and rod hand above the bank")
	var landing := _spot(pond, ^"ReleaseStone")
	_check(not pond.get_node("Sandal").visible, "A shallow cast does not reveal the shoe before testing the float")
	pond.secondary(shallow)
	_check(pond.stage == Fishing.Stage.SNAG and pond.get_node("Sandal").visible,
		"Pulling hard at the first dip catches a sandal against the reeds")
	pond.secondary(shallow)
	pond.primary(shallow)
	_check(pond.stage == Fishing.Stage.SNAG, "Pulling from the reed bed snags it again")
	pond.secondary(shallow)
	pond.tick_activity(0.1, 541, landing)
	pond.primary(landing)
	pond.tick_activity(1.5, 541, landing)
	_check(root.get_camera_3d() == exploration, "After landing the loan returns to the existing exploration camera")
	_check(pond.is_finished() and pond.player_finished and pond.catch_kind == Fishing.Catch.SANDAL,
		"Side-drag and netting on the open stone lands the one shoe")
	_check(pond.get_node("Sandal").position.distance_to(pond.get_node("ShoeRock").position) < 0.25,
		"Recovered shoe stays on the actual drying stone")
	var trace := pond.result_text()
	pond.secondary(shallow)
	pond.primary(landing)
	pond.tick_activity(30.0, 720, landing)
	_check(pond.result_text() == trace and pond.get_node("Jianguo").position.y < 0,
		"Repeat contact keeps the original owner and lunch ends the angler's work")
	pond.free()

	pond = _pond()
	var moon := _cast(pond, ^"MoonCast")
	_check(pond.get_node("ShadowRay").visible, "Moon cast exposes the ray connected to this line")
	pond.primary(moon)
	_check(pond.stage == Fishing.Stage.SNAG, "Hard reeling tightens the tail loop")
	pond.secondary(moon)
	_check(not pond.is_finished(), "Slack from the wrong angle leaves the tail in the loop")
	landing = _spot(pond, ^"ReleaseStone")
	pond.tick_activity(0.1, 542, landing)
	pond.secondary(landing)
	pond.tick_activity(1.6, 542, landing)
	_check(pond.is_finished() and pond.catch_kind == Fishing.Catch.RAY and pond.player_finished,
		"Sidestepping and feeding line frees this ray")
	_check(not pond.get_node("Moon").visible and not pond.get_node("ShadowRay").visible
		and not pond.get_node("Sandal").visible, "The ray leaves once; the moon closes and no shoe spawns")
	pond.free()

	pond = _pond()
	moon = _cast(pond, ^"MoonCast")
	pond.tick_activity(0.1, 659, moon)
	_check(not pond.is_finished(), "Player keeps the rod at 10:59")
	pond.tick_activity(0.1, 660, moon)
	_check(pond.is_finished() and not pond.player_finished and pond.catch_kind == Fishing.Catch.RAY,
		"At 11:00 Jianguo handles the same hooked ray")
	pond.free()

	pond = _pond()
	var absent := _spot(pond, ^"BorrowRod") + Vector3(18, 0, 9)
	pond.primary(absent)
	_check(pond.stage == Fishing.Stage.OFFER, "Walking past the village cannot borrow a remote rod")
	pond.tick_activity(0.5, 660, absent)
	pond.tick_activity(1.5, 661, absent)
	_check(not pond.player_finished and pond.catch_kind == Fishing.Catch.SANDAL
		and pond.get_node("Sandal").visible, "Without a visitor Jianguo retrieves the shallow shoe")
	pond.free()

	pond = _pond()
	shallow = _cast(pond, ^"ShallowCast")
	pond.primary(shallow)
	_check(pond.stage == Fishing.Stage.PROBED and pond.get_node("Sandal").visible,
		"Testing an uncertain nibble first reveals the object without snagging it")
	pond.tick_activity(0.2, 549, absent)
	_check(pond.is_finished() and not pond.player_finished and pond.catch_kind == Fishing.Catch.SANDAL,
		"Leaving midway hands back the same cast")
	pond.free()

	pond = _pond()
	moon = _cast(pond, ^"MoonCast")
	var bucket := pond.to_global(Vector3(-2.32, 0, 1.23))
	_check(pond.secondary_hint(bucket).contains("交还"), "The bait pail offers an explicit handback")
	pond.secondary(bucket)
	_check(not pond.player_finished and pond.catch_kind == Fishing.Catch.RAY,
		"An explicit handback releases the same ray")
	pond.free()
	exploration.free()
	if errors.is_empty():
		print("PASS fishing: cast timing, drift, hook tension, both catches, shoreline position, refusal, departure, cutoff, revisit")
	quit(0 if errors.is_empty() else 1)
