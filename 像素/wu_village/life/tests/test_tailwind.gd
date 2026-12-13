extends "play_case.gd"
func exercise() -> void:
	var wind=preload("../activities/updraft.gd")
	for hz in [20,60,120]:
		var moving:={"v":0.0,"y":0.0}
		for i in hz*2: wind.integrate(moving,true,1.0/hz)
		check(is_equal_approx(moving.v,5.0) and absf(moving.y-6.875)<0.00005,"实际风场限速 %.1f"%hz)
		wind.integrate(moving,false,0.5)
		check(is_equal_approx(moving.v,-3.0),"离开风场")
	var dir:="user://tailwind_"+str(Time.get_ticks_usec())
	await start_life(dir)
	var m=game.sites.market
	var s=game.sites.soup
	var at:Vector3=m.GARAGE
	await go(at+Vector3.BACK*1.46)
	await target("trike")
	var origin:Vector3=m.bike.position+Vector3(0,0.19,1.97)
	s.data.egg_at=origin
	s.data.egg_t=0
	s.data.egg_day=game.diary.state.day
	tap(KEY_SHIFT)
	await ticks(25)
	check(s.data.egg_at.distance_to(origin)<0.001 and m.data.gust==0,"原车无风")
	game.diary.state.owned.T08=1
	s.data.nest_spot=true
	tap(KEY_SHIFT)
	await ticks(16)
	check(s.data.egg_at.distance_to(origin)<0.001,"铃座有主的蛋不吹起来")
	s.data.nest_spot=false
	await ticks(19)
	check(s.data.egg_at.y>0.34 and s.lineup.egg.global_position.y>0.34,"闲置的蛋被真风托起")
	var remaining:float=m.data.wait
	tap(KEY_SHIFT)
	await ticks(11)
	check(m.data.wait<remaining,"八秒没到，再按无效")
	await ticks(208)
	check(absf(s.data.egg_at.y-0.19)<0.01 and m.data.gust==0,"停风会落下")
	var uid:String="egg:"+str(s.data.egg_day)
	s.lineup.take_egg()
	await ticks(238)
	check(game.item().get("uid")==uid and s.lineup.egg.visible,"是刚才那一个")
	key(KEY_W,true)
	await ticks(11)
	key(KEY_W,false)
	await ticks(9)
	game.change_focus(false)
	game.free()
	await ticks(4)
	await start_life(dir)
	m=game.sites.market
	check(not game.controls.driving and m.bike.position.distance_to(game.feet)>1.04,"车上退出，读回停稳在车旁")
	check(game.item().get("uid")==uid and not game.sites.soup.data.egg_at.is_finite(),"上车的东西仍然有主")
	game.free()
	finished=true
