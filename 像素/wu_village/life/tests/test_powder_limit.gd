extends "play_case.gd"
## 碰到湿粉后以真实位移记鞋印，菜单停钟。R02 与戏楼找路共用同一上限。
func exercise() -> void:
	await start_life()
	var b=game.sites.tour.station.N09
	await go(game.sites.tour.approach("N09"),game.sites.tour.yaw("N09"),0.32)
	await target("chat_N09")
	tap(KEY_2)
	tap(KEY_2)
	await ticks(6)
	check(b.state.mirror,"借到脚粉")
	var p: Vector3=game.feet
	game.player.position=p+Vector3(0.59,0,0)
	await ticks(1)
	check(b.state.player.is_empty(),"不满 0.6 米不印")
	for i in 34:
		game.player.position=p+Vector3(0.61+0.62*i,0,0)
		b.tick(0.1)
		if i==0: check(b.state.player.size()==1,"0.6 米第一印")
		if i==1: check(b.state.player.size()==2 and is_equal_approx(snappedf(b.state.player[1].distance_to(b.state.player[0]),0.001),0.6),"跨帧距离进位")
	check(b.state.player.size()==24 and b.stamp.multimesh.visible_instance_count==48,"最多同时显示 24 步")
	for i in 449: b.tick(0.1)
	check(b.state.player.size()==1,"44.9 秒还有一印")
	b.tick(0.1)
	check(b.state.player.is_empty() and b.stamp.multimesh.visible_instance_count==0,"满 45 秒自动褪色")
	game.free()
	finished=true
