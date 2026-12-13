extends "play_case.gd"
## E03 院内光路。只挪遮布也能看见人靠近，第一下探头不提前结算。
func exercise() -> void:
	var hold=preload("../activities/stories/conditions.gd").new(60)
	check(not hold.shade(0.799,9.0) and not hold.shade(0.80,0.499),"掐住半秒边界")
	check(hold.shade(0.80,0.001) and hold.shade(0.60,0.3),"整半秒坐下，六成不走")
	check(not hold.shade(0.599,0.01) and not hold.shade(0.79,1.0),"退回后重新找足八成")
	await start_life()
	var m=game.sites.movie
	await go(Vector3(76,0,-77),0,0.28)
	var origin:Vector3=m.guest.position*Vector3(1,0,1)
	var seat:Vector3=m.SEAT*Vector3(1,0,1)
	check(origin.distance_to(seat)>0.40,"亮处抱杯，不先站在最暗处")
	await target("clip")
	await ticks(21)
	var test:Vector3=m.guest.position*Vector3(1,0,1)
	check(test.distance_to(origin)<0.13,"半秒之前只试探")
	await ticks(34)
	check((m.guest.position*Vector3(1,0,1)).distance_to(seat)<0.035 and not m.data.done,"移到影子里，未看清")
	await target("clip")
	await ticks(28)
	check((m.guest.position*Vector3(1,0,1)).distance_to(origin)<0.045,"解夹回到原处")
	var gear:Dictionary=game.sites.skills.data
	gear.shade_at=seat
	gear.shade=9.0
	await ticks(48)
	check((m.guest.position*Vector3(1,0,1)).distance_to(seat)<0.035,"本事也能让水母安心")
	gear.shade_at=seat+Vector3.LEFT*1.315
	await ticks(17)
	check((m.guest.position*Vector3(1,0,1)).distance_to(seat)<0.035,"约68%保留原位")
	gear.shade_at=seat+Vector3.LEFT*1.425
	await ticks(26)
	check((m.guest.position*Vector3(1,0,1)).distance_to(origin)<0.045,"低于60%离开")
	gear.shade=0.0
	await target("screen")
	await target("pinhole")
	await target("clip")
	await ticks(59)
	check(m.image.visible and not m.data.done,"光路接通")
	var blocker=preload("../scenery/shapes.gd").body(m,m.LENS.lerp(m.SCREEN,0.53),Vector3(0.42,1.5,0.16),3)
	await ticks(6)
	check(not m.image.visible and m.timer.steps==0,"遮幕立即熄灭且从头计时")
	blocker.queue_free()
	await ticks(111)
	check(not m.data.done,"光路恢复，不能续旧秒数")
	await ticks(17)
	check(m.data.done,"暗处完整看两秒")
	game.free()
	finished=true
