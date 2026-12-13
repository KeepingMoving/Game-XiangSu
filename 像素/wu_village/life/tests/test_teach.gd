extends "play_case.gd"

func exercise() -> void:
	var slot:="user://visit_five_"+str(Time.get_ticks_usec())
	await start_life(slot)
	var h=game.sites.home
	var k=game.sites.delivery
	var at:=Vector3(24.66,0,-4.05)
	await go(at)
	if not game.sites.has("lesson"):
		check(false,"路过公厨时有新客来学")
		game.free()
		finished=true
		return
	var l=game.sites.lesson
	check(l.guest==null or not l.guest.visible,"前四日不提前出现")
	for i in 3: h.sleep()
	await ticks(65)
	check(l.guest==null or not l.guest.visible,"第四天")
	h.sleep()
	await ticks(1)
	var start:Vector3=l.guest.position
	for mesh in l.guest.find_child("Rig",true,false).find_children("*","MeshInstance3D",true,false):
		var paint=mesh.mesh.surface_get_material(0)
		check(paint.vertex_color_use_as_albedo and paint.vertex_color_is_srgb,"客人的衣服有颜色")
	await ticks(455)
	check(l.guest.visible and start.distance_to(l.guest.position)>3.5 and l.guest.position.distance_to(l.MEET)<0.11,"第五天来客沿路进场")
	check(l.cue.pixel_size*60.0*649.5/l.cue.global_position.distance_to(game.eye.position)<25,"近距离气泡不能挡住鲸")
	check(game.people.all.size()==21 and game.people.passing.has("newcomer"),"单独旅客，没占乡亲名额")
	await go(l.PILE+Vector3(0,0,1.35))
	await target("lend_bowl")
	var uid:String=game.item().get("uid","")
	check(uid!="" and l.held() and not l.bowl_stack.visible,"接碗")
	game.change_focus(false)
	game.free()
	await ticks(3)
	await start_life(slot)
	l=game.sites.lesson
	k=game.sites.delivery
	check(l.held() and game.item().get("uid")==uid and not l.bowl_stack.visible,"关窗仍是这一只")
	await go(at)
	await target("teach")
	await ticks(13)
	check(l.data.pending=="端碗" and l.data.loan==uid,"练习中的碗保持原编号")
	game.change_focus(false)
	game.free()
	await ticks(3)
	await start_life(slot)
	l=game.sites.lesson
	k=game.sites.delivery
	check(l.data.pending=="端碗" and l.data.loan==uid and game.item().is_empty(),"中断也不复制练习份")
	await ticks(273)
	check(l.data.ways.has("端碗") and l.data.ways["端碗"]=="低桌","递碗后他学会往矮桌送")
	check(l.data.get("last_uid","")==uid,"这一次练习记同一只碗")
	check(k.data.eaten.is_empty() and k.data.dishes==["","",""] and game.diary.state.total==0,"他的试吃碗不填我的进度")
	await ticks(260)
	await go(at)
	tap(KEY_Q)
	var pt:=point(k.Flight.LEAF+Vector3(0.16,0,0.12))
	mouse(pt,true)
	mouse(pt,false)
	await ticks(20)
	await target("teach")
	await ticks(370)
	check(l.data.ways.get("挪叶","")=="屋檐","现场摆的荷叶确实改变练习份的去向 "+str(l.data.ways))
	await ticks(180)
	game.sites.home.visit.data.earned.H01=3
	game.sites.home.visit.data.keeps.H01=true
	await go(at)
	await target("practice_net")
	await target("teach")
	await ticks(306)
	check(l.data.ways.get("接网","")=="网兜","院中带回的网兜接住了练习份 "+str(l.data.ways))
	check(game.diary.state.total==0 and k.data.issued=="" and game.diary.state.receipts.is_empty(),"带新人只留故事")
	var count:int=l.data.ways.size()
	await go(k.SERVE)
	await ticks(86)
	check(not l.data.invited and l.guest.position.distance_to(l.MEET)>1.5 and l.data.ways.size()==count,"学完去下一处，给玩家留出位置")
	game.sites.home.sleep()
	await ticks(4)
	check(l.gift.visible,"隔日留一把刻了云的木勺")
	game.change_focus(false)
	game.free()
	await ticks(3)
	await start_life(slot)
	l=game.sites.lesson
	check(l.data.ways.size()==3 and game.diary.state.total==0 and l.gift.visible,"三种示范隔日重进仍在")
	game.free()
	finished=true
