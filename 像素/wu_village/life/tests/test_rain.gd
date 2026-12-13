extends "play_case.gd"

func exercise() -> void:
	await start_life()
	var s=game.sites
	var p=s.pond
	var spot:=Vector3(-30,0,44.45)
	await go(spot,PI,0.39)
	p.state="rain"
	game.locked="pond"
	var e := InputEventMouseMotion.new()
	e.position = Vector2.ONE*22
	e.relative = Vector2.ONE*11
	root.push_input(e,true)
	await ticks(45)
	check(p.state=="rain" and not p.data.cool_cup,"No default target on empty sky")
	tap(KEY_1)
	await ticks(26)
	check(p.data.rain==0.0 and not p.data.grown,"Must dwell")
	tap(KEY_2)
	await ticks(22)
	check(p.state=="rain" and not p.data.spray,"Changing sites resets dwell")
	await ticks(17)
	check(s.dragon.data.rain and s.dragon.data.water==1.0 and p.data.rain_at==p.PLACES[1] and p.data.rain>3.89 and p.state=="free","Rain at line")
	await go(Vector3(-16,0,26.2))
	await ticks(3)
	check(s.dragon.data.rain and s.dragon.data.water==1.0,"Wet paper and bedding")
	await go(spot,PI,0.39)
	p.state="rain"
	game.locked="pond"
	tap(KEY_1)
	await ticks(38)
	check(p.data.grown and p.data.rain>3.9,"Growth after a stable aim")
	await go(Vector3(-25,0,42.59),0,0.11)
	await target("cucumber")
	check(game.diary.state.bag.get("黄瓜",0)==0,"Too high")
	key(KEY_SPACE,true)
	await ticks(21)
	await target("cucumber")
	key(KEY_SPACE,false)
	check(game.diary.state.bag.get("黄瓜",0)==1,"Jump to pick the cucumber")
	await ticks(80)
	await go(spot,PI,0.39)
	p.state="rain"
	game.locked="pond"
	tap(KEY_3)
	await ticks(37)
	check(p.data.cool_cup and not s.crater.data.cool,"Rain isn't coolant")
	await go(Vector3(-30.5,0,46.62),PI,0.35)
	await target("wet_cloth")
	check(s.crater.data.cloth and not s.crater.data.cool,"Damp cloth available for pit")
	check(game.diary.state.total==0,"No passive rewards")
	game.free()
	finished = true
