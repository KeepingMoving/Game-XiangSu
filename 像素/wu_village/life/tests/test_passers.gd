extends "play_case.gd"
## 旅行本能追踪三位散客，每位都有自己的路。时间、暂停和读档都不能把人重置。
func exercise() -> void:
	var slot := "user://p1_roam_"+str(Time.get_ticks_usec())
	await start_life(slot)
	var seats=game.sites.home.seats
	var ids: Array=seats.MEETING.keys()
	var step := {}
	for id in ids: step[id]=seats.guest[id].position
	tap(KEY_TAB)
	tap(KEY_8)
	check(game.ui.page=="strollers","旅行本里能看到散客今天去哪儿")
	if game.ui.page!="strollers":
		game.free()
		finished=true
		return
	tap(KEY_1)
	await ticks(18)
	check(game.hud.guide_point.distance_to(seats.guest[ids[0]].position)<0.85,"跟着散客走")
	# 低频推进世界，但与正常入口使用同一个道路系统和行走函数。
	var visited := {}
	var minimum := INF
	var peak := 0.0
	for j in 1300:
		game.diary.advance(0.20)
		game.people.step(0.20,game.feet)
		seats.stroll(0.20)
		for id in ids:
			var p: Vector3=seats.guest[id].position
			peak=maxf(peak,p.distance_to(step[id]))
			step[id]=p
			if j%10==0:
				var roads=game.paths
				check(roads.walkable(p),"沿路走 "+id+" "+str(p))
				for r in game.people.all.values():
					minimum=minf(minimum,p.distance_to(r.p))
			var walk: Dictionary=seats.walkers.all[id]
			if walk.path.is_empty(): visited.get_or_add(id,{})[walk.stop]=true
	print("Guest circuit ",visited," min ",minimum," step ",peak)
	for id in ids: check(visited.get(id,{}).size()>=3,"沿路至少停三处 "+id)
	check(minimum>=0.82 and peak<0.67,"不和村民相叠，不瞬移")
	check(game.diary.state.receipts.is_empty(),"旁观无奖励")
	game.change_focus(false)
	game.free()
	await ticks(3)
	await start_life(slot)
	seats=game.sites.home.seats
	# 先核对同一帧的位置。之后逐个跑去聊天时，其他客人仍然会走路。
	for id in ids:
		check(seats.guest[id].position.distance_to(step[id])<0.62,"保留散客进度 "+id)
	for id in ids:
		var r: Dictionary=seats.walkers.all[id]
		var here: Vector3=game.paths.near(r.p,[r.p],1.15)
		var diff: Vector3=here-r.p
		await go(here,atan2(diff.x,diff.z),0.26)
		await target("passing_"+id)
		check(game.ui.page=="stopover" and game.ui.buttons.size()>=3,"面对面有三组话 "+id)
		tap(KEY_2)
		tap(KEY_ESCAPE)
		check(game.diary.state.people.has(id),"实际见过 "+id)
	game.free()
	finished=true
