extends "play_case.gd"
## 五个挂点来自实际村庄。站在同一屋檐下看见和接住的，必须是同一份。
func exercise() -> void:
	var save:="user://p1_landmarks_"+str(Time.get_ticks_usec())
	await start_life(save)
	var sq=game.sites.square
	var k=game.sites.delivery
	var p=game.sites.pond
	var m=game.sites.market
	var models: Dictionary={"pomelo":sq.cat,"dog":p.dock.animal,"lotus":k.view.leaf,"whale":k.view.whale,"trike":m.bike}
	for id in models:
		var n=models[id]
		check(n.get_script()!=null and n.get_script().resource_path.ends_with("/companions/"+id+".gd"),"正式老槐庄模型 "+id)
	if failures>0:
		game.free()
		finished=true
		return
	var dog=p.dock.animal
	for i in 30:
		check(dog.mouth.global_position.distance_to(p.dock.cane.global_position)<0.025,"蔗随着大黄歪头")
		await ticks(1)
	check(sq.cat.get_node_or_null("Claw")!=null and sq.cat.position.distance_to(sq.reader.socket("nest").global_position)<0.04,"阿柚嵌在卷心")
	await go(Vector3(23,0,-6.3))
	await target("tray")
	var pt:=point(k.bowls[1].position)
	mouse(pt,true)
	await ticks(19)
	mouse(pt,false)
	await ticks(19)
	tap(KEY_SPACE)
	await ticks(5)
	check(k.state=="cat" and sq.cat.mouth.global_position.distance_to(k.view.food.global_position)<0.02,"同一颗在猫嘴")
	tap(KEY_R)
	await go(Vector3(-30,0,44.91))
	await ticks(10)
	check(k.view.whale.mouth.global_position.distance_to(k.Flight.MOUTH)<0.04,"鲸鱼真正张嘴的地方就是水杯落点")
	check(k.view.leaf.global_position.distance_to(k.data.leaf-Vector3.UP*0.15)<0.08,"弹跳面与荷叶同处")
	await go(Vector3(71.68,0,-33.17))
	var parked: Vector3=m.bike.position
	await target("trike")
	check(m.bike.position.distance_to(parked)<0.05,"坐上车时车没有瞬移")
	check(not game.sites.people.visitor._bench.visible,"三轮车自带车座")
	for i in 2:
		var at: Vector3=m._grips.to_global(Vector3(-0.286+0.572*i,0.09,0.024))
		var hand=game.sites.people.visitor.socket(["hand_l","hand_r"][i])
		check(at.distance_to(hand.global_position)<0.05,"第 %d 只手已握住车把"%i)
	var phase: float=m.bike.wheels[0].rotation.x
	key(KEY_W,true)
	await ticks(15)
	check(absf(angle_difference(phase,m.bike.wheels[0].rotation.x))>0.1,"骑车车轮转")
	key(KEY_D,true)
	await ticks(12)
	key(KEY_D,false)
	key(KEY_W,false)
	await ticks(6)
	tap(KEY_E)
	await ticks(9)
	var heading: float=m.bike.rotation.y
	var where: Vector3=m.bike.position
	check(not game.controls.driving and game.feet.distance_to(where)>1.04,"下车停在路边")
	game.change_focus(false)
	game.free()
	await ticks(2)
	await start_life(save)
	m=game.sites.market
	check(absf(angle_difference(heading,m.bike.rotation.y))<0.02 and m.bike.position.distance_to(where)<0.05,"重进车头和车身仍在原处")
	game.free()
	finished=true
