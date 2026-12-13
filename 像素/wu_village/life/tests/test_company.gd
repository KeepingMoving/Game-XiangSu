extends "play_case.gd"
func exercise() -> void:
	await start_life()
	var game_home=game.sites.home
	var seats=game_home.seats
	var d=game.diary
	for id in ["G21","G24","G01","G02","G05","G06","G11","G13","G20","N05","N06","N07","G04"]:
		if not seats.guest.has(id):
			check(false,"找不到现场来客 "+id)
			continue
		var who=seats.guest[id]
		var p: Vector3=who.global_position
		var in_air: bool=p.y>2.60
		var where: Vector3=Vector3(p.x,0,p.z+1.6) if not in_air else game.sites.parking.ORIGIN
		if id=="G04": where=Vector3(-30,0,47)
		if id=="G01": where=Vector3(5.2,0,6.06)
		if id=="G05": where=Vector3(30.0,0,9.49)
		if id=="G20": where=Vector3(-16.0,0,26.14)
		if id=="G13": where=Vector3(27.88,0,8.97)
		await go(where,PI if id=="G13" else -PI/2 if id=="G04" else 0.0,0.10)
		var ref: String="chat_"+id
		check(game.focus.spots.has(ref),"在原位置可以搭话 "+id)
		if not game.focus.spots.has(ref): continue
		check(not game_home.visit.seen(id),"看见不等于认识 "+id)
		await target(ref)
		check(game.ui.page=="stopover","打开会面卡 "+id)
		tap(KEY_ESCAPE)
		check(not game_home.visit.seen(id),"路过不登记 "+id)
		await target(ref)
		tap(KEY_1)
		check(game.ui.page=="reply" and game_home.visit.seen(id),"对话相识 "+id)
		tap(KEY_2)
		if id=="N05":
			var q=game.sites.soup.lineup
			check(q.d.turns==1 and q.d.heard==1 and not q.d.egg_at.is_finite(),"一次对话只响一声")
			await target(ref)
			tap(KEY_1)
			tap(KEY_2)
			check(q.d.turns==1 and q.d.heard==1 and not q.d.egg_at.is_finite(),"切换对话不绕过铃声间隔")
			await ticks(62)
			await target(ref)
			tap(KEY_1)
			tap(KEY_2)
			check(q.d.turns==2 and q.d.egg_at.is_finite(),"等一秒再拍才生蛋")
	check(d.state.total==0 and d.state.world.stories.is_empty(),"聊一遍不代做八场")
	game.free()
	finished=true
