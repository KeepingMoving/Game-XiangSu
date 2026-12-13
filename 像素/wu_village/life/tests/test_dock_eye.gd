extends "play_case.gd"

func exercise() -> void:
	await start_life()
	var p=game.sites.people
	var cam=game.eye
	await go(Vector3(-30,0,44.66),PI,-0.05)
	await ticks(42)
	var head: Vector3=p.actors[2].position+Vector3.UP*1.46
	var body: Vector3=game.feet+Vector3.UP*1.27
	var miss: float=Geometry3D.get_closest_point_to_segment(head,cam.position,body).distance_to(head)
	var before: float=game.sites.pond.uncle.data.line
	print("DOCK: camera ",cam.position," uncle ",head," body ",body," margin ",miss)
	check(miss>0.68,"三人称跟随时斗笠没有挡住背包和钓台")
	check(p.actors[2].visible and p.actors[2].get_node("Shoulders").collision_layer==8,"二叔仍在钓台")
	var step: Vector3=cam.position
	var biggest:=0.0
	for frame in 130:
		cam.yaw=PI-0.011*frame
		await ticks(1)
		biggest=maxf(biggest,cam.position.distance_to(step))
		step=cam.position
	print("turning ",biggest)
	check(game.sites.pond.uncle.data.line>before,"镜头移开，鱼线仍在走")
	check(biggest<0.24,"转身相机连续")
	tap(KEY_V)
	await ticks(5)
	check(cam.mode=="first" and cam.position.distance_to(game.feet+Vector3.UP*cam.GAZE)<0.005,"切第一人称保持眼高")
	tap(KEY_C)
	await ticks(3)
	check(cam.mode=="yard" and cam.position.y>28.9,"全院观察不受影响")
	game.free()
	finished=true
