extends "play_case.gd"
func exercise() -> void:
	var slot:="user://home_toys_"+str(Time.get_ticks_usec())
	await start_life(slot)
	var h=game.sites.home
	var e=h.extras
	var d=game.diary
	await go(Vector3(-14,0,13.1))
	for id in ["E01","E02","E03","E04","E08","E13","E14","E15"]:
		d.settle("event",id,["心里有数","牵线搭桥"])
	for i in range(1,9):
		var id:="D%02d"%i
		d.state.owned[id]=1
		h.decorate(id)
	await ticks(4)
	if not e.has_method("shaded") or not e.has_node("PlacedD07/Peach"):
		check(false,"车轮旁边找得到样果，竹帘和水缸有投影")
		game.free()
		finished=true
		return
	var total: int=d.state.total
	await go(e.SPOTS.D01+Vector3(0,0,1.73))
	await target("use_D01")
	await ticks(45)
	check(e.shaded(e.SPOTS.D01) and e.umbra.visible,"翻到另一面，阴影随帘落下")
	await go(e.SPOTS.D04+Vector3(0,0,1.45),0,0.41)
	await target("use_D04")
	await ticks(77)
	check(not e.projection.visible,"晃动的月亮水缸没有投影")
	await ticks(53)
	check(e.projection.visible and absf(e.projection.rotation.y-PI/4)<0.06,"月影在两秒后落上地面")
	h.decorate("D04")
	await ticks(6)
	check(not e.projection.visible,"收起即停")
	h.decorate("D04")
	await go(Vector3(-16.63,0,8.6),PI/2,0.25)
	key(KEY_W,true)
	await ticks(18)
	key(KEY_W,false)
	await ticks(4)
	check(e.data.wind>1.55,"走进门帘自动送风")
	await go(e.SPOTS.D07+Vector3(0,0,1.45),0,0.39)
	var fruit=e.get_node("PlacedD07/Peach")
	var young:float=fruit.scale.x
	await target("use_D07")
	await ticks(55)
	check(e.data.age==7 and fruit.scale.x>young+0.15,"样果有实际大小变化")
	await go(e.SPOTS.D08+Vector3(0,0,1.23),0,0.39)
	var old:float=e.wheel.rotation.y
	await target("use_D08")
	await ticks(60)
	check(absf(angle_difference(e.wheel.rotation.y,old))>0.68,"转动一格")
	check(total==d.state.total and d.state.day==1 and d.state.elapsed<14,"样果不改世界时间、账本")
	h.sleep()
	await ticks(8)
	check(e.data.age==1,"过一日样果前进一天")
	game.free()
	finished=true
