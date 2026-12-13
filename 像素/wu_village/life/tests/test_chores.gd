extends "play_case.gd"
## 不开任务也能见到做完的活。保存后沿用当日工作进度，留便条本身不发奖。
func exercise() -> void:
	var dir := "user://rounds_"+str(Time.get_ticks_usec())
	await start_life(dir)
	var pop = game.people
	check(game.sites.has("work"),"场内有作业面")
	check(pop.all[20].p.distance_to(game.sites.school.BASE)>2.25,"吴响在伞外扫地")
	if not game.sites.has("work"):
		game.free()
		finished=true
		return
	var view=game.sites.work
	var work=pop.chores
	var book=game.diary
	for thing in [view.slate,view.package,view.bulb]:
		var p: Vector3=thing.global_position*Vector3(1,0,1)
		var query:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.45,p+Vector3.UP*0.37,1)
		# 小黑板高 1.74 米，起点就在体积内。
		query.hit_from_inside=true
		check(not game.get_world_3d().direct_space_state.intersect_ray(query).is_empty() and not game.paths.walkable(p),"家具不能穿身 "+thing.name)
	var marks: Dictionary = work.data
	var clerk: Dictionary = pop.all[8]
	var k: float=marks.effort[19]
	check(k<0.2 and marks.sent==0 and marks.read==0,"天刚亮，黑板刚开写")
	pop.react(19,"先歇会",3.0,"tea")
	pop.step(2.5,game.feet)
	check(is_equal_approx(k,marks.effort[19]),"喝茶时粉笔没再动")
	await go(Vector3(42.05,0,-68.5),-1.3)
	await ticks(85)
	var strokes: int = view.letters()
	check(strokes>0 and strokes<8,"逐笔写雨 "+str(strokes))
	var moving := 0
	var max_move := 0.0
	var prev: Vector3=clerk.p
	for i in 110:
		book.advance(0.25)
		pop.step(0.25,game.feet)
		max_move=maxf(max_move,prev.distance_to(clerk.p))
		prev=clerk.p
		if clerk.act=="carry" and clerk.site==133: moving+=1
		if marks.sent!=0: break
		if i==29:
			check(clerk.site==133 and clerk.act=="carry" and clerk.speed>0.01,"半路停下")
			game.change_focus(false)
			check(book.save()==OK,"中途保存")
			var old: Vector3=clerk.p
			game.free()
			await start_life(dir)
			pop=game.people
			clerk=pop.all[8]
			view=game.sites.work
			book=game.diary
			work=pop.chores
			marks=work.data
			check(old.distance_to(clerk.p)<0.4 and marks.sent==0,"提信袋从半路接着走")
			prev=clerk.p
	check(moving>7 and max_move<0.7 and marks.sent==1 and clerk.p.distance_to(view.BOX)<2.6,"真实送达借住屋 "+str([moving,max_move,clerk.p,marks]))
	await go(Vector3(42.05,0,-68.5),-1.3)
	check(view.letters()==8 and not game.sites.school.data.done,"写完雨字不替人接伞")
	for n in [3,5,8,16,19,20,21]:
		check(marks.effort[n]==1.0,"上工留下痕迹 "+str(n))
	await go(Vector3(44.37,0,-67.43),-0.15)
	await target("weather_word")
	check(view.letters()==6,"雨点擦掉了")
	await ticks(88)
	check(view.letters()==8 and not game.sites.school.data.done,"吴老师接上最后一笔")
	check(not book.state.receipts and not book.state.people and not book.state.balance,"不送首通和人情")
	await go(Vector3(-15.55,0,6.63),PI/2)
	await target("mailbox")
	check(game.ui.page=="letter","读信")
	tap(KEY_1)
	await ticks(5)
	check(marks.read==1 and marks.reply==1,"回一封")
	var balance: int=book.state.balance
	game.change_focus(false)
	game.free()
	await start_life(dir)
	check(game.people.chores.data.reply==1 and game.diary.state.balance==balance,"回信只留小事")
	game.diary.advance(2160.0-game.diary.state.elapsed)
	game._shift(1)
	await ticks(10)
	check(game.people.chores.data.day==2 and game.people.chores.data.sent==1 and game.people.chores.data.reply==1,"隔天再送，旧的还在")
	game.free()
	finished=true
