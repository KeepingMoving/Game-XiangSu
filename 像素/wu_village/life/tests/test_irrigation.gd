extends "play_case.gd"
## R01。用同一颗薯比干地和湿地。水走，叶子留下，土翻过以后不会被下一瓢水补出来。
func exercise() -> void:
	var slot:="user://irrigation_"+str(Time.get_ticks_usec())
	await start_life(slot)
	await go(Vector3(38,0,39.37),0,0.48)
	var pit=game.sites.crater
	if not game.focus.spots.has("roll_root"):
		check(false,"红薯坡没有滑薯与浇水")
		game.free()
		finished=true
		return
	var row=pit.row
	var pad:Node3D=row.get_node("Launcher")
	await target("roll_root")
	await ticks(84)
	check(pad.has_node("Recall") and pad.get_node("Recall").is_visible_in_tree(),"滑完以后留出收回的位置")
	check(absf(row.distance_slid()-1.0)<0.01 and not row.hit(),"干土一米")
	await target("sprinkle")
	await ticks(60)
	check(row.green()==3 and row.wet() and row.ripples.visible,"三株水亮叶高")
	await target("roll_root")
	await ticks(84)
	check(absf(row.distance_slid()-2.5)<0.01 and row.hit(),"湿土两米半，进筐")
	await target("sprinkle")
	check(row.green()==3,"同日同株不叠加")
	await go(Vector3(0,0,-5))
	game.diary.save()
	game.free()
	await ticks(3)
	await start_life(slot)
	pit=game.sites.crater
	row=pit.row
	pad=row.get_node("Launcher")
	check(row.green()==3 and row.wet() and row.hit(),"持久化浇水与落点")
	row.tick(19.4)
	check(row.wet(),"湿润不少于约二十秒")
	row.tick(0.61)
	check(not row.wet() and row.green()==3 and not row.ripples.visible,"干后保留叶子")
	await go(Vector3(38,0,39.37),0,0.48)
	await target("roll_root")
	await ticks(83)
	check(not row.hit() and absf(row.distance_slid()-1.0)<0.01,"干后复原")
	var cut:=Vector2i(37,36)
	pit.soil.dig(cut,"破铁锹")
	pit.ground.rebuild("slope")
	await target("sprinkle")
	await ticks(22)
	check(not pad.visible,"挖开后没有悬空的推板")
	check(row.green()==2 and not game.focus.spots.has("roll_root"),"挖翻的沟不能卷土重来")
	game.diary.state.day+=1
	pit.on_shift(true)
	await ticks(5)
	check(row.green()==0 and not row.wet() and game.focus.spots.has("roll_root"),"次日离区新种")
	pit.data.water[0]=true
	pit.data.open[0]=true
	pit._flow(0)
	pit.tick(0.239)
	check(pit.data.vines[0]==0,"无提前顶高")
	pit.tick(0.002)
	check(pit.data.vines[0]==1 and pit.data.vines[1]==0,"藤床五株独立起算")
	pit.tick(1.0)
	check(pit.data.vines[0]==5,"离区同样生长")
	pit.tick(18.757)
	check(pit.data.wet[0],"水沟未干")
	pit.tick(0.003)
	check(not pit.data.wet[0] and pit.data.vines[0]==5,"水干后藤梯仍可爬")
	game.free()
	finished=true
