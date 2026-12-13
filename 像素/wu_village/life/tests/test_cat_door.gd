extends "play_case.gd"
func exercise() -> void:
	await start_life()
	var t=game.sites.tour
	check(t.station.has("N04"),"摊摊面前有猫门")
	if not t.station.has("N04"):
		game.free()
		finished=true
		return
	var b=t.station.N04
	var cat=t.actors.N04
	var p:Vector3=b.GATE+Vector3(0,0,0.83)
	await go(p,0,0.29)
	var ray:=PhysicsRayQueryParameters3D.create(b.GATE+Vector3(0,0.93,0.61),b.GATE+Vector3(0,0.93,-0.55),1)
	var space: PhysicsDirectSpaceState3D=game.get_world_3d().direct_space_state
	check(not space.intersect_ray(ray).is_empty(),"帘子没拉开")
	var front:=PhysicsRayQueryParameters3D.create(b.GATE+Vector3(0,1.84,0.56),b.GATE+Vector3(0,1.84,-0.56),1)
	var rail:=PhysicsRayQueryParameters3D.create(b.GATE+Vector3(1.5,0.76,0.61),b.GATE+Vector3(1.5,0.76,-0.51),1)
	check(not space.intersect_ray(rail).is_empty(),"篱笆侧面保持实体")
	check(not space.intersect_ray(front).is_empty(),"放下的布帘挡住门洞上沿")
	await target("thread")
	await target("untie_cat")
	check(not b.busy("N04"),"临时反悔可抽回绳头")
	await target("thread")
	await ticks(41)
	check(cat.position.distance_to(b.START)<0.1,"冷垫不会诱它穿缝")
	await go(b.GATE+Vector3(1.11,0,-1.32),PI*0.52,0.43)
	await target("sun_mat")
	await ticks(44)
	check(b.busy("N04") and b.width()<=b.GAP and not b.state.open,"挤到原箱一半以下进门")
	await ticks(78)
	check(b.state.status=="snooze" and b.width()>b.GAP and cat.position.distance_to(b.MAT)<0.17,"箱子复原，在晒垫上睡着")
	check(cat==game.sites.home.seats.guest.N04 and cat!=game.sites.home.seats.guest.G01,"两位客人没有互换")
	await go(b.GATE+Vector3(-1.0,0,-1.05),-PI*0.69,0.37)
	await target("lift_cord")
	await ticks(53)
	check(b.state.open and space.intersect_ray(ray).is_empty(),"纸箱带来的绳子可以拉起帘")
	check(space.intersect_ray(front).is_empty() and not space.intersect_ray(rail).is_empty(),"拉开后过梁下够一个人，篱笆侧面保持实体")
	await go(b.GATE+Vector3(0,0,0.97),0.0,0.19)
	key(KEY_W,true)
	await ticks(25)
	key(KEY_W,false)
	check(game.feet.z<b.GATE.z-0.29,"从额外开出的通路通过")
	await go(b.GATE+Vector3(1.01,0,-1.13),PI*0.47,0.37)
	await target("sun_mat")
	await ticks(120)
	check(b.state.status=="idle" and cat.position.distance_to(b.START)<0.1 and b.state.open,"挪开日头，醒来回到另一边")
	check(game.diary.state.receipts.is_empty(),"不会多拿工分")
	game.free()
	finished=true
