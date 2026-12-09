extends SceneTree

const RiverScene := preload("res://wu_village/first_day/fishing/fishing.tscn")
const Fishing := preload("res://wu_village/first_day/fishing/fishing.gd")
const STEP := 1.0 / 60.0
var errors: Array[String] = []
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		errors.append(message)
		push_error(message)


func _river() -> Fishing:
	var river := RiverScene.instantiate() as Fishing
	root.add_child(river)
	return river


func _spot(river: Fishing, path: NodePath) -> Vector3:
	return (river.get_node(path) as Node3D).global_position


func _cast(river: Fishing, site: NodePath) -> Vector3:
	var ask := _spot(river, ^"BorrowRod")
	var at := _spot(river, site)
	if river.stage == Fishing.Stage.OFFER:
		_check(not river.primary_hint(ask).is_empty(), "Borrow the rod on the bank")
		river.primary(ask)
	river.tick_activity(STEP, 540, at)
	_check(river.get_node("CastMark").visible, "Site shows a neutral target")
	river.primary(at)
	river.tick_activity(0.28, 540, at)
	_check(river.get_node("RodAndLine/Float").position.y > 0.9, "Float flies through the air")
	river.primary(at)
	_check(river.stage == Fishing.Stage.CAST, "A second tap cannot bypass waiting")
	river.tick_activity(3.0, 540, at)
	_check(river.is_reeling(), "A bite starts tracking on its own")
	return at


func _hidden(river: Fishing, at: Vector3) -> bool:
	var public_words := river.primary_hint(at) + river.secondary_hint(at)
	if not river.is_finished() or river.is_angling():
		public_words += river.objective()
	if not river.is_finished():
		public_words += river.result_text()
	return river.catch_kind == Fishing.Catch.NONE and not river.get_node("Sandal").visible \
			and not river.get_node("ShadowRay").visible and not river.get_node("Moon").visible \
			and not public_words.contains("鞋") and not public_words.contains("鳐")


func _land(river: Fishing, at: Vector3) -> void:
	var hidden_before_landing := true
	for frame in 1200:
		if not river.is_reeling():
			break
		var gauge := river.reel_state()
		hidden_before_landing = hidden_before_landing and _hidden(river, at)
		river.set_hook_held(float(gauge.hook) < float(gauge.center))
		river.tick_activity(STEP, 541, at)
	_check(hidden_before_landing, "No model, hint or record exposes the catch during the fight")
	_check(river.stage == Fishing.Stage.LANDED and not river.is_reeling(), "Following the band lands the catch")
	river.tick_activity(0.8, 541, at)


func _run() -> void:
	var exploration := Camera3D.new()
	root.add_child(exploration)
	exploration.make_current()
	var river := _river()
	var at := _cast(river, ^"ShallowCast")
	_check(root.get_camera_3d() == river.get_node("AnglingCamera"), "Working the rod frames the river")
	var initial := river.reel_state()
	river.set_hook_held(true)
	for frame in 14:
		river.tick_activity(STEP, 540, at)
	_check(float(river.reel_state().hook) > float(initial.hook), "Holding raises the hook")
	_check(float(river.reel_state().progress) > float(initial.progress), "Tracking builds progress")
	river.set_hook_held(false)
	for frame in 80:
		river.tick_activity(STEP, 540, at)
	var low := river.reel_state()
	_check(float(low.hook) < float(initial.hook) and not low.in_band, "Release lowers the hook below the band")
	river.tick_activity(0.2, 540, at)
	_check(float(river.reel_state().progress) < float(low.progress), "Losing the band costs progress")
	for frame in 500:
		if not river.is_reeling():
			break
		river.tick_activity(STEP, 540, at)
	_check(river.stage == Fishing.Stage.AIM and _hidden(river, at), "Escape leaves an unknown catch and a reusable rod")
	at = _cast(river, ^"ShallowCast")
	_land(river, at)
	river.secondary(at)
	river.tick_activity(1.5, 542, at)
	_check(river.is_finished() and river.player_finished and river.result_text().contains("放"), "The player may immediately release a catch")
	_check(root.get_camera_3d() == exploration, "The exploration camera is restored")
	var record := river.result_text()
	river.primary(at)
	river.secondary(at)
	_check(river.result_text() == record, "Revisiting cannot duplicate the result")
	river.free()

	var seen := {}
	for roll in 24:
		river = _river()
		river.catch_rng.seed = roll + 11
		at = _cast(river, ^"MoonCast")
		_land(river, at)
		var kind := river.catch_kind
		seen[kind] = roll + 11
		_check(river.get_node("ShadowRay").visible == (kind == Fishing.Catch.RAY) and
				river.get_node("Sandal").visible == (kind == Fishing.Catch.SANDAL), "Exactly the landed model appears")
		river.primary(at)
		river.tick_activity(1.5, 542, at)
		if kind == Fishing.Catch.SANDAL:
			_check(river.get_node("ShoeRock/DryingSandal1").position.length() < 0.25,
					"The recovered shoe remains on its drying stone")
			_test_repeat(river, at)
		else:
			_check(not river.get_node("ShadowRay").visible, "The examined ray swims back")
			var gear := _spot(river, ^"BorrowRod")
			river.tick_activity(STEP, 660, gear)
			river.secondary(gear)
			_check(not river.is_angling() and river.secondary_hint(gear).is_empty(), "A new loan cannot start at closing time")
		river.free()
		if seen.size() == 2:
			break
	_check(seen.has(Fishing.Catch.RAY) and seen.has(Fishing.Catch.SANDAL), "The same spot can yield both results")
	if seen.size() == 2:
		_test_bank_visit(seen)

	for exit_route in [&"walk", &"return", &"cutoff"]:
		river = _river()
		at = _cast(river, ^"MoonCast")
		river.tick_activity(STEP, 659, at)
		_check(river.is_reeling(), "The loan is still valid at 10:59")
		match exit_route:
			&"walk": river.tick_activity(STEP, 659, at + Vector3(20, 0, 0))
			&"return":
				var gear := _spot(river, ^"BorrowRod")
				_check(river.secondary_hint(gear).contains("还"), "The angler accepts the loan back")
				river.secondary(gear)
			&"cutoff": river.tick_activity(STEP, 660, at)
		_check(river.is_finished() and not river.player_finished and _hidden(river, at)
				and river.reel_state().is_empty(), "Interrupted underwater catches remain unidentified")
		river.free()
	river = _river()
	var far := _spot(river, ^"BorrowRod") + Vector3(20, 0, 0)
	river.primary(far)
	_check(river.stage == Fishing.Stage.OFFER, "A remote tap cannot borrow a rod")
	river.tick_activity(STEP, 660, far)
	river.tick_activity(2.0, 720, far)
	_check(not river.player_finished and river.result_text().contains("建国") and river.has_node("ShoeRock/DryingSandal1"),
			"Unattended, Jianguo lands his own shoe and retires for lunch")
	river.free()
	river = _river()
	var borrow := _spot(river, ^"BorrowRod")
	_check(river.secondary_hint(borrow).contains("今早不钓"), "The opt-out explains that fishing ends for the morning")
	river.secondary(borrow)
	_check(river.is_finished() and not river.player_finished and river.secondary_hint(borrow).is_empty(),
			"Declining leaves Jianguo in charge and closes the loan")
	river.free()
	exploration.free()
	if errors.is_empty():
		print("PASS river fishing: %d checks" % checks)
	quit(0 if errors.is_empty() else 1)


func _test_bank_visit(seeds: Dictionary) -> void:
	var river := _river()
	var borrow := _spot(river, ^"BorrowRod")
	var stone := _spot(river, ^"ShoeRock")
	var heard: Array[String] = []
	river.feedback.connect(func(line: String) -> void: heard.append(line))
	river.catch_rng.seed = seeds[Fishing.Catch.RAY]
	var at := _cast(river, ^"MoonCast")
	_land(river, at)
	river.secondary(at)
	var first := river.result_text()
	_check(first.contains("影鳐"), "First entry records the released ray")
	for count in [1, 2]:
		river.secondary(borrow)
		river.catch_rng.seed = seeds[Fishing.Catch.SANDAL]
		at = _cast(river, ^"MoonCast")
		_land(river, at)
		river.primary(at)
		river.primary(stone)
		var report := heard.back() as String
		_check(report.contains("%d 只旧拖鞋" % count) and not report.contains("影鳐")
				and river.get_node("ShoeRock").get_child_count() == count and river.result_text() == first,
				"On-site inspection reports current drying shoes while the guide preserves the first ray")
	river.secondary(borrow)
	river.catch_rng.seed = seeds[Fishing.Catch.RAY]
	at = _cast(river, ^"ShallowCast")
	_land(river, at)
	river.secondary(at)
	river.primary(stone)
	_check(heard.back().contains("2 只旧拖鞋") and heard.back().contains("影鳐") and river.result_text() == first,
			"Returning after a later ray describes both the prior drying shoes and the most recent catch")
	river.free()


func _test_repeat(river: Fishing, at: Vector3) -> void:
	var first := river.result_text()
	var gear := _spot(river, ^"BorrowRod")
	var shoe := river.get_node("ShoeRock/DryingSandal1")
	_check(river.secondary_hint(gear).contains("再借"), "Before closing a finished player may borrow again")
	river.secondary(gear)
	_check(river.is_angling() and river.is_finished() and river.result_text() == first,
			"Reopening the loan preserves the original task completion")
	at = _cast(river, ^"MoonCast")
	for frame in 600:
		if not river.is_reeling():
			break
		river.tick_activity(STEP, 545, at)
	_check(river.stage == Fishing.Stage.AIM and _hidden(river, at) and river.result_text() == first,
			"A later escape neither reveals the new catch nor erases the first result")
	at = _cast(river, ^"ShallowCast")
	_land(river, at)
	river.secondary(at)
	river.tick_activity(1.1, 560, at)
	_check(river.is_finished() and river.result_text() == first and river.get_node("ShoeRock").get_child_count() == 1
			and river.get_node("ShoeRock/DryingSandal1") == shoe,
			"Releasing a subsequent catch preserves the original rock and permanent guide entry")
	river.secondary(gear)
	at = _cast(river, ^"MoonCast")
	river.secondary(gear)
	_check(not river.is_angling() and river.result_text() == first and river.secondary_hint(gear).is_empty(),
			"Giving up the loan ends repeat fishing without taking away the successful first catch")
