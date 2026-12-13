extends "play_case.gd"
## 四块活字各一次接触、每手上限、在地与携带互斥、窗口和文具归档。
func exercise() -> void:
	await start_life()
	if not game.sites.has("letters"):
		check(false,"B010 门口没有能借出去的四块活字")
		game.free()
		finished=true
		return
	var l=game.sites.letters
	await go(l.RACK+Vector3(0,0,1.49))
	await target("alphabet")
	tap(KEY_2)
	tap(KEY_3)
	check(l.data.loans==["I","U"],"勾选两个字")
	tap(KEY_4)
	check(l.data.loans==["I","U"],"第三个仍在学校")
	tap(KEY_ESCAPE)
	await go(l.DESK+Vector3.BACK*1.22)
	await target("pencil")
	var tried: String=game.item().uid
	await go(l.SILL+Vector3.BACK*5.42)
	var barred:=point(l.BASKET)
	mouse(barred,true)
	await ticks(18)
	check(l.forecast.get("hit",0)!=l.Flight.WINDOW,"窗扇没撑开不能投进")
	mouse(barred,false)
	await ticks(83)
	check(l.data.sent.is_empty() and game.item().is_empty(),"关窗抛物回桌，不算送达")
	await go(l.SILL+Vector3(0,0,1.74))
	await target("window_bar")
	tap(KEY_1)
	await ticks(18)
	check(l.data.ground.has("I") and l.is_open(),"直板撑开窗")
	await go(l.DESK+Vector3.BACK*1.26)
	await target("pencil")
	check(game.item().id=="stationery","一件文具")
	var uid: String=game.item().uid
	check(uid==tried,"关窗落空仍是原件")
	tap(KEY_R)
	await ticks(2)
	await target("pencil")
	check(game.item().uid==uid,"退回取出不换原件")
	for i in 3:
		if i>0:
			await go(l.DESK+Vector3.BACK*1.23)
			await target("pencil")
		await go(l.SILL+Vector3.BACK*5.42)
		var pt := point(l.SILL+Vector3.UP*1.42)
		mouse(pt,true)
		await ticks(18)
		mouse(pt,false)
		await ticks(88)
		check(l.data.sent.size()==i+1,"实际三样文具 "+str(i))
	check(l.data.sent.has(uid) and l.data.photo and game.diary.state.receipts.is_empty(),"照相记忆，不当第九场")
	await go(Vector3(55.3,0,-66.8))
	await target("portrait")
	tap(KEY_1)
	check(l.data.sent.is_empty() and not l.data.photo and l.data.uid[0]!=uid, "再来三样的号不同")
	game.free()
	finished=true
