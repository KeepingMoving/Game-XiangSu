extends "play_case.gd"
## 装上同一笼包子，先偏到棉被，再托到邻桌。竹盘上的人由运动模块抬升。
func exercise() -> void:
	await start_life()
	var t=game.sites.tour
	check(t.station.has("N01"),"公厨有灶")
	if not t.station.has("N01"):
		game.free()
		finished=true
		return
	var b=t.station.N01
	for pair in [[0.0,0.0],[0.5,0.5],[1.0,2.0],[1.25,2.5],[1.5,2.0],[2.0,0.0]]:
		check(absf(b._height(pair[0])-pair[1])<0.0005,"R04 净加速度、离开气柱、回落 "+str(pair[0]))
	for mesh in t.kit.get_children():
		check(mesh is MeshInstance3D and mesh.mesh.surface_get_material(0).vertex_color_use_as_albedo,"保留手绘顶点颜色 "+str(mesh.name))
	check(t.kit.get_child_count()==14,"14 项可编辑现场零件")
	await go(b.TABLE+Vector3.BACK*1.3,0,0.34)
	await target("bun")
	check(game.item().get("uid")=="steam:1","拿起蒸笼")
	await go(b.TABLE+Vector3.BACK*3.6,0,0.34)
	mouse(game.cursor,true)
	mouse(game.cursor,false)
	await ticks(5)
	check(game.item().get("uid")=="steam:1","远处不能隔空加热")
	tap(KEY_R)
	await ticks(4)
	check(game.item().is_empty() and b.basket.position.is_equal_approx(b.TABLE),"退回同一只笼")
	await go(b.TABLE+Vector3.BACK*1.3,0,0.34)
	await target("bun")
	await go(b.TRAY+Vector3.BACK*0.36,0.0,0.42)
	await target("flue")
	check(game.item().is_empty() and b.state.place=="stove","上锅")
	await target("blow")
	await ticks(65)
	check(b.state.place=="air" and b.basket.position.y>1.68 and t.busy("N01"),"吹起来")
	await ticks(115)
	check(b.state.place=="quilt" and b.state.warm and not b.state.full,"热风吹暖了被子")
	await target("towel")
	await target("flue")
	check(b.state.side==1,"转向隔壁桌")
	await go(b.TRAY,0,0.45)
	await target("hitch")
	check(b.state.tied,"站上竹盘系绳")
	await target("blow")
	await ticks(44)
	check(game.feet.y>=0.85 and b.tray.position.y>0.88,"热气托起人")
	var eye: Vector2=game.eye.screen(b.basket.position)
	var shoulder: Vector2=game.eye.screen(game.feet+Vector3.UP*1.25)
	check(game.sites.people.showing_target() or absf(eye.x-shoulder.x)*720.0/root.get_visible_rect().size.y>95,"搭乘时能见到笼屉")
	await ticks(133)
	check(b.state.full and b.state.place=="table" and b.basket.position.distance_to(b.TABLE)<0.01,"同一笼到邻桌")
	check(is_zero_approx(b.tray.position.y) and game.feet.y<0.1,"人落地")
	check(game.sites.home.visit.seen("N01") and game.diary.state.receipts.is_empty(),"认人不替送餐")
	game.free()
	finished=true
