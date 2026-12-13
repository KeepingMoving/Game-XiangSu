extends "play_case.gd"
## 检查时钟走在主角前面时乡亲能否沿门槛进出，不以瞬移或回家文字代替。
const ROOMS := [0,3,5,4,6,2,17,46,53,37,13,54,42,25,40,15,11,23,33,38,10,7]
var slot := "user://neighbors_night_"+str(Time.get_ticks_usec())
var far_away := Vector3(93,0,-21)
var entered := {}
var exited := {}
var rests := {}
var overlap := 0
var too_fast := 0
var blocked := 0
var sweep := PhysicsShapeQueryParameters3D.new()

func clear(a: Vector3,b: Vector3) -> bool:
	sweep.transform = Transform3D(Basis.IDENTITY,a+Vector3.UP*0.84)
	sweep.motion = b-a
	var space = game.get_world_3d().direct_space_state
	return space.intersect_shape(sweep,1).is_empty() and space.cast_motion(sweep)[0]>=0.9999

func advance(seconds: float) -> void:
	var d = game.diary
	var folk = game.people
	for i in roundi(seconds*4):
		var before := {}
		for n in folk.all: before[n]=folk.all[n].p
		d.advance(0.25)
		folk.step(0.25,far_away)
		for n in folk.all:
			var r: Dictionary=folk.all[n]
			var h: Dictionary=game.sites.doors.rooms[ROOMS[n]]
			if before[n].distance_to(r.p)>0.60: too_fast+=1
			if r.p.distance_to(h.entry)<0.51:
				var lateral: Vector3 = (r.p-h.entry).cross(h.face)
				if lateral.length()>0.02: blocked+=1
				if d.phase()==2: entered[n]=true
				if d.phase()==0: exited[n]=true
			if h.rect.has_point(Vector2(r.p.x,r.p.z)) and r.act=="rest":
				rests[n]=r.p
			# 门槛外侧格心在旧占地的缓冲带里。按厘米检查正门中线和实墙，不用整格近似可通行。
			if not game.paths.walkable(r.p) or r.p.distance_to(h.entry)<1.35:
				var off: Vector3 = r.p-h.entry
				var centerline: bool = absf(off.dot(h.face))<=1.68 and (off-h.face*off.dot(h.face)).length()<0.025
				var on_route: bool = game.paths.walkable(r.p) or centerline or h.rect.has_point(Vector2(r.p.x,r.p.z))
				if not on_route or not clear(before[n],r.p):
					blocked+=1
					if blocked<5: print("blocked ",n," ",r.p," entry ",h.entry," ",r.task)
			if i%5: continue
			for m in range(1,n):
				if r.p.distance_to(folk.all[m].p)<0.84: overlap+=1

func exercise() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.36
	capsule.height = 1.58
	sweep.shape = capsule
	sweep.collision_mask = 1
	await start_life(slot)
	await go(far_away)
	game.diary.advance(1750.0)
	advance(369.0)
	check(entered.size()==21 and rests.size()==21,"暮归 21 户进门并歇脚 "+str(entered.keys()))
	if rests.size()<21:
		game.free()
		finished=true
		return
	for i in range(1,22):
		var r=game.people.all[i]
		check(r.p==rests[i] and r.act=="rest" and game.people.location(i).contains("歇"),"在住处落脚 "+str(i))
	game.change_focus(false)
	game.free()
	await start_life(slot)
	for i in range(1,22): check(game.people.all[i].p==rests[i],"夜里读档 "+str(i))
	var aunt=game.people.all[4]
	check(game.people.assign(4,"soup",Vector3(30,0,-12),"临时端一碗","serve"),"屋里能应约")
	advance(4.0)
	check(aunt.owner=="soup" and aunt.p.distance_to(rests[4])<10 and aunt.p!=rests[4],"从门口出发")
	game.people.release(4,"soup")
	advance(28.0)
	check(aunt.p.distance_to(rests[4])<0.12,"取消后回来")
	advance(128.0)
	check(exited.size()==21 and game.diary.state.day==2,"天亮各自从家出发 "+str(exited.keys()))
	check(not too_fast and not blocked and not overlap,"走路线不穿墙不闪现不叠人 %s %s %s"%[too_fast,blocked,overlap])
	check(game.diary.state.receipts.is_empty(),"旁观没有工分")
	game.free()
	finished=true
