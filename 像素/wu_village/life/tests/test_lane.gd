extends "play_case.gd"
func exercise()->void:
	await start_life()
	var m=game.sites.market
	m.data.vehicle=Vector3(62,0,58)
	await go(Vector3(62.1,0,59.47))
	await target("trike")
	game.eye.yaw=PI/2
	key(KEY_W,true)
	await ticks(48)
	key(KEY_W,false)
	await ticks(20)
	check(game.feet.x>60.5 and game.feet.y> -0.1,"坑口留车身长度，不能冲下去 "+str(game.feet))
	tap(KEY_E)
	await ticks(4)
	check(not game.controls.driving and game.paths.walkable(game.feet),"坑沿停稳可安全下车")
	m.data.vehicle=m.GARAGE
	await go(m.GARAGE+Vector3.BACK*1.53)
	await target("trike")
	game.sites.market.data.vehicle=game.feet
	await ticks(3)
	var start:Vector3=game.feet
	game.diary.state.prefs.survey=true
	tap(KEY_M)
	tap(KEY_2)
	tap(KEY_3)
	tap(KEY_ESCAPE)
	game.ui.dismiss()
	await ticks(4)
	check(game.controls.driving and game.feet.distance_to(start)<0.10,"开车不开传送")
	tap(KEY_E)
	await ticks(3)
	await go(m.GARAGE+Vector3.BACK*1.42)
	await target("trike")
	var h=game.sites.home
	await ticks(3)
	var before:int=game.diary.state.day
	tap(KEY_E)
	await ticks(3)
	var speaker:Node3D=h.seats.guest.G17
	var w=h.seats.walkers.all.G17
	w.p=game.paths.near(m.bike.position+Vector3.LEFT*2.23)
	w.path=PackedVector3Array()
	w.left=30.0
	game.diary.meet("G17","老朋友")
	await ticks(9)
	var place:Vector3=m.bike.position
	await go(place+Vector3.BACK*1.43)
	await target("boot")
	if game.ui.buttons.size()>1: tap(KEY_1)
	await ticks(95)
	check(m.boot.aboard("G17"),"空耳在车上")
	for child in speaker.get_children():
		if child is Label3D: check(not child.is_visible_in_tree(),"车上不显示互相遮挡的名字")
	h.sleep()
	await ticks(4)
	check(game.diary.state.day==before+1 and m.boot.aboard("G17"),"换日不会分身")
	game.free()
	finished=true
