extends "play_case.gd"

func exercise() -> void:
	var path := "user://wait_soup_"+str(Time.get_ticks_usec())
	await start_life(path)
	var s = game.sites.soup
	await go(Vector3(33,0,-9.7))
	s.watching = 37.95
	await ticks(9)
	check(not s.line.data.sent and not game.diary.state.news.is_empty() and "转寄" not in game.diary.state.news[0].line,"No premature transfer story")
	await go(Vector3(32.6,0,-7.5))
	await target("bag_leaf")
	await go(s.customer("cloud")+Vector3.BACK*1.1)
	await target("guest_cloud")
	check(s.line.data.left=="cloud","Leaf accepted early")
	await go(Vector3(33,0,-10))
	await target("seat1")
	await go(Vector3(33.64,0,-11.3))
	await target("seat2")
	await go(Vector3(33,0,-9.7))
	for i in 1000:
		await ticks(1)
		if s.data.stage=="across" and game.people.all[4].p.x>31.5: break
	check(s.data.stage=="across","Really carrying")
	await go(Vector3(36,0,-12))
	await ticks(5)
	check(s.data.stage=="return" and not s.line.data.soup,"Actor entering lane interrupts walk")
	await go(Vector3(33,0,-9.7))
	for i in 620:
		await ticks(1)
		if s.data.stage=="across" and game.people.all[4].p.x>31.6: break
	check(s.data.stage=="across","Retries")
	game.jump_time()
	check(s.data.stage=="return" and not s.line.data.soup and s.line.data.left=="cloud","No skipped delivery")
	await go(Vector3(0,0,4))
	var old: float = s.line.data.wait
	await ticks(60)
	check(is_equal_approx(old,float(s.line.data.wait)),"Freeze while outside area")
	game.free()
	await ticks(5)
	await start_life(path)
	s=game.sites.soup
	check(s.line.data.left=="cloud" and not s.line.data.soup,"Restart preserves bag")
	await go(Vector3(33,0,-9.7))
	await ticks(990)
	check(s.line.data.soup and s.line.data.left=="cloud","Retry after load")
	game.free()
	finished = true
