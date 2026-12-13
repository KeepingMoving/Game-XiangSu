extends "play_case.gd"
## 旅客抵近正前方的工作点时，第三人称要留出一条视线。举起手时锁住这次取景。
func exercise() -> void:
	await start_life()
	var eye = game.eye
	for n in [3,7,8,16,21]:
		var r: Dictionary = game.people.all[n]
		var at: Vector3 = r.p+Vector3(0.9,0,2.64)
		await go(at)
		await ticks(40)
		var neck: Vector3 = r.p+Vector3.UP*1.39
		var player: Vector3 = game.feet+Vector3.UP*1.39
		var delta: float = absf(eye.screen(neck).x-eye.screen(player).x)*720.0/root.get_visible_rect().size.y
		print(n,"   ",delta,"px actual feet ",game.feet," camera ",eye.position)
		check(eye.in_wall or (eye.visible_at(neck) and delta>86.0),"背包没有挡住 "+game.people.title(n))
	await go(Vector3(-15.1,0,27.64))
	await ticks(45)
	var current: Vector3=eye.position
	var peak:=0.0
	for j in 75:
		eye.yaw+=0.0095
		await ticks(1)
		peak=maxf(peak,current.distance_to(eye.position))
		current=eye.position
	check(peak<0.24,"连续转身 "+str(peak))
	eye.steady=true
	var previous: float=eye._shoulder
	for i in 22:
		eye.track(Vector3(6.7,0,6.4),1.0/60)
	check(eye._shoulder==previous,"举起时锁肩")
	game.free()
	finished=true
