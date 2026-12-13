extends "play_case.gd"

func exercise() -> void:
	await start_life()
	var p=game.sites.porch
	for at in [p.RACK,p.SHADOW,p.GUEST,p.BENCH]:
		check(not game.paths.walkable(at),"沿路避开茶几、板凳和搪瓷架 "+str(at))
		var start:Vector3=at+Vector3.UP*1.6
		var hit=game.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(start,at+Vector3.UP*0.14,1))
		check(not hit.is_empty(),"不能穿过茶几、板凳或盆架 "+str(at))
	var g=game.sites.movie.guest
	await go(p.SHADOW+Vector3(0,0,1.8))
	p.data.set_down=true
	p.data.roll=true
	p.data.full=true
	await ticks(188)
	check(p.reflected() and p.available() and g.global_position.distance_to(p.GUEST)<1.3,"等到客人")
	var home=game.sites.home
	game.diary.meet("G11","水母知道了自己的名字")
	game.diary.state.total=18
	game.diary.state.balance=18
	home.reserve("G11")
	home.ring()
	await ticks(218)
	game.guide.strollers()
	check(game.ui.buttons[3].text.contains("吃饭") and not p.available() and g.global_position.distance_to(home.TABLE)<2.0,"晚饭优先，手账写的座位和画面一致")
	game.ui.dismiss()
	home.ring()
	await ticks(81)
	check(g.global_position.distance_to(p.GUEST)<1.3,"收桌又挪回安静角")
	await target("turn_basin",true)
	await ticks(12)
	check(p.held() and not p.reflected(),"移开盆后水月消失")
	var stand: Vector3=game.feet
	await go(Vector3(-20,0,15),PI,0.30)
	mouse(Vector2(456,333),true)
	mouse(Vector2(456,333),false)
	await ticks(7)
	check(p.data.placed.is_finite() and not p.held() and p.data.full,"可在平地放一会，水还在")
	await target("blue_basin")
	check(p.held() and game.item().uid==p.data.uid,"再捡回来不复制")
	await go(stand)
	await target("leave_basin")
	await ticks(155)
	check(p.reflected(),"已经接过的水还能用")
	game.free()
	finished=true
