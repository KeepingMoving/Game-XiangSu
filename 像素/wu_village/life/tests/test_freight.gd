extends "play_case.gd"
var shop
func arrive(p:Vector3) -> void:
	shop.data.vehicle=p
	await go(p+Vector3(0.09,0,1.43),0,0.24)
	await ticks(5)

func exercise() -> void:
	var dir:="user://cargo_"+str(Time.get_ticks_usec())
	await start_life(dir)
	shop=game.sites.market
	await arrive(shop.GARAGE)
	check(game.focus.spots.has("boot"),"车斗可以管理")
	if not game.focus.spots.has("boot"):
		game.free()
		finished=true
		return
	var b=shop.boot
	var home=game.sites.home
	for a in [[0,3,true],[0,4,false],[1,1,true],[1,2,false],[2,0,true],[2,1,false],[3,0,false],[-1,1,false]]:
		check(b.fits(a[0],a[1])==a[2],"载量 "+str(a))
	# 实物来源是三个顺手帮忙，测装车、鹅叼取冲突、读档、取件和交还。
	var issued:={}
	for tag in ["cooler","pins","dozen"]:
		var pt:Vector3=shop.FAVORS[tag][1]
		pt.y=0
		await go(pt+Vector3.BACK*1.24)
		await target("favor_"+tag)
		issued[tag]=game.item().uid
		await arrive(shop.GARAGE)
		await target("boot")
		check(game.ui.page=="load","打开车斗")
		tap(KEY_1)
		await ticks(6)
		check(game.item().is_empty() and b.carries(tag),"装入原物 "+tag)
		await go(pt+Vector3.BACK*1.24)
		check(not game.focus.spots.has("favor_"+tag) and not shop._scattered[tag].visible,"原地没有复制 "+tag)
		shop.helpers.feed()
		await ticks(60)
		check(not game.item().has("task") and shop.helpers.page.bring!=tag,"鹅不能叼走车上物品")
		shop.data.geese=0
		await ticks(4)
	check(b.contents.cargo.size()==3 and b.display.size()==3,"三件都在车斗里")
	await arrive(shop.GARAGE)
	await target("trike")
	check(game.controls.driving,"满载允许借车")
	key(KEY_W,true)
	await ticks(19)
	key(KEY_W,false)
	await ticks(4)
	tap(KEY_E)
	await ticks(9)
	var stopped:Vector3=shop.bike.position
	check(stopped.distance_to(shop.GARAGE)>2.6,"开出去")
	game.change_focus(false)
	game.free()
	await ticks(5)
	await start_life(dir)
	shop=game.sites.market
	b=shop.boot
	check(b.contents.cargo.size()==3 and shop.bike.position.distance_to(stopped)<0.02,"三件随原车原地读回")
	for tag in issued:
		await arrive(stopped)
		await target("boot")
		tap(KEY_1)
		await ticks(5)
		check(game.item().get("uid","")==issued[tag] and not b.carries(tag),"手上拿回同一件 "+tag)
		var pt:Vector3=shop.FAVORS[tag][1]
		pt.y=0
		await go(pt+Vector3(-1.45,0,1.25))
		await target("handoff")
	check(game.diary.state.total==9 and b.contents.cargo.is_empty(),"交到三只不同托盘才付款")
	game.free()
	finished=true
