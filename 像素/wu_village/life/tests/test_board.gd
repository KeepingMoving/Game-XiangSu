extends "play_case.gd"
func exercise() -> void:
	await start_life()
	var s=game.sites.soup
	await go(Vector3(35.36,0,-7.35))
	await target("awning")
	check(not s.data.board and not s.data.shifted[0],"伞刚动卧云还没到长板")
	await ticks(20)
	check(not s.data.board,"未满足半秒不压板")
	await ticks(58)
	check(s.data.board and s.data.shifted[0] and s.basket.position.y>1.3,"遮阴后压下长板才有飞筐")
	await go(Vector3(36.67,0,-8.70))
	await target("cheese")
	check(not s.data.open and not s.data.shifted[1],"缺牙还没到奶酪")
	await ticks(58)
	check(not s.data.open and s.guests.tooth.position.z> -13,"先循味钻墙再开帘")
	await ticks(70)
	check(s.data.open and s.data.shifted[1] and s.tracks.visible,"走够了才牵动绳头，留下粉脚印")
	check(not s.line.done() and game.diary.state.total==0,"戏法没有完成行李")
	game.free()
	finished=true
