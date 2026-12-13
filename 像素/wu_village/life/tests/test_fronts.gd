extends "play_case.gd"
func exercise()->void:
	await start_life()
	var t=game.sites.tour
	var face: Dictionary = t.Roster.HEIGHT
	var cam=game.eye
	var ratio: float=720/root.get_visible_rect().size.y
	for id in t.actors:
		await go(t.approach(id),t.yaw(id),0.184)
		await ticks(50)
		var pos: Vector3=t.actors[id].position
		var eye: Vector3=pos+Vector3.UP*face[id]
		var body: Vector3=game.feet+Vector3.UP*1.21
		var space: float=absf(cam.screen(body).x-cam.screen(eye).x)*ratio
		print(id," visible gap ",space,"  ",game.feet," camera ",cam.position)
		check(cam.in_wall or space>85,"从正面看得见同伴 "+id)
		check(cam.visible_at(eye),"眼睛在画面里 "+id)
		point(eye)
		await ticks(12)
		check(game.focus.target=="chat_"+id,"直接选中同伴 "+id)
		for coord in game.sites.market.FAVORS.values():
			check((pos-coord[1]*Vector3(1,0,1)).length()>1,"手边留出取物空间 "+id)
		if id=="G09":
			for canopy in game.sites.school.canopies:
				var at: Vector3=canopy.position+Vector3.UP*2.25
				var miss: Vector3=Geometry3D.get_closest_point_to_segment(at,cam.position,eye)-at
				check(Vector2(miss.x,miss.z).length()>1.26 or absf(miss.y)>0.7,"别让大伞遮住周末")
	game.free()
	finished=true
