extends "play_case.gd"
## Windows 实测在第一次放盆的站位不前进一步，能够得到红绳和小凳的提示。
func exercise()->void:
	await start_life()
	var p=game.sites.porch
	await go(Vector3(-22.97911,0,13.33937),0.0017,0.28)
	p.data.full=true
	p.data.set_down=true
	await ticks(12)
	var spot:Vector3=game.focus.spots.roll_reed.p
	var lower:Vector3=spot
	var knob:Node3D=p.view.blind.get_parent().get_node_or_null("Pull")
	check(knob!=null,"红绳和帘子分件，不应缩成一个点")
	check(game.focus.accessible(game.feet,"roll_reed"),"站在放盆处能直接拉下红绳 "+str(spot))
	if knob:
		var actual:AABB=knob.global_transform*knob.get_aabb()
		check(actual.size.y>=0.52 and actual.size.x>=0.115 and actual.grow(0.012).has_point(spot),"结须垂在视线里 "+str(actual))
		point(spot)
		await ticks(13)
		check(game.focus.target=="roll_reed","对准绳结不抢手")
		tap(KEY_E)
		await ticks(156)
		check(p.reflected() and p.data.roll,"放下帘，等水面恢复")
		spot=game.focus.spots.roll_reed.p
		check(lower.distance_to(spot)>0.21 and knob.scale.is_equal_approx(Vector3.ONE),"拉绳独立升降")
		await target("quiet_seat")
		await ticks(616)
		check(p.data.visited==1 and game.diary.state.total==0,"同一站位认识柳一人")
		tap(KEY_W)
		await ticks(6)
		await target("roll_reed")
		await ticks(44)
		check(not p.data.roll and game.focus.spots.roll_reed.p.is_equal_approx(lower),"收帘后回到同一位置")
	game.free()
	finished=true
