extends "play_case.gd"
## v7 P7、P9。食物和清水落到同一头鲸上，需要不同的结果。
func exercise() -> void:
	await start_life()
	var k=game.sites.delivery
	var pond=game.sites.pond
	var f=k.flight
	var d: Dictionary=f.initial()
	d.pond=true
	for n in [2,3]:
		var aim: Vector3=f.bowl(d,2) if n==2 else f.MOUTH
		var portion: Dictionary=f.launch(Vector3(-30,3.4,44),aim,2)
		check(f.preview(d,portion).hit==n,"塘里也有碗和围兜 "+str(n))
		portion.water=true
		check(f.preview(d,portion).hit<0,"清水不会进入菜碗 "+str(n))
	await go(k.SERVE)
	await target("tray")
	await go(Vector3(-30,0,44.45),PI,0.24)
	var pt:=point(Vector3(-23.2,1.42,45.55))
	mouse(pt,true)
	await ticks(17)
	mouse(pt,false)
	await ticks(94)
	check(k.data.sweet and k.data.pause>16.0 and game.item().is_empty(),"溅起甜水且没有送达")
	check(k.view.leaf.frog.position.length()>0.23,"蛙挪半步示意方向")
	await go(k.SERVE)
	await target("tray")
	var uid: String=game.item().uid
	var start:=Vector3(-25.0,0,41.4)
	await go(start,2.62,0.12)
	var leaf:=Vector3(-27.20,0.15,45.18)
	tap(KEY_Q)
	pt=point(leaf)
	mouse(pt,true)
	mouse(pt,false)
	await ticks(5)
	print("pier start ",game.feet," leaf ",k.data.leaf, " water ",k.is_water(leaf))
	check(k.data.leaf.distance_to(leaf)<0.09 and k.is_water(k.data.leaf),"玩家把荷叶摆到水上")
	pt=point(k.data.leaf)
	mouse(pt,true)
	await ticks(17)
	print("pier prediction ",k.forecast.get("p")," intended ",k._aim)
	check(k.forecast.get("hit",-10)==2 and k.forecast.bounce,"借水面荷叶交付预览")
	mouse(pt,false)
	await ticks(181)
	check(k.data.dishes[2]==uid and k.data.dishes.count(uid)==1 and not pond.data.done,"原件只进鲸碗一次，不喂水")
	check(k.data.sweet and not game.diary.state.receipts.has("event/E13"),"一口饭还没结整席")
	game.free()
	finished=true
