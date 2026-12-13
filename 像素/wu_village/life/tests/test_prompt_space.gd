extends "play_case.gd"
func exercise() -> void:
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size=Vector2i(1280,720)
	root.size=Vector2i(1280,720)
	await start_life()
	var b=game.sites.tour.station.N08
	await go(b.A+Vector3(-0.77,0,1.52),-0.13,0.33)
	await ticks(52)
	b.state.paddle=[true,true]
	b._update_boards()
	await target("roll_it")
	await ticks(157)
	point(game.focus.spots.paddle1.p)
	await ticks(22)
	var focus=game.focus
	check(focus.target=="paddle1","对准第一块转向板")
	var here: Vector2=game.eye.screen(focus.spots.paddle1.p)
	var frog_eye:Vector2=game.eye.screen(game.sites.home.seats.guest.G02.global_position+Vector3.UP*0.55)
	var egg_eye:Vector2=game.eye.screen(b.ball.global_position+Vector3.UP*0.32)
	var wh:=Vector2(148,37)
	var xy:=here+Vector2(27,-53)
	print("tip ",xy," at ",here," eyes ",frog_eye,egg_eye," window ",game.hud.get_rect())
	xy=game.hud.spare_faces(here,xy,wh,game.hud._at_eyes())
	check(not Rect2(xy,wh).grow(33).has_point(frog_eye) and not Rect2(xy,wh).grow(26).has_point(egg_eye),"标签让开同伴眼睛")
	check(game.hud.get_rect().encloses(Rect2(xy,wh)),"操作字留在视口")
	game.free()
	finished=true
