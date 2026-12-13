extends "play_case.gd"
func exercise() -> void:
	await start_life()
	var k=game.sites.delivery
	for i in 4: game.sites.home.sleep()
	var l=game.sites.lesson
	await go(Vector3(24.63,0,-3.97))
	await ticks(290)
	await target("teach")
	await ticks(253)
	check(l.data.ways.is_empty() and l.data.last=="落地","徒手往高处够不到")
	tap(KEY_Q)
	var pt:=point(Vector3(27,0.15,-8))
	mouse(pt,true)
	mouse(pt,false)
	await ticks(14)
	check(k.data.leaf.distance_to(Vector3(27,0.15,-8))<0.11,"真的挪了荷叶")
	await target("teach")
	await ticks(392)
	check(l.data.ways.is_empty() and l.data.last=="落地","摆到右边也会弹偏，不能硬算成功")
	var snap:int=game.diary.state.total
	var seen:=false
	await go(k.SERVE)
	var nearest:=INF
	var before:Vector3=l.guest.position
	var walked:=0.0
	for step in 290:
		game.diary.advance(0.48)
		game.people.step(0.48,game.feet)
		for i in 6:
			l.tick(0.08)
			walked+=before.distance_to(l.guest.position)
			before=l.guest.position
			for n in game.people.all: nearest=minf(nearest,before.distance_to(game.people.all[n].p))
			if before.distance_to(l.MEET)>4.0: seen=true
	check(seen and walked>16,"不教他也会自己散步 "+str(walked))
	check(nearest>0.80,"路上也不跟村民站到一起 "+str(nearest))
	check(snap==game.diary.state.total and game.diary.state.world.stories.is_empty(),"错过无人授课不补发奖励")
	print("Walk ",walked," closest ",nearest)
	game.free()
	finished=true
