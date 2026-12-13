extends "play_case.gd"
## 二叔用自己的竿和小木桶。看、借、用都不能替代旅客的首钓。
func exercise() -> void:
	var slot := "user://p1_second_rod_"+str(Time.get_ticks_usec())
	await start_life(slot)
	var pond=game.sites.pond
	var shadows: Array=pond.line.data.shadows.duplicate()
	await go(Vector3(-32.52,0,44.87),0,0.32)
	var seed0: int=game.diary.state.seed
	await ticks(1150)
	if not "uncle" in pond:
		check(false,"没有玩家提竿时二叔也得钓到东西")
		game.free()
		finished=true
		return
	var uncle=pond.uncle
	check(uncle.data.landed and uncle.fish.visible,"鱼落在二叔桶里")
	check(game.diary.state.seed==seed0 and pond.line.data.shadows==shadows,"二叔不取用玩家鱼影或饵")
	check(game.diary.state.receipts.is_empty() and pond.line.data.first=="","旁观不代替旅客钓获")
	await target("uncle_catch")
	check(game.ui.page=="borrow_fish" and game.ui._copy.contains("金鱼"),"可先借看")
	tap(KEY_1)
	await ticks(3)
	check(uncle.lent()=="金鱼" and not uncle.fish.visible and pond.line.data.kept.is_empty(),"借用不进永久收藏")
	check(not game.focus.spots.has("uncle_catch"),"不重复借")
	game.change_focus(false)
	game.free()
	await ticks(3)
	await start_life(slot)
	pond=game.sites.pond
	check(pond.uncle.lent()=="金鱼","保存借条")
	await go(Vector3(-14,0,12.31))
	await target("supper")
	tap(KEY_6)
	check(game.ui.page=="caught","翻鱼篓")
	tap(KEY_1)
	await ticks(3)
	check(game.sites.home.extras.data.catch_id=="金鱼" and game.hud.guide_point.is_finite(),"真的能在院里用借来的鱼来找东西")
	check(pond.line.data.first=="" and game.diary.state.receipts.is_empty(),"借鱼不加分")
	game.sites.home.sleep()
	await ticks(5)
	check(pond.uncle.lent()=="" and game.sites.home.extras.data.catch_id=="","第二天交还，收走借来的道具")
	pond.line.data.kept["金鱼"]=1
	game.sites.home.use_catch("金鱼")
	game.sites.home.sleep()
	check(game.sites.home.extras.data.catch_id=="金鱼","自己的鱼不能被收走")
	game.free()
	finished=true
