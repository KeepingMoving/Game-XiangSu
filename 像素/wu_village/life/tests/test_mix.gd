extends "play_case.gd"

func exercise()->void:
	await start_life()
	var h=game.sites.home
	var m=game.sites.market
	var f:Vector3=m.FAVORS.pins[1]
	f.y=0
	await go(f+Vector3.BACK*1.3)
	await target("favor_pins")
	var tag:String=game.item().uid
	await go(m.GARAGE+Vector3.BACK*1.54)
	var w:Dictionary=h.seats.walkers.all.G03
	w.p=game.paths.near(m.bike.position+Vector3.LEFT*2.23)
	w.path=PackedVector3Array()
	w.left=35.0
	game.diary.meet("G03","顺路")
	await ticks(8)
	await target("boot")
	tap(KEY_1)
	await ticks(3)
	check(m.boot.carries("pins") and game.item().is_empty(),"物件不随手")
	await target("boot")
	tap(KEY_2)
	await ticks(110)
	check(m.boot.aboard("G03") and m.boot.carries("pins"),"一客一件")
	var g:Node3D=h.seats.guest.G03
	check(g.position.distance_to(m.boot.display.pins.global_position)>0.5,"客货不重叠")
	var other:Dictionary=h.seats.walkers.all.G17
	other.p=game.paths.near(m.bike.position+Vector3.RIGHT*2.23)
	other.path=PackedVector3Array()
	other.left=22.0
	game.diary.meet("G17","问路")
	await ticks(5)
	await target("boot")
	for b in game.ui.buttons: check(not b.text.contains("搭车"),"装货后只有一个客座")
	tap(KEY_ESCAPE)
	await ticks(3)
	await target("trike")
	check(game.controls.driving,"混合载重")
	key(KEY_W,true)
	await ticks(30)
	key(KEY_W,false)
	await ticks(4)
	var end:Vector3=m.bike.position
	check(end.distance_to(m.GARAGE)>3.75,"送出五米")
	key(KEY_R,true)
	await ticks(125)
	key(KEY_R,false)
	await ticks(5)
	check(not game.controls.driving and game.paths.walkable(game.feet) and game.feet.distance_to(m.bike.position)>1.1 and game.feet.distance_to(end)<5.0,"长按R回到近处路面")
	check(m.boot.aboard("G03") and m.boot.carries("pins"),"救援不丢失载客和物件")
	if game.controls.driving: tap(KEY_E)
	await go(m.data.vehicle+Vector3.BACK*1.55)
	await target("boot")
	tap(KEY_1)
	await ticks(4)
	check(game.item().get("uid","")==tag and game.hud.guide=="交回托盘","卸下同一件")
	tap(KEY_R)
	await ticks(5)
	check(game.item().is_empty() and game.hud.guide!="交回托盘" and m.available("pins"),"召回取消无效托盘方向")
	await target("boot")
	tap(KEY_1)
	await ticks(6)
	for child in g.get_children():
		if child is Label3D: check(child.visible,"离座显示名字")
	game.free()
	finished=true
