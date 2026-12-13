extends "play_case.gd"
## 把两只来客放进出工队伍。村日照走，村道上有移动的人，也有人站在目的地旁等。
func exercise() -> void:
	await start_life()
	var t=game.sites.tour
	var p=t.station.N09
	var dog=t.station.N03
	var failures_in_route: Array=[]
	var sets:=0
	for trip in 6:
		if trip in [2,4]: game.jump_time()
		await go(dog.DESK+Vector3(-0.57,0,1.23),-0.29,0.38)
		await target("sniff"+str(trip%2))
		await target("sniff"+str(1-trip%2))
		await go(p.TUB+Vector3.BACK*1.31,0,0.35)
		await target("pink_cloth")
		if trip%2==0:
			await go(Vector3(-30,0,41))
		else:
			await go(Vector3(-66.8,0,-35.8))
		var reached:=false
		for step in 1640:
			# 在网格上用十分之一秒步长做整段仿真。角色状态、避让与路径都来自正式村庄。
			game.diary.advance(0.1)
			game.people.step(0.1,game.feet)
			game.sites.pond.dog.step(0.1,game.feet)
			game.sites.home.seats.stroll(0.1)
			t.tick(0.1)
			if not reached and dog.state.job=="wait" and p.state.job=="behind":
				reached=true
				sets+=1
				check(p.state.archive.size()>70 and p.stamp.multimesh.visible_instance_count<=48,"真的走到了后台")
				dog.use("sniff_back",false)
				p.use("pink_return",false)
			if reached and p.state.job=="home" and dog.state.job=="home": break
		if not reached or p.state.job!="home" or dog.state.job!="home":
			for b in [dog,p]:
				var s:Dictionary=b.state
				var next:Vector3=s.road[s.node] if s.node<s.road.size() else Vector3.INF
				failures_in_route.append([trip,s.job,s.at,next,s.destination])
			break
	print("six trips ",sets," delayed ",failures_in_route)
	check(sets==6 and failures_in_route.is_empty(),"上工期间两位都能抵达再回来")
	game.free()
	finished=true
