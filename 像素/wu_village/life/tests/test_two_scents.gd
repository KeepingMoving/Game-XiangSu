extends "play_case.gd"
const Dog=preload("../activities/pond/dog.gd")
const Ledger=preload("../domain/diary.gd")

class Fork:
	func near(p:Vector3)->Vector3:
		return p
	func route(a:Vector3,b:Vector3)->PackedVector3Array:
		if b.z>5: return PackedVector3Array()
		if b.x<0: return PackedVector3Array([a,Vector3(0,0,-4.9),b])
		return PackedVector3Array([a,b])

func exercise()->void:
	var dog=Dog.new(Ledger.new(""),Fork.new())
	var d:Dictionary=dog.data
	d.at=Vector3.ZERO
	d.wait=0
	d.scent=Vector3(-2,0,0)
	d.side_scent=Vector3(6,0,0)
	dog.step(0.02,Vector3.ZERO)
	check(d.path.size()>=2 and d.path[-1]==d.side_scent,"先选可走的六米，不能隔墙选直线两米")
	check(d.at==Vector3.ZERO and d.sniff,"先竖耳，再迈步")
	if not d.has("nose"):
		check(false,"有两个味道时需要稳定的目标")
		finished=true
		return
	d.scent=Vector3(5.001,0,0)
	dog.step(0.21,Vector3.ZERO)
	check(d.nose=="side_scent","差不到一米不抢")
	d.scent=Vector3(5.0,0,0)
	dog.step(0.05,Vector3.ZERO)
	check(d.nose=="scent","整一米换目标")
	d.scent=Vector3.INF
	dog.step(0.001,Vector3.ZERO)
	check(d.nose=="side_scent","移除当前来源后立即反应")
	d.side_scent=Vector3.INF
	dog.step(0.001,Vector3.ZERO)
	check(not d.sniff and d.nose=="","撤走全部气味，恢复巡游")
	d.at=Vector3.ZERO
	d.scent=Vector3(0,0,6)
	d.side_scent=Vector3(12.01,0,0)
	dog.step(0.25,Vector3.ZERO)
	check(not d.sniff,"没路和十二米外都不选")
	d.at=Vector3.ZERO
	d.wait=0
	d.side_scent=Vector3(12,0,0)
	dog.step(0.25,Vector3.ZERO)
	check(d.sniff and d.nose=="side_scent","十二米边界")
	dog.guard()
	dog.step(0.5,Vector3(2,0,3))
	check(d.follow and not d.sniff and d.nose=="","把风优先")
	var slot:="user://two_scents_"+str(Time.get_ticks_usec())
	await start_life(slot)
	dog=game.sites.pond.dog
	await go(Vector3(-29.78,0,42.37),PI,0.39)
	await target("scent")
	await target("other_scent")
	check(dog.data.scent.is_finite() and dog.data.side_scent.is_finite(),"两处都可放下")
	game.diary.save()
	game.free()
	await ticks(4)
	await start_life(slot)
	dog=game.sites.pond.dog
	check(dog.data.scent.is_finite() and dog.data.side_scent.is_finite(),"重进保留两处味道")
	await go(Vector3(-29.78,0,42.37),PI,0.39)
	await target("scent")
	check(not dog.data.scent.is_finite() and dog.data.side_scent.is_finite(),"可以各自收回")
	dog.data.at=Vector3(-30,0,42)
	dog.data.path=PackedVector3Array()
	dog.data.wait=0
	for i in 85: dog.step(1.0/60,game.feet)
	check(not dog.data.side_scent.is_finite() and dog.data.owner=="dog" and dog.data.wait>0,"蹲在干地吃梢，原蔗仍可接")
	game.free()
	finished=true
