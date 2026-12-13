extends "play_case.gd"

func exercise() -> void:
	var slot := "user://keys_"+str(Time.get_ticks_usec())
	await start_life(slot)
	var s=game.sites
	var h=s.home
	var v=h.visit
	var d=game.diary
	for id in v.EXPECT:
		v.data.keeps[id]=true
		v.data.earned[id]=0
	for ev in ["E01","E03","E13","E08"]: d.settle("event",ev)
	await go(Vector3(-14.15,0,12.1),0,0.39)
	var pos: Vector3=h.view.gifts.H05.position
	await go(pos+Vector3.BACK*1.16)
	await target("gift_H05")
	await ticks(36)
	check(h.view.gifts.H05.position.distance_to(pos)>0.85,"门牌真能推")
	await go(Vector3(-11.35,0,11.13),0,0.42)
	await target("gift_H03")
	await ticks(3)
	check(game.pose_name=="sit","两人凳可坐")
	await go(Vector3(-14.4,0,11.66),0,0.41)
	for id in v.EXPECT.H03:
		d.meet(id,"水塔看过球")
		check(v.invite(id),"见过水母")
	h.borrow("cloth")
	h.ring()
	await ticks(199)
	await go(Vector3(-11.32,0,12.48),0,0.2)
	await target("table_G11")
	check(game.ui.buttons.size()>=3 and game.ui.buttons[0].text.contains("挡"),"水母有现场选择")
	tap(KEY_2)
	await ticks(26)
	check(game.focus.spots.has("shift_chair"),"能挪小凳")
	if game.focus.spots.has("shift_chair"):
		var chair: Vector3=game.focus.spots.shift_chair.p
		check(chair.distance_to(h.ROLL)>0.83,"水母先让出原来的凳子")
		await go(Vector3(chair.x,0,chair.z+1.25))
		await target("shift_chair")
		await ticks(45)
		check(game.focus.spots.shift_chair.p.distance_to(chair)>0.5,"挪进阴凉")
	if game.ui.opened(): game.ui.dismiss()
	await go(Vector3(-11.32,0,12.48),0,0.2)
	await target("table_G11")
	tap(KEY_3)
	await ticks(130)
	check(h.seats.guest.G11.global_position.distance_to(h.ROLL)<1.0,"它带着杯子往暗处走")
	await go(Vector3(-11.51,0,14.11),0,0.25)
	await target("reel")
	await ticks(186)
	check("party/H03" in d.state.receipts,"坐稳，再放电影")
	game.free()
	await ticks(6)
	await start_life(slot)
	h=game.sites.home
	check(h.view.gifts.H05.position.distance_to(pos)>0.85,"门牌位置跨读取")
	game.free()
	finished=true
