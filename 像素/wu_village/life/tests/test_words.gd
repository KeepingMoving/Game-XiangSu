extends "play_case.gd"
func exercise() -> void:
	await start_life()
	var t=game.sites.tour
	check(t.station.has("N10"),"广播站有三张牌")
	if not t.station.has("N10"):
		game.free()
		finished=true
		return
	var b=t.station.N10
	await go(b.RADIO+Vector3.BACK*1.37,0,0.3)
	await target("word2")
	await target("word1")
	await target("word0")
	check(b.state.phrase==[2,1,0] and b.state.order=="送","两勺听最后一个动词")
	await ticks(64)
	check(b.state.at>0.36 and b.state.at<1 and b.table.position.y>0.09,"桌子还在移动")
	await target("word1")
	var stopped:float=b.state.at
	await ticks(37)
	check(is_equal_approx(stopped,b.state.at) and b.table.position.y>0.09,"只停不放")
	await target("word2")
	await ticks(25)
	check(not b.state.window and b.table.position.y<0.01,"没到窗边就放下")
	await target("word0")
	await ticks(100)
	await target("word1")
	await target("word2")
	await ticks(30)
	check(b.state.window and b.table.position.distance_to(b.FAR)<0.1 and b.state.phrase==[0,1,2],"送停放，桌子靠窗")
	await target("word0")
	await ticks(27)
	await target("radio_break",true)
	await ticks(24)
	check(b.state.at<1 and b.state.order=="歇" and b.table.position.y<0.01 and not t.busy("N10"),"长按后就地稳放")
	await go(b.table.position+Vector3.BACK*1.28,0,0.41)
	await target("hand_finish")
	await ticks(30)
	check(b.table.position.distance_to(b.FAR)<0.1 and b.state.window,"亲手把停下的桌子搬到窗边")
	check(b.canes.visible,"窗外有人伸出筷子")
	check(game.sites.home.visit.seen("N10") and game.diary.state.receipts.is_empty(),"只认人")
	game.free()
	finished=true
