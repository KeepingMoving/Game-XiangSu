extends "play_case.gd"

func exercise() -> void:
	await start_life()
	var bus=game.sites.stops
	var anchors={
		0:[game.sites.square.SEAT,Vector3(4.35,0,5.3)],
		1:[game.sites.lesson.MEET,game.sites.delivery.Kitchen.TRAY,game.sites.delivery.SERVE,game.sites.soup.START],
		2:[game.sites.home.TABLE,game.sites.home.DOOR,game.sites.home.SMALL_BENCH,game.sites.home.WARM],
		3:[game.sites.market.SHOP,game.sites.work.package.position],
		4:[game.sites.pond.Dock.ROD,game.sites.pond.Dock.CUP],
		8:[game.sites.school.BASE,game.sites.school.START,game.sites.school.GOAL],
		9:[game.sites.dragon.HANG,game.sites.dragon.BEAST],
		12:[game.sites.market.GARAGE]
	}
	for i in anchors:
		for at: Vector3 in anchors[i]:
			var gap: float=((at-bus.point(i))*Vector3(1,0,1)).length()
			check(gap>0.86,"站牌挡了物件 "+str([i,at,gap]))
	var stops: Array = game.guide.STOPS
	for i in stops.size():
		var pole: Vector3 =bus.point(i)
		var yaw:=atan2(stops[i][1].x-pole.x,stops[i][1].z-pole.z)
		await go(stops[i][1],yaw,0.15)
		game.eye.track(game.feet,0)
		await ticks(22)
		var id: String="station" if i==13 else "stop_%d"%i
		if not game.focus.spots.has(id):
			check(false,"站牌不在视野 "+id)
			continue
		point(game.focus.spots[id].p)
		await ticks(5)
		if game.focus.target!=id: print("target ",i," -> ",game.focus.target)
		check(game.focus.target==id,"点到站牌中央必须能选中 "+id)
		var pos: Vector2=game.eye.screen(pole)
		var head: Vector2=game.eye.screen(game.feet+Vector3.UP*1.50)
		var gap: float=pos.distance_to(head)*720.0/root.get_visible_rect().size.y
		var witness:=Vector3.ZERO
		var nearest:=2.0
		for r in game.people.all.values():
			var h: Vector3 =r.p+Vector3.UP*1.26
			var sep:=Geometry3D.get_closest_point_to_segment(h,game.eye.position,pole).distance_to(h)
			if nearest>sep:
				witness=h
				nearest=sep
		print(i," at ",pole," head ",gap," m ",nearest," ",witness)
		check(nearest>0.45 and (gap>72 or game.eye.in_wall),"避免近景挡住站牌 "+str(i))
	game.free()
	finished=true
