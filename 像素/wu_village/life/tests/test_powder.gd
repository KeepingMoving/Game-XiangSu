extends "play_case.gd"
func exercise() -> void:
	await start_life()
	var t=game.sites.tour
	check(t.station.has("N09"),"桃雾知道后台路")
	if not t.station.has("N09"):
		game.free()
		finished=true
		return
	var b=t.station.N09
	await go(b.TUB+Vector3.BACK*1.31,0,0.35)
	await target("pink_cloth")
	await ticks(142)
	check(b.state.at.distance_to(b.START)>1 and b.state.prints.size()>2,"真的经过布才踩印")
	check(b.state.prints[0].distance_to(b.BRIDGE)<0.88 and b.state.ink,"湿布沾色")
	var count:int=b.state.prints.size()
	var pond=game.sites.pond
	pond.data.rain_at=b.state.prints[0]
	pond.data.rain=1.2
	await ticks(10)
	check(b.state.prints.size()<count,"下雨抹掉近处的脚印")
	pond.data.rain=0
	await go(b.TUB+Vector3.BACK*1.31,0,0.35)
	await target("pink_cloth")
	check(b.state.prints.size()>=count,"吴婶再浸一遍补回褪色的脚印")
	for i in 710:
		b.tick(0.16)
		if b.state.job=="behind": break
	check(b.state.at.distance_to(b.BACKSTAGE)<1.14 and b.state.archive.size()>58 and b.stamp.multimesh.visible_instance_count<=48,"没有抄近路或飞过围墙")
	var checks:=0
	var a:Vector3=b.state.archive[0]
	for mark: Vector3 in b.state.archive:
		if not game.paths.walkable(mark) or mark.distance_to(a)>1.72: checks+=1
		a=mark
	check(checks==0,"每一步都落在路上 "+str(checks))
	check(not b.lit(),"中午之前不发光")
	game.jump_time()
	game.jump_time()
	await go(b.BACKSTAGE+Vector3(0,0,1.36),0,0.31)
	check(b.lit() and b.stamp.multimesh.visible_instance_count>0,"傍晚脚印亮起")
	await target("back_pass")
	check(b.state.kept and game.diary.state.receipts.is_empty(),"到戏楼背后留下染印不冒领八场")
	await target("pink_return")
	check(b.state.job=="return","愿意就把它带回去")
	for i in 710:
		b.tick(0.16)
		if b.state.job=="home": break
	check(b.state.at.distance_to(b.START)<0.35,"沿粉印回后院")
	game.free()
	finished=true
