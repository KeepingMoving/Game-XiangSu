extends "play_case.gd"
## 先看、说过话、隔天回访和读档分开。检验角色卡承诺的实物。
var slot := "user://village_returning_"+str(Time.get_ticks_usec())

func exercise() -> void:
	await start_life(slot)
	tap(KEY_TAB)
	tap(KEY_1)
	tap(KEY_8)
	tap(KEY_2)
	check(game.ui.page=="schedule" and game.ui._copy.contains("三轮") and game.ui._copy.contains("东驿"),"邮差兼差表和歇脚处")
	game.ui.dismiss()
	var life=game.sites.people
	if not "memories" in life:
		check(false,"聊天后的物件没有在村里出现")
		game.free()
		finished=true
		return
	await go(Vector3(5.16,0,6.05))
	var first=game.sites.people.memories
	check(first.nodes.size()==21 and first.active.is_empty(),"刚到村里不预发礼物")
	await target("r01")
	tap(KEY_2)
	tap(KEY_ESCAPE)
	check(game.diary.state.people.has("r01"),"和吴大爷真的说过话")
	for n in range(2,22):
		game.diary.meet("r%02d"%n,"一起喝茶")
	await ticks(4)
	check(first.active.is_empty(),"同日不算回礼")
	game.sites.home.sleep()
	await ticks(7)
	check(first.active.size()==21 and game.diary.state.people.r01.has("first_day"),"回礼逐个留在原地")
	for n in first.nodes:
		var node: Node3D=first.nodes[n]
		var id := "memory_%02d"%n
		var pos: Vector3 = first.at(n)
		await go(first.approach(n),first.yaw(n),0.25)
		check(node.visible and pos.distance_to(node.global_position)<1.61,"回礼位置 "+id)
		await target(id)
		check(game.ui.page=="kept" and game.ui._copy.contains(game.people.Roster.TALK[n][11]),"读回礼的来历 "+id)
		game.ui.dismiss()
	check(game.diary.state.total==0,"回访不送工分")
	game.diary.meet("r01","再来看报")
	game.change_focus(false)
	game.free()
	await ticks(3)
	await start_life(slot)
	await go(Vector3(-16,0,10))
	var mem=game.sites.people.memories
	check(mem.active.size()==21 and mem.nodes[1].visible and game.diary.state.people.r01.first_day==1,"重进且再见仍留最初相识的日期")
	check(game.diary.state.receipts.is_empty(),"不重复奖励")
	game.free()
	finished=true
