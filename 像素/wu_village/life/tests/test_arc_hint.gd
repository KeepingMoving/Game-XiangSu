extends "play_case.gd"
## 复现第三碗失手：先看高度差，猫托高后瞄在移动方向的另一侧，再用下一拍目标纠正。
func exercise() -> void:
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size=Vector2i(1280,720)
	root.size=Vector2i(1280,720)
	await start_life()
	var k=game.sites.delivery
	await go(k.SERVE)
	await target("tray")
	var point_at:=point(k.bowls[1].position)
	mouse(point_at,true)
	await ticks(20)
	check(k.forecast.get("gap",{}).get("height",0)>1.0 and k.forecast.hit<0,"屋檐直抛能说明高度差")
	mouse(point_at,false)
	await ticks(105)
	check(k.data.last_result.contains("低了") and k.data.trace.size()>12,"保留上次的高度差和轨迹")
	await target("tray")
	point_at=point(k.bowls[1].position)
	mouse(point_at,true)
	await ticks(18)
	mouse(point_at,false)
	await ticks(17)
	tap(KEY_J)
	await ticks(5)
	check(k.state=="cat","改为二传")
	k.data.phase=4.73
	await ticks(3)
	point_at=point(k.bowls[2].position+Vector3.RIGHT*0.75)
	mouse(point_at,true)
	await ticks(22)
	var pass_id: String=game.item().uid
	check(k.forecast.hit<0 and k.forecast.get("gap",{}).get("side",0.0)>1.3,"实际下穿相位与落点间距")
	var lead:Vector3=k.forecast.get("gap",{}).get("lead",Vector3.INF)
	check(lead.is_finite() and lead.distance_to(k.flight.bowl(k.data,2,1.04))<0.12,"显示下一拍的碗心")
	if lead.is_finite():
		point_at=point(lead)
		await ticks(4)
		check(k.forecast.hit==2,"照屏幕上下一拍的虚圈能送到")
		mouse(point_at,false)
		await ticks(110)
		check(k.data.dishes[2]==pass_id and k.data.last_result=="" and game.item().is_empty(),"实际收到才清除失手记录")
		check(game.diary.state.total==0,"三碗未齐")
	game.free()
	finished=true
