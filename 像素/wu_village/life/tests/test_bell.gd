extends "play_case.gd"
const Press=preload("../controls/press.gd")
func exercise() -> void:
	var meter:=Press.new()
	for test in [[0.13,"tap"],[0.219,"tap"],[0.41,"tap"],[0.599,"tap"],[0.600,"hold"],[1.30,"hold"]]:
		meter.start(KEY_E,"bell")
		meter.advance(test[0])
		check(meter.finish(KEY_E,"bell")==test[1] and meter.finish(KEY_E,"bell")=="","同次按放只响一声 "+str(test[0]))
	meter.start(KEY_E,"old2")
	meter.advance(0.6)
	check(meter.finish(KEY_E,"old2")=="","不改翻找长按门槛")
	await start_life()
	var s=game.sites.soup
	await go(s.DOT+Vector3.BACK*1.1,0,0.33)
	await target("bell")
	await target("bell")
	check(s.data.turns==1,"响铃后的一秒内不能连续敲")
	if not s.get("lineup"):
		check(false,"金梳领队")
		game.free()
		finished=true
		return
	var q=s.lineup
	await ticks(56)
	check(absf(angle_difference(s.guests.feather.rotation.y,PI/2))<0.02,"短按带领队转九十度")
	await target("bell")
	check(q.egg.visible and s.data.turns==2 and q.echoes[0].visible and not q.echoes[1].visible,"蛋只在第二声出现")
	var origin: Vector3=q.egg.position
	await ticks(67)
	check(origin.distance_to(q.egg.position)>1.22,"滚下板去")
	await target("bell")
	await ticks(101)
	check(q.crowd_in_lane() and s._human(s.START,s.END),"第三声把队伍叫进通道")
	point(game.focus.spots.bell.p)
	await ticks(3)
	key(KEY_E,true)
	await ticks(40)
	key(KEY_E,false)
	await ticks(15)
	check(s.data.turns==4 and q.echoes[0].visible and q.echoes[1].visible,"0.6 秒收队响两圈")
	await ticks(120)
	check(not q.crowd_in_lane() and not s._human(s.START,s.END),"小鸡走到墙根，让开汤路")
	var n: int=s.data.turns
	s.pulse(s.guests.feather.position+Vector3.RIGHT*8.01)
	check(s.data.turns==n,"八米外不响应")
	s.pulse(s.guests.feather.position+Vector3.RIGHT*8.0)
	check(s.data.turns==n+1,"八米整能听见")
	check(game.diary.state.total==0 and not s.data.done,"有队伍和鸡蛋也不会自动交付")
	game.free()
	finished=true
