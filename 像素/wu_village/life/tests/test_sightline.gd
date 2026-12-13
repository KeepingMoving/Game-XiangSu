extends "play_case.gd"
## 靠墙时相机不能再向外退。只有主角正挡在确定的目标和相机之间才透出物件。
func exercise() -> void:
	await start_life()
	var person=game.sites.people
	var scene=game.sites.tour.station.G33
	var ladder=game.find_child("TowerSteps",true,false)
	check(ladder!=null and ladder.material_override is ShaderMaterial,"水塔梯子也能让出近镜头")
	var steps:=[[Vector3(80.91,0,-78.49),0.15,0.26],[Vector3(80.35,0,-78.11),-0.27,0.28]]
	for row in steps:
		await go(row[0],row[1],row[2])
		await ticks(21)
		point(game.focus.spots.tile.p)
		await ticks(34)
		check(game.focus.target=="tile" and game.focus.revealed(),"近处瓦片可以用")
		var centre: Vector2=game.eye.screen(scene.slab.position)
		var chest: Vector2=game.eye.screen(game.feet+Vector3.UP*1.32)
		var overlap: float=absf(centre.x-chest.x)*720.0/root.get_visible_rect().size.y
		var peeking: bool=person.has_method("showing_target") and person.showing_target()
		print("tile overlap ",overlap," opening ",peeking)
		check(overlap>86 or peeking,"能看到正在对准的瓦")
		check(person.visitor.visible,"保持第三人称")
		tap(KEY_P)
		await ticks(2)
		check(game.photo and not person.showing_target(),"拍照时不留穿透效果")
		tap(KEY_P)
		await ticks(14)
		tap(KEY_V)
		await ticks(16)
		check(not person.visitor.visible and (not person.has_method("showing_target") or not person.showing_target()),"第一人称不做第二次遮罩")
		tap(KEY_V)
		await ticks(7)
	await go(game.diary.START)
	point(game.focus.spots.paper.p)
	await ticks(46)
	check(not person.has_method("showing_target") or not person.showing_target(),"开场仍然看得到背包")
	game.free()
	finished=true
