extends "play_case.gd"

func exercise() -> void:
	await start_life()
	tap(KEY_T)
	tap(KEY_1)
	tap(KEY_TAB)
	var guide=game.guide
	for i in guide.STOPS.size():
		tap(KEY_M)
		if i>=8: tap(KEY_BRACKETRIGHT)
		tap(KEY_1+i%8)
		tap(KEY_3)
		await ticks(12)
		check(game.feet.distance_to(guide.STOPS[i][1])<3.1 and not game.eye.in_wall and not game.ui.opened(),"快行落脚 "+str(i))
		for r in game.people.all.values():
			check(r.p.distance_to(game.feet)>=0.68,"落脚不和乡亲重叠 "+str(i)+" "+str(r.id))
		if i==3: check(game.focus.nearby.has("shop"),"下车就能看价签")
		if i==4: check(game.focus.nearby.has("rod"),"到达鱼塘看得见钓具")
		if i==2: check(game.focus.nearby.has("supper"),"小院可留座")
		if i==1: check(game.focus.nearby.has("tray"),"可试吃")
	var elder=game.people.all[1]
	await go(Vector3(6,0,6.1))
	key(KEY_W,true)
	var min_dist:=10.0
	for i in 31:
		await ticks(1)
		min_dist=minf(min_dist,elder.p.distance_to(game.feet))
	key(KEY_W,false)
	check(min_dist>=0.67,"不能直接穿过读报的大爷 "+str(min_dist))
	key(KEY_D,true)
	await ticks(14)
	key(KEY_D,false)
	key(KEY_W,true)
	await ticks(24)
	key(KEY_W,false)
	check(game.feet.z<3.7,"从身旁通过")
	game.free()
	finished=true
