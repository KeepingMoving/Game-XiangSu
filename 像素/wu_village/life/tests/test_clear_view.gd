extends "play_case.gd"

# 无头驱动不保存 MultiMesh 实例矩阵。记录与正式地图同一批方块，检查建模位置。
class GardenProbe extends "res://wu_village/world/landscape/block_batch.gd":
	var crop_centers:Array[Vector3]=[]
	func _init(base:Node3D)->void:
		super(base)
	func box(at:Vector3,_dimensions:Vector3,_paint:Color,_turn:=Basis.IDENTITY)->void:
		crop_centers.append(at)

func exercise()->void:
	await start_life()
	var tmp=Node3D.new()
	var m=GardenProbe.new(tmp)
	var g=game.street.Garden.new(m,RandomNumberGenerator.new())
	g.rand.seed=227
	g.crops(Vector3(-12.3,0,2.4),6,game.street.yard_rows)
	var cursor:int=g.rand.state
	var legacy=GardenProbe.new(tmp)
	g=game.street.Garden.new(legacy,RandomNumberGenerator.new())
	g.rand.seed=227
	g.crops(Vector3(-12.3,0,2.4),6)
	check(cursor==g.rand.state and legacy.crop_centers.size()==421,"保留旧玩法的全部地垄和后续树木")
	tmp.free()
	var e=game.sites.home.extras
	var wrong:=0
	var farmer:=0
	for at in m.crop_centers:
		if at.y<0.1: continue
		if at.x<0: farmer+=1
		for p:Vector3 in [e.SPOTS.D04,e.FISH_AT]:
			if Vector2(at.x-p.x,at.z-p.z).length()<1.11: wrong+=1
	check(wrong==0 and farmer>=60,"月亮水缸、鱼篓不能长进庄稼，剩下的田还留在院里 "+str([wrong,farmer]))
	var eye=game.eye
	var ratio:float=720.0/root.get_visible_rect().size.y
	var main:Vector2=eye.screen(game.feet+Vector3.UP*1.59)
	var paper:Vector2=eye.screen(game.focus.spots.paper.p)
	check(game.focus.target=="paper" and (paper.x-main.x)*ratio>=83.0,"入村能直接看报纸")
	for place in [Vector3(6.7,0,6.4),Vector3(6.04,0,5.55),Vector3(5.38,0,6.10)]:
		await go(place,0,0.14)
		await ticks(54)
		main=eye.screen(game.feet+Vector3.UP*1.59)
		paper=eye.screen(game.focus.spots.paper.p)
		var face:Vector2=eye.screen(game.people.all[1].p+Vector3.UP*1.26)
		print("Read at ",place," face ",face," paper ",paper," main ",main)
		check(absf(face.x-main.x)*ratio>88.0 and absf(paper.x-main.x)*ratio>78.0,"从侧面也要看见报纸和吴大爷")
		if game.focus.accessible(game.feet,"paper"):
			point(game.focus.spots.paper.p)
			await ticks(5)
			check(game.focus.target=="paper","看得见就能瞄准报纸")
	await go(Vector3(5.25,0,6.21))
	key(KEY_D,true)
	var last:Vector3=eye.position
	var spike:=0.0
	for i in 28:
		await ticks(1)
		spike=maxf(spike,last.distance_to(eye.position))
		last=eye.position
	key(KEY_D,false)
	print("Shoulder travel peak ",spike)
	check(spike<0.24,"换肩平滑")
	tap(KEY_V)
	await ticks(4)
	check(eye.mode=="first" and not game.sites.people.visitor.visible,"可切第一人称")
	tap(KEY_C)
	await ticks(3)
	check(eye.overview,"可切全院")
	game.free()
	finished=true
