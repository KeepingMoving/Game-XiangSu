extends "test_five_days.gd"
## 一桌的两个真实结果先不选，分三种路径跨日。每次用隔离存档从车票重进。
func exercise() -> void:
	for mode in ["sleep","jump","clock"]:
		directory+="_"+mode
		await enter()
		var d=game.diary
		for id in ["E01","E04","E13"]: d.settle("event",id)
		d.meet("G01","相识")
		d.meet("G02","相识")
		var h=game.sites.home
		await phase(1)
		await phase(2)
		await go(Vector3(-14.15,0,12),0,0.36)
		await target("supper")
		await invite("G01")
		await invite("G02")
		tap(KEY_2)
		tap(KEY_7)
		await ticks(4)
		await target("supper")
		tap(KEY_3)
		await ticks(179)
		await go(Vector3(-15.12,0,8.45),0,0.4)
		await target("warmth")
		await target("gap")
		await ticks(203)
		await go(Vector3(-15.94,0,13.2),0,0.41)
		await target("lily")
		await ticks(31)
		await go(Vector3(-14.42,0,15.48),0,0.27)
		await target("jujube")
		await ticks(39)
		tap(KEY_SPACE)
		await ticks(5)
		var pt:=point(h.view.BOWL)
		mouse(pt,true)
		await ticks(19)
		mouse(pt,false)
		await ticks(146)
		check(game.ui.page=="memory" and h.data.wait.size()==2,"两项均已完成")
		tap(KEY_ESCAPE)
		var before: int=d.state.total
		if mode=="clock":
			d.state.elapsed=d.DAY-0.061
			await ticks(11)
		else:
			await go(Vector3(-15.97,0,8.72),PI/2,0.23)
			await target("front_door")
			tap(KEY_1 if mode=="jump" else KEY_2)
			await ticks(8)
		check(d.state.day==2 and not game.ui.opened() and d.state.total==before,"换班不强迫选择也不代领 "+mode)
		game.free()
		await ticks(3)
		await enter()
		d=game.diary
		h=game.sites.home
		check(h.visit.data.history.get("H01")==1 and h.visit.data.history.get("H04")==1,"记住两件事 "+mode)
		await go(Vector3(-14.15,0,12),0,0.36)
		await target("supper")
		check(game.ui.buttons[0].text.contains("补记"),"给出补记入口 "+mode)
		if game.ui.buttons[0].text.contains("补记"):
			tap(KEY_1)
			check(game.ui.page=="late_meal" and game.ui.buttons.size()==2,"保留原物完成的两项")
			tap(KEY_2)
			await ticks(4)
			check(d.state.receipts.get("party/H04",{}).get("day")==1 and d.state.total==before+8,"按发生日结算")
			check(d.count_today("party")==0 and not d.state.receipts.has("party/H01") and h.view.gifts.H04.visible,"不占今天名额且回礼可用")
			game.free()
			await ticks(4)
			await enter()
			check(game.diary.state.total==before+8 and game.sites.home.visit.data.deferred.is_empty(),"补登记再读不重付")
		game.free()
		await ticks(4)
	finished=true
