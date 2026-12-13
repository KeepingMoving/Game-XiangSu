extends "play_case.gd"

func exercise() -> void:
	var path:="user://dawn_break_"+str(Time.get_ticks_usec())
	await start_life(path)
	var old=game.diary
	var h=game.sites.home
	old.settle("event","E13")
	old.settle("tea","welcome")
	old.meet("G01","掀帘")
	h.visit.invite("G01")
	h.visit.open()
	h.visit.record("H01",["G01"],[])
	h.data.played.H01=true
	h.data.warm=true
	game.sites.square.data.saw=true
	game.sites.pond.data.done=true
	game.sites.market.boxes.data.pouch=true
	var total: int=old.state.total
	check(old.advance(old.DAY-old.state.elapsed),"日期已写入")
	# 故意停在时钟写盘后，模拟在切换物件前中断。
	game.free()
	await ticks(4)
	await start_life(path)
	h=game.sites.home
	check(h.data.played.is_empty() and not h.data.warm and not h.visit.data.dinner and h.hanging.visible,"恢复已归档但未摆设的早晨")
	check(h.visit.data.keeps.has("H01") and h.view.gifts.H01.visible,"新一日回礼")
	check(game.diary.state.news.size()==1 and game.diary.state.news[0].id=="backH01","回礼剪报")
	check(not game.sites.square.data.saw and game.sites.pond.data.yesterday and not game.sites.market.boxes.data.get("pouch",false),"日程各页一并交接")
	var seed_no: int=game.diary.state.seed
	game.free()
	await ticks(5)
	await start_life(path)
	check(game.diary.state.news.size()==1 and game.diary.state.seed==seed_no and game.diary.state.total==total and game.diary.state.day==2,"二次读档不重抽不重付")
	var d=game.diary
	var market=game.sites.market
	var dog=game.sites.pond.dog
	d.state.bag.C01=1
	d.state.prefs.quick="C01"
	var box: Vector3=market.boxes.BOXES[17][0]
	market.boxes.data.drops[17]="铜扣"
	await go(box+Vector3.BACK*1.26)
	tap(KEY_G)
	await target("old17",true)
	check(dog.data.at.distance_to(game.feet)>12 and dog.data.guard>0,"大黄还在路上")
	check(d.state.bag.get("铜扣")==1,"大黄没到场不会多拿一件")
	game.free()
	finished=true
