extends "play_case.gd"
## 影子仍然只沿连续阴影走。来客给出线索，团子把开伞声和雨声记在自己的瓦上。
func greet(tour,id: String,k: int) -> void:
	await go(tour.approach(id),tour.yaw(id),0.16)
	await target("chat_"+id)
	tap(k)
	tap(KEY_2)
	await ticks(12)

func exercise() -> void:
	var slot:="user://school_rest_"+str(Time.get_ticks_usec())
	await start_life(slot)
	var t=game.sites.tour
	var s=game.sites.school
	if not t.station.has("G07") or not t.station.has("G33"):
		check(false,"学校三位和水塔团子有现场道具")
		game.free()
		finished=true
		return
	var classmate=t.station.G07
	var bunny=t.station.G33
	await greet(t,"G07",KEY_1)
	await ticks(42)
	check(classmate.canopy.visible and classmate.canopy.scale.x>0.92 and s.data.safe==0,"借的伞只给本人遮阳")
	await greet(t,"G08",KEY_1)
	check(classmate.photos.size()==9 and classmate.marked.visible and classmate.state.ticket==0,"核对左上角")
	await greet(t,"G09",KEY_1)
	check(classmate.hood.visible and not s.data.done,"绒套套住铃")
	await go(Vector3(39,0,-66))
	await target("umbrella0")
	await ticks(156)
	check(s.data.safe==1 and classmate.crutch.visible and classmate.gap.visible,"伞间亮处拄拐停步")
	await go(Vector3(43.8,0,-66))
	await target("umbrella2")
	await ticks(48)
	check(not s.data.done and classmate.gap.visible,"还差中间一把伞")
	await go(Vector3(41.4,0,-66))
	await target("umbrella1")
	await ticks(327)
	check(s.data.done and not classmate.gap.visible and not classmate.crutch.visible,"影子抵达课桌")
	var before: int=game.diary.state.total
	await greet(t,"G33",KEY_1)
	await go(Vector3(80.91,0,-78.49),0.15,0.26)
	await target("tile")
	await ticks(60)
	check(bunny.state.angle==2 and not bunny.state.heard and not game.sites.movie.data.done,"瓦没有放到水滴下")
	await target("tile")
	await ticks(134)
	check(bunny.state.angle==1 and bunny.state.heard and bunny.rounds>=3 and bunny.echo.visible,"雨落在耳边，瓦片真的接到了水")
	check(not game.sites.movie.data.done and game.diary.state.total==before,"雨声不替人放映")
	game.change_focus(false)
	game.free()
	await start_life(slot)
	t=game.sites.tour
	check(t.station.G33.state.heard and t.station.G09.hood.visible and t.station.G08.marked.visible,"读回小事")
	check(game.sites.school.data.routes.has("课桌") and game.diary.state.receipts.size()==1,"只有本人参与的课桌结算")
	game.free()
	finished=true
