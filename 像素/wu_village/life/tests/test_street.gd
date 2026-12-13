extends "play_case.gd"
## 赶路、认得人、邻里碰头和落雨都与玩家共享同一只时钟。
func exercise() -> void:
	await start_life()
	var pop = game.people
	var all: Dictionary = pop.all
	var grandma: Dictionary = all[3]
	var root_pos: Vector3 = grandma.p
	check(root_pos.distance_to(Vector3(-16,0,25))<0.1,"衣绳旁开工")
	var weather: Dictionary = game.sites.pond.data
	weather.rain_at = Vector3(-16,1.9,27)
	weather.rain = 3.8
	await ticks(5)
	check(grandma.act=="shelter" and grandma.say.contains("被"),"吴奶奶抬臂护被子")
	check(all[2].act!="shelter" and all[1].act=="read","一场小雨仅在附近")
	check(pop.assign(4,"supper",Vector3(18,0,-10),"端汤","serve"),"留住吴婶的约定")
	weather.rain_at = all[4].p
	await ticks(4)
	check(all[4].act!="shelter" and all[4].owner=="supper" and all[4].speed>0,"端着汤不停在雨里")
	await ticks(243)
	check(grandma.act=="wash" and grandma.p==root_pos,"雨停接着忙")
	var calls := {}
	for i in all:
		if i==1 or i==4: continue
		var r: Dictionary=all[i]
		r.again=0.0
		r.pause=0.0
		r.social=60.0
		pop.step(0.11,r.p+Vector3(0.4,0,0))
		if r.act=="wave" and r.say!="": calls[r.say]=true
	check(calls.size()==19,"各有各的迎客话 "+str(calls.size()))
	game.diary.meet("r03","摸摸被角")
	grandma.again=0.0
	grandma.pause=0.0
	pop.step(0.12,grandma.p)
	check(not calls.has(grandma.say) and grandma.say.contains("被"),"吴奶奶认得已经搭过话的旅客")
	var x: Dictionary = all[7]
	var y: Dictionary = all[8]
	x.pause=0.0
	y.pause=0.0
	x.again=22.0
	y.again=22.0
	x.social=0.0
	y.social=0.0
	x.p=Vector3(6,0,5)
	y.p=Vector3(7.8,0,5.2)
	pop._update_near()
	pop.step(0.12,Vector3.INF)
	check(x.act=="talk" and y.act=="talk" and (x.say+y.say).contains("小满") and (x.say+y.say).contains("六哥"),"熟人相遇叫得出对方")
	x.pause=0.0
	y.pause=0.0
	x.social=0.0
	y.social=0.0
	x.act="idle"
	y.act="idle"
	game.paths.grid.set_point_solid(Vector2i(7,5))
	pop.step(0.12,Vector3.INF)
	check(x.act!="talk" and y.act!="talk","被板墙隔开不串话")
	game.paths.grid.set_point_solid(Vector2i(7,5),false)
	x.duty="carry"
	x.path=PackedVector3Array([Vector3(6,0,7)])
	x.index=0
	x.social=30.0
	pop.step(0.15,Vector3.INF)
	check(x.speed>0.01 and x.act=="carry","提东西时一直带在手里")
	check(game.diary.state.balance==0 and game.diary.state.people.size()==1,"旁观无奖励")
	game.free()
	finished=true
