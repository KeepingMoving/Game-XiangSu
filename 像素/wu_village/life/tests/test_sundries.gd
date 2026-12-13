extends "play_case.gd"

func exercise() -> void:
	var dir := "user://witness_"+str(Time.get_ticks_usec())
	await start_life(dir)
	var d=game.diary
	var m=game.sites.market
	var old=m.boxes
	var p: Vector3=old.BOXES[2][0]
	var n=game.people.all[3]
	await go(p+Vector3.BACK*1.3,0,0.39)
	n.p=game.paths.near(p+Vector3(1.8,0,1.73))
	n.yaw=atan2(n.p.x-game.feet.x,n.p.z-game.feet.z)
	game.people.react(3,"",50.0,"talk",game.feet)
	old.data.drops[2]="顶针"
	await target("old2",true)
	check(d.state.people.get("r03",{}).get("bond")==15,"Real witness")
	check(d.state.bag.get("顶针")==1 and d.state.bag.get("热馒头")==1,"Named item and bun")
	await go(n.p+Vector3.BACK*1.22,0,0.29)
	await target("r03")
	tap(KEY_1)
	await ticks(3)
	check(not d.state.bag.has("顶针") and d.state.total==3 and d.state.people.r03.bond==30,"Return, no extra talk points")
	game.ui.dismiss()
	await target("r03")
	tap(KEY_4)
	await ticks(3)
	check(game.ui.page=="found","Grandma can show an inscription, lend a bag or cover one direction")
	if game.ui.opened(): tap(KEY_3)
	await ticks(3)
	game.ui.dismiss()
	p=old.BOXES[17][0]
	old.data.drops[17]="铜扣"
	await go(p+Vector3.BACK*1.28)
	await target("old17",true)
	check(d.state.bag.get("铜扣",0)==2,"Free bag carries an extra ordinary find")
	d.state.bag.C02=1
	d.state.prefs.quick="C02"
	await go(Vector3(-33.83,0,-25.51),PI,0.26)
	tap(KEY_G)
	await ticks(22)
	check(m.goose.visible,"Follow")
	await ticks(195)
	check(game.item().get("task","")=="cooler" and game.diary.state.total==3,"Goose brings one physical item and no points")
	tap(KEY_R)
	await ticks(190)
	check(game.item().is_empty(),"No second pickup")
	await go(Vector3(-35.22,0,-22.42),0,0.31)
	await target("favor_cooler")
	check(game.item().get("task","")=="cooler","Can still take")
	await go(Vector3(-36.64,0,-22.46),0,0.42)
	await target("handoff")
	check(d.state.total==6,"Deposit one item")
	await go(Vector3(71.68,0,-33.17))
	d.state.owned.T08=1
	await target("trike")
	key(KEY_W,true)
	key(KEY_SHIFT,true)
	await ticks(32)
	check(game.player.velocity.length()>15.8,"Nitro")
	key(KEY_SHIFT,false)
	key(KEY_W,false)
	await ticks(9)
	check(game.player.velocity.length()<0.35,"Full stop")
	tap(KEY_E)
	await ticks(12)
	check(not game.controls.driving and m.bike.position.distance_to(game.feet)>1.04,"Exit beside bike")
	game.free()
	finished = true
