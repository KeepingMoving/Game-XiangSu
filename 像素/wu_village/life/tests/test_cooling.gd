extends "play_case.gd"

func exercise() -> void:
	await start_life()
	var s=game.sites
	var m=s.market
	var d=game.diary.state
	d.bag.C04=2
	d.prefs.quick="C04"
	await go(Vector3(24.5,0,-12.83))
	tap(KEY_G)
	await ticks(15)
	check(m.data.ice>29,"冰棍三十秒")
	check(m.has_node("HeatHaze"),"实地有热雾")
	if not m.has_node("HeatHaze"):
		game.free()
		finished=true
		return
	var mist=m.get_node("HeatHaze")
	var p: Vector3=mist.sites[0]
	await go(p+Vector3.BACK*1.72)
	key(KEY_SHIFT,true)
	await ticks(17)
	check(mist.clouds[0].visible,"站着不会吹走热雾")
	key(KEY_W,true)
	await ticks(11)
	key(KEY_W,false)
	key(KEY_SHIFT,false)
	await ticks(29)
	check(not mist.clouds[0].visible and m.data.ice>26 and not s.crater.data.cool,"凉风散雾但不能把电池降温")
	await go(mist.sites[1]+Vector3.BACK*1.72)
	key(KEY_SHIFT,true)
	key(KEY_W,true)
	await ticks(11)
	key(KEY_W,false)
	key(KEY_SHIFT,false)
	await ticks(30)
	check(mist.clouds[1].visible,"同一支只能消一处")
	tap(KEY_G)
	key(KEY_SHIFT,true)
	key(KEY_S,true)
	await ticks(7)
	key(KEY_S,false)
	key(KEY_SHIFT,false)
	await ticks(29)
	check(not mist.clouds[1].visible and not d.bag.has("C04"),"新冰棍再消一处")
	d.owned.T02=1
	d.prefs.quick="T02"
	await go(Vector3(29.7,0,8.8))
	tap(KEY_G)
	await ticks(4)
	check(m.data.hat and m.fan.visible and s.skills.data.shade<=0 and m.covers(m.fan.position),"帽子独立于树荫")
	var old: Vector3=m.fan.position
	key(KEY_A,true)
	await ticks(21)
	key(KEY_A,false)
	await ticks(4)
	check(not m.covers(old) and m.covers(m.fan.position),"移动跟随")
	var before: Vector3=m.fan.position
	tap(KEY_G)
	await ticks(5)
	check(m.fan.position.distance_to(before)>1.7 and not m.covers(before),"可转一格遮光")
	d.owned.T04=1
	d.prefs.quick="T04"
	await go(Vector3(-15.35,0,26.66),0,0.27)
	tap(KEY_G)
	await ticks(9)
	check(m.basket.visible and m.wind_blocked(Vector3(-14.65,0.6,25.45),Vector3(-16,1.21,24.82)),"纸箱挡风")
	check(s.square.data.cat_home=="box","纸箱有猫")
	await target("pack_box")
	await ticks(8)
	check(not m.basket.visible and s.square.data.cat_home=="nest" and not m.wind_blocked(Vector3(-14.65,0.6,25.45),Vector3(-16,1.21,24.82)),"收箱归还猫和风")
	game.free()
	finished=true
