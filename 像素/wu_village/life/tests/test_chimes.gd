extends "play_case.gd"

func exercise() -> void:
	await start_life()
	var t=game.sites.tour
	check(t.station.has("N08"),"溜圆有一条竹板滚道")
	if not t.station.has("N08"):
		game.free()
		finished=true
		return
	var b=t.station.N08
	var egg: Node3D=t.actors.N08
	var d=game.sites.delivery
	var frog: Node3D=d.view.leaf.frog
	var original: Vector3=frog.global_position
	await go(b.A+Vector3(-0.68,0,1.22),0,0.41)
	await target("roll_it")
	await ticks(145)
	check(b.state.place=="grass" and b.state.last==0 and not b.state.served,"第一块板直着会到草窝")
	await target("try_roll")
	await target("paddle1")
	await target("roll_it")
	await ticks(160)
	check(b.state.place=="grass" and b.state.last==1 and b.state.bells==1,"过了铃铛只退到第二段")
	await go(b.B+Vector3(-0.15,0,1.11),0,0.5)
	await target("try_roll")
	var side: Vector3=egg.position
	check(side.distance_to(b.A+Vector3.UP*0.38)<0.55,"沿最近一段再放")
	await go(b.A+Vector3(-0.5,0,0.79),0,0.48)
	await target("paddle2")
	await target("roll_it")
	await ticks(135)
	check(b.state.place=="bowl" and b.state.served and b.state.bells==2,"铃响，碗接住原来的溜圆")
	check(egg==game.sites.home.seats.guest.N08 and egg.position.distance_to(b.GOAL)<0.3,"只有一位溜圆")
	check(frog==game.sites.home.seats.guest.G02 and frog.global_position.distance_to(b.GOAL)<2.5,"笑禾真的来了")
	check(game.diary.state.receipts.is_empty(),"不会因为试别的事就收到菜款")
	await go(b.GOAL+Vector3.BACK*1.3,0,0.4)
	await target("try_roll")
	await ticks(152)
	check(frog.global_position.distance_to(original)<0.5 and not b.busy("N08"),"笑禾回公厨，溜圆可以吃饭")
	check(egg.position.distance_to(t.Roster.GROUND.N08[0]+Vector3.UP*b.LEVEL[0])<0.05,"复演回到坡顶")
	game.free()
	finished=true
