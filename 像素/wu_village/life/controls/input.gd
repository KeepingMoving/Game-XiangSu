extends RefCounted
## 移动和输入互斥。镜头查询在物理步执行，窗口丢焦立即清空挂起操作。
const Bounds = preload("../../world/landscape/p1_bounds.gd")
var game
var player
var eye
var hand
var keys := {}
var origin := Vector2.ZERO
var velocity_y := 0.0
var pressed_at := Vector3.ZERO
var jumping := false
var driving := false
var steering := false
var speed_factor := 1.0
var _drag_distance := 0.0

func _init(host) -> void:
	game = host
	player = host.player
	eye = host.eye
	hand = host.press

func clear() -> void:
	keys.clear()
	hand.clear()
	game.dragging = false
	jumping = false
	player.clear_input()
	for site in game.sites.values(): site.cancelled()

func _active(k: int) -> int:
	return 1 if keys.has(k) else 0

func direction() -> Vector3:
	var axis := Vector3(_active(KEY_D)-_active(KEY_A),0,_active(KEY_S)-_active(KEY_W))
	return axis.normalized().rotated(Vector3.UP,eye.yaw)

func move(dt: float,rate: float) -> void:
	if not Bounds.contains(player.position):
		game.move_to(player.last_safe)
		game.tell("前面还在修路，先回到路边。")
		return
	if player.position.y < -3.0 and not game.sites.has("crater"):
		game.move_to(player.last_safe)
		return
	var speed: float = player.settings.run if keys.has(KEY_SHIFT) else player.settings.walk
	var step := direction()*speed*speed_factor
	if player.is_on_floor():
		if absf(player.position.y)<0.09 and maxf(absf(player.position.x),absf(player.position.z))<110:
			player.last_safe = player.position
		if velocity_y<=0.0: velocity_y = -0.24
		if jumping: velocity_y = player.settings.jump
	else:
		velocity_y -= player.settings.gravity*dt
	jumping = false
	if driving: step *= 1.35
	var motion := Vector3(step.x,velocity_y,step.z)
	for site in game.sites.values():
		if site.has_method("motion"): motion = site.motion(motion,dt)
	player.velocity = motion*rate
	player.move_and_slide()
	if player.is_on_ceiling(): velocity_y = minf(velocity_y,0.0)

func handle(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		game.cursor = event.position
		game.focus.manual = true
		if hand.code==MOUSE_BUTTON_RIGHT:
			_drag_distance += event.relative.length()
			if _drag_distance>4:
				game.dragging = true
				eye.turn(event.relative)
		return
	if event is InputEventMouseButton:
		game.cursor = event.position
		game.focus.manual = true
		if game.photo and event.button_index!=MOUSE_BUTTON_RIGHT: return
		_mouse(event.button_index,event.pressed)
		return
	if not event is InputEventKey or event.echo: return
	var k: int = game.bindings.read(event)
	if k==KEY_NONE: return
	if game.photo:
		if event.pressed and k in [KEY_P,KEY_ESCAPE]: game.photo = false
		return
	if event.pressed: _down(k)
	else: _up(k)

func _down(k: int) -> void:
	if keys.has(k): return
	keys[k] = true
	if k in [KEY_W,KEY_A,KEY_S,KEY_D]: game.focus.manual=false
	if k==KEY_ESCAPE:
		if hand.code:
			clear()
			return
		if game.locked!="" and game.sites[game.locked].keypress(k): return
		game.guide.pause()
		return
	if k==KEY_J:
		if game.locked in ["delivery","pond","crater","home"]: game.sites[game.locked].keypress(KEY_SPACE)
		return
	if game.locked!="" and game.sites[game.locked].keypress(k): return
	match k:
		KEY_E:
			var target: String = game.focus.target
			if target!="" and hand.start(KEY_E,target): pressed_at = game.feet
		KEY_R: hand.start(KEY_R,"rescue")
		KEY_SPACE:
			for key in game.sites:
				if key!=game.locked and game.sites[key].keypress(k): return
			jumping = true
		KEY_Z: game.focus.next(game.cursor)
		KEY_Q,KEY_G:
			for key in game.sites:
				if key!=game.locked and game.sites[key].keypress(k): return
		KEY_F: game.sites.skills.cast()
		KEY_X: game.sites.skills.swap()
		KEY_C,KEY_V:
			var mode: String = eye.mode
			if k==KEY_C:
				mode = eye.before_yard if eye.overview else "yard"
			else: mode = "third" if mode=="first" else "first"
			var point: Vector3 = eye.cursor_at(game.get_viewport().get_visible_rect().get_center())
			if game.focus.target!="" and game.focus.spots.has(game.focus.target): point = game.focus.spots[game.focus.target].p
			eye.switch(mode,point)
			if mode!="yard": game.diary.state.prefs.view = mode
			hand.clear()
			game.dragging = false
			game.cursor = game.get_viewport().get_visible_rect().get_center()
		KEY_M: game.guide.map()
		KEY_B: game.guide.ledger()
		KEY_H: game.guide.help()
		KEY_TAB: game.guide.travel_book()
		KEY_P:
			clear()
			game.photo = true
			game.sites.people.clear_view()
			game.hud.queue_redraw()
		KEY_T: game.guide.settings()

func _up(k: int) -> void:
	keys.erase(k)
	if hand.code!=k: return
	var id: String = hand.lock
	if k==KEY_E:
		var result: String = hand.finish(k,game.focus.target)
		if result!="": game.action(id,result=="hold")
	elif k==KEY_R:
		if hand.finish(KEY_R,"rescue")=="recover":
			if game.locked!="" and game.sites[game.locked].has_method("recover"):
				game.sites[game.locked].recover()
			elif game.sites.has("crater") and game.sites.crater.underground():
				game.sites.crater.recover()
			else:
				if game.item().get("source","")=="crater" and game.item().get("id","")=="E15":
					game.sites.crater.recall()
				var p: Vector3 = game.paths.near(player.last_safe)
				game.move_to(p if p.is_finite() else game.diary.START)
				game.tell("回到了上一次站稳的地方。")
		else:
			var owner := _owner()
			if owner!="": game.sites[owner].recall()

func _owner() -> String:
	if game.locked!="": return game.locked
	return game.item().get("source","")

func _mouse(k: int,down: bool) -> void:
	if down and k in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if hand.code: return
		var owner := _owner()
		if owner!="" and game.sites[owner].has_method("wheel"):
			game.sites[owner].wheel(1 if k==MOUSE_BUTTON_WHEEL_DOWN else -1)
			return
		var pocket: Array = game.diary.state.bag.keys()+game.diary.state.owned.keys()
		if pocket.is_empty(): return
		var index: int = pocket.find(game.diary.state.prefs.get("quick",""))
		game.guide.use_good(pocket[wrapi(index+(1 if k==MOUSE_BUTTON_WHEEL_DOWN else -1),0,pocket.size())])
		return
	if k==MOUSE_BUTTON_RIGHT:
		if down:
			if hand.code==MOUSE_BUTTON_LEFT:
				clear()
				return
			_drag_distance = 0
			origin = game.cursor
			hand.start(k,"")
			return
		if hand.code!=k: return
		var action: String = hand.finish(k,"")
		if game.dragging:
			game.dragging = false
			game.cursor = game.get_viewport().get_visible_rect().get_center()
			game.focus.manual = false
		elif action=="observe" and game.focus.peek!="" and game.focus.spots.has(game.focus.peek):
			var pick: Dictionary = game.focus.spots[game.focus.peek]
			game.tell(pick.hint if pick.hint!="" else pick.verb,"")
		elif action=="cancel" and _owner()!="":
			var site = game.sites[_owner()]
			if site.has_method("tap_right") and site.tap_right(): return
			site.keypress(KEY_ESCAPE)
		return
	if k!=MOUSE_BUTTON_LEFT: return
	var owner := _owner()
	if down:
		if owner!="":
			if not hand.code and game.sites[owner].has_method("press_item") and game.sites[owner].press_item(): return
			hand.start(k,owner)
		else:
			game.find_spots(0.0)
			if game.focus.target!="": hand.start(k,"spot/"+str(game.focus.target))
		return
	if hand.code!=k: return
	if hand.lock.begins_with("spot/"):
		var id: String = hand.lock.substr(5)
		if hand.finish(k,"spot/"+str(game.focus.target))=="place": game.action(id,false)
		return
	var outcome: String = hand.finish(k,owner)
	if outcome!="" and owner!="": game.sites[owner].release_item(outcome=="throw")
