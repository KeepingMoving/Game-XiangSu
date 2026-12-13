extends "play_case.gd"
func exercise() -> void:
	await start_life()
	var k=game.sites.delivery
	await go(k.SERVE,0,0.16)
	check(game.focus.target=="tray","下车直接能取汤圆")
	await target("tray")
	await ticks(12)
	var e=game.eye
	var mid: Vector2=e.screen(k.data.leaf)
	var box:=Rect2(e.screen(k.Kitchen.TRAY+Vector3(-0.74,0.42,0)),Vector2.ZERO)
	for x in [-0.74,0.74]:
		for y in [-1.03,0.42]:
			for z in [-0.46,0.46]: box=box.expand(e.screen(k.Kitchen.TRAY+Vector3(x,y,z)))
	print("Kitchen leaf ",mid," tray ",box," cat ",e.screen(game.sites.square.cat.position+Vector3.UP*0.37))
	check(not box.grow(16).has_point(mid),"从试吃盘出手，荷叶中心可见")
	for id in [0,1,2]:
		var pos: Vector2=e.screen(k.bowls[id].position)
		check(root.get_visible_rect().grow(-54).has_point(pos),"三只碗同框 "+str(id))
	var pt:=point(k.data.leaf)
	mouse(pt,true)
	await ticks(18)
	check(k.forecast.hit==1 and k.forecast.bounce,"看得见也能对准")
	mouse(pt,false)
	await ticks(183)
	check(k.data.dishes[1]!="","从普通出手点真能弹上檐")
	game.free()
	finished=true
