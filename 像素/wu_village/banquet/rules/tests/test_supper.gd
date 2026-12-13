extends SceneTree
## GDD v5 pp. 5–9, 59. Only player actions can create a serving.
const HOME := Vector3(21.5,0,-6)
const PORCH := Vector3(-21.9,0,36.4)
const FIELD := Vector3(-18,0,35.6)
const ARC := Vector3(-28,1.42,30.4)
const POND_AIM := Vector3(-23.0,1.42,44.18)
const RULES := "res://wu_village/banquet/rules/supper.gd"
const MID := Vector3(-23,0,33)
var errors := 0
var game

func _check(ok: bool, what: String) -> void:
	if not ok:
		push_error(what)
		errors += 1


func _initialize() -> void:
	if not ResourceLoader.exists(RULES):
		print("FAIL no courtyard rules")
		quit(1)
		return
	_service()
	_leaf()
	_pond()
	_limits()
	_history_and_cap()
	_flight_clock()
	_village()
	print("PASS banquet: three routes, pond, cat, replay and 120 Hz parity" if not errors else "Errors: %d" % errors)
	quit(int(errors != 0))


func _reset() -> void:
	game = load(RULES).new()


func _finish() -> Dictionary:
	for i in 480:
		var event: Dictionary = game.tick(game.STEP)
		if game.mode == "ready":
			return event
	_check(false,"Missed ground plane")
	return {}


func _shoot(aim: Vector3, from := HOME, lifted := false) -> Dictionary:
	var prediction: Dictionary = game.preview(from,aim,lifted)
	_check(game.launch(from,aim,lifted), "Fresh launch refused")
	var result := _finish()
	_check(prediction.hit == result.index, "Preview mismatch, actual " + str(result))
	_check(prediction.path[-1].distance_to(result.where) < 0.0002, "Moving target mismatch")
	return result


func _service() -> void:
	_reset()
	_check(not game.next_pot() and not game.buy_ring(), "Must play before buying or restarting")
	_check(game.origin(HOME,false) == Vector3(21.5,2.14,-6), "Hand height")
	_check(game.origin(game.LIFT,true).is_equal_approx(Vector3(6,5.69,4)), "Steel height")
	var low := _shoot(game.bowls[0])
	_check(low.type == "serve" and low.gain == 2, "Low score")
	_check(low.where.distance_to(game.bowls[0]) < 0.001, "Missed centre")
	_check(game.launch(PORCH,ARC,false), "First cat pass")
	game.tick(0.4)
	_check(game.catch_cat() and not game.catch_cat(), "Catch exactly once")
	var caught: Vector3 = game.ball
	game.tick(4.0)
	_check(game.ball == caught and game.origin(PORCH,false) == caught, "Cat must hold")
	_check(game.preview(PORCH,game.bowls[1],false).hit == 1, "Reach roof")
	game.launch(PORCH,game.bowls[1],false)
	_check(not game.catch_cat(), "Illegal second relay")
	_check(_finish().index == 1 and game.throws == 2, "Cat rethrow must not count")
	game.hold_whale()
	_check(_shoot(game.bowls[2],game.LIFT,true).index == 2, "Lift to whale")
	_check(game.complete and game.points == 12 and game.earned == 12, "GDD 3-hit route")
	_check(game.methods[0] != game.methods[1] and game.methods[2] != game.methods[1], "Different techniques")
	var leaf: Vector3 = game.leaf
	var low_pos: Vector3 = game.bowls[0]
	var radius: float = game.radius(1)
	_check(game.next_pot() and game.pot == 2 and game.throws == 0, "Second pot")
	_check(game.bowls[0] != low_pos and game.leaf != leaf and not game.served.has(true), "Old layout survived")
	_check(game.buy_ring() and game.points == 10 and not game.buy_ring(), "Ring cost/uniqueness")
	_check(is_equal_approx(game.radius(1),radius+0.32), "Wide mouth bonus")


func _leaf() -> void:
	_reset()
	_check(game.leaf == MID, "Default leaf midpoint")
	var direct: Dictionary = game.preview(PORCH,game.bowls[1],false)
	_check(direct.hit == -1, "Roof from ground")
	var arc: Dictionary = game.preview(FIELD,MID,false)
	_check(arc.bounce > 0 and arc.path[arc.bounce].y == 0, "No projected bounce")
	_check(not game.bounced and not game.throws, "Prediction wrote state")
	_check(_shoot(MID,FIELD).index == 1 and game.points == 3, "First-try leaf to roof")
	_check(_shoot(MID,FIELD).index == -1 and game.points == 3, "Duplicate roof")
	_reset()
	game.move_leaf(MID)
	game.launch(FIELD,MID,false)
	# Wait until the bounce has enough height to relay onto the eaves.
	game.tick(1.55)
	_check(game.bounced and game.catch_cat(), "Rescue a bounce")
	_check(_shoot(game.bowls[1],PORCH).index == 1 and game.points == 4, "Bounce before cat bonus")
	_check(_shoot(game.bowls[0]).index == 0, "Ground after cat")
	game.hold_whale()
	_shoot(game.bowls[2],game.LIFT,true)
	_check(game.earned == 13, "Maximum creative score")
	_check(not game.launch(FIELD,MID,false), "Cannot gain points after completion")
	_check(game.buy_ring() and game.next_pot() and game.wide, "Ring across pots")


func _pond() -> void:
	_reset()
	var aimed := POND_AIM
	_check(_shoot(aimed,PORCH).type == "pond" and game.points == 1, "Splash")
	_check(game.pause_left > 17.99, "Whale should wait 18 s")
	var pos: Vector3 = game.bowls[2]
	game.tick(17.0)
	_check(pos == game.bowls[2], "Whale drifted during pause")
	game.tick(1.3)
	_check(pos != game.bowls[2], "Whale never resumed")
	_check(_shoot(aimed,PORCH).gain == 0 and game.points == 1, "One pond point only")
	game.hold_whale()
	_check(game.points == 1, "Calling the whale has no cost")
	_check(_shoot(game.bowls[0]).index == 0, "Low before cat")
	game.launch(PORCH,ARC,false)
	game.tick(0.36)
	game.catch_cat()
	_check(_shoot(game.bowls[1],PORCH).index == 1, "Cat to roof")
	_check(_shoot(game.bowls[2],game.LIFT,true).index == 2 and game.earned == 12, "No perfect bonus with splash")


func _limits() -> void:
	_reset()
	_check(game.move_leaf(Vector3(112,0,-112)), "Map corner")
	_check(not game.move_leaf(Vector3(112.1,0,1)) and not game.move_leaf(Vector3.INF), "Off map")
	_check(not game.catch_cat() and not game.launch(HOME,Vector3.INF,false), "Illegal action")
	game.move_leaf(Vector3(-39,0,32))
	var target := Vector3(17,1.42,-13)
	game.launch(PORCH,ARC,false)
	_check(not game.move_leaf(MID) and not game.launch(HOME,target,false), "Flight must be exclusive")
	game.tick(0.05)
	game.catch_cat()
	_check(game.preview(PORCH,game.bowls[1],false).hit == -1, "Early cat should fall short")
	game.recall()
	_check(game.mode == "ready" and not game.cat_used and not game.bounced and game.throws == 1, "Recall")
	_shoot(game.bowls[0])
	game.launch(HOME,target,false)
	game.tick(0.9)
	game.recall()
	_check(game.served[0] and game.points == 2 and game.throws == 3, "Recall altered score")
	game.launch(HOME,target,false)
	game.tick(0.3)
	game.catch_cat()
	_check(_shoot(game.bowls[0]).index == -1, "Already served")
	_reset()
	game.launch(HOME,target,false)
	game.tick(0.3)
	game.catch_cat()
	_check(_shoot(game.bowls[0]).index == 0, "Cat to low bowl")


func _flight_clock() -> void:
	for frame in [1.0/30, 1.0/60, 1.0/144]:
		_reset()
		var prediction: Dictionary = game.preview(game.LIFT,game.bowls[2],true)
		game.launch(game.LIFT,game.bowls[2],true)
		var result := {}
		for i in 500:
			result = game.tick(frame)
			if game.mode == "ready": break
		_check(result.index == prediction.hit and result.where.distance_to(prediction.path[-1]) < 0.001, "Moving prediction")


func _history_and_cap() -> void:
	_reset()
	_shoot(POND_AIM,PORCH)
	var saved: PackedVector3Array = game.last_path.duplicate()
	game.launch(HOME,game.bowls[0],false)
	_check(saved.size()>10 and game.last_path == saved, "New flight damaged the previous trace")
	_finish()
	game.move_leaf(MID)
	game.launch(FIELD,MID,false)
	game.tick(1.55)
	game.catch_cat()
	_check(_shoot(game.bowls[1],PORCH).gain == 4 and not game.cat_used, "Cat unavailable after scoring")
	_shoot(game.bowls[2],game.LIFT,true)
	_check(game.earned == 13 and game.bonuses == {"投塘":1,"先弹再接":1,"三种手法":2}, "Creative + pond cap")


func _village() -> void:
	_reset()
	_check(game.bowls[0] == Vector3(23,1.42,-12) and game.bowls[1] == Vector3(-28,4.93,30.4), "Initial addresses")
	_check(game.bowls[2] == Vector3(2.5,5.55,-0.5), "Whale over the square")
	_check(game.POND.has_point(Vector2(-23.2,45.55)), "Pond marker")
	_check(game.preview(HOME,game.bowls[1],false).hit < 0, "Do not throw across the village")
	game.water_check = func(_p): return false
	_check(_shoot(POND_AIM,PORCH).type == "miss", "Dry pier must override fallback")
	game.water_check = func(p): return p.distance_to(Vector3(-23.2,0,45.55)) < 0.05
	_check(_shoot(POND_AIM,PORCH).type == "pond", "Actual pond overrides fallback")
	_reset()
	for i in 12:
		_check(game.bowls[0].distance_to(Vector3(23,1.42,-12)) <= 1.5, "Cook table moved too far")
		_check(game.bowls[1].x == -28 and absf(game.bowls[1].z-30.4) < 0.551, "Roof left porch")
		_check(_shoot(game.bowls[0]).index == 0, "Serve at cook")
		var midpoint: Vector3 = (FIELD + game.bowls[1]) * 0.5
		midpoint.y = 0
		game.move_leaf(midpoint)
		_check(_shoot(midpoint,FIELD).index == 1, "Serve on eaves")
		game.hold_whale()
		_check(_shoot(game.bowls[2],game.LIFT,true).index == 2, "Serve above square")
		_check(game.earned == 12 and game.next_pot(), "Serve all three while travelling")
