extends "play_case.gd"
## 旅客从事件到饭桌只允许同一个实体。进到近景后按世界时间动起来。
func exercise() -> void:
	await start_life()
	var all=game.sites.home.seats.guest
	var expected: Array=["G03","G05","G06","G11","G17","G21","G22","G24","N05","N06","N07"]
	for id in expected:
		var actor: Node3D=all[id]
		check(actor.get_meta("visitor_id","")==id and actor.has_node("Model"),"外场接入 "+id)
		if actor.has_node("Model"):
			var model: Node3D=actor.get_node("Model")
			await go(Vector3(actor.global_position.x,0,actor.global_position.z+1.7))
			var size: float=model.scale.y
			await ticks(16)
			check(not is_equal_approx(size,model.scale.y),"来客会动 "+id)
	check(game.sites.parking.mirror.get_meta("visitor_id","")=="G13","咔嚓")
	var copies: Dictionary={}
	for n in game.find_children("*","Node3D",true,false):
		if not n.has_meta("visitor_id"): continue
		var id: String=n.get_meta("visitor_id")
		check(not copies.has(id),"复制 "+id)
		copies[id]=n
	var tour: Dictionary=game.sites.tour.Roster.NAMES
	check(tour.size()==10 and copies.size()==22,"原有12位，再加村小与旅行团10位")
	var legacy:=0
	for id in copies:
		if id in tour: check(game.sites.tour.actors[id]==copies[id],"沿用本人 "+id)
		else: legacy+=1
	check(legacy==12,"保留原来的12位")
	game.free()
	finished=true
