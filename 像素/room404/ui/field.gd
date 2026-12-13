extends RefCounted

const Print := preload("res://room404/ui/print_shop.gd")
var p: Print
var targets := {}
var timer_plate: Control
var timer_label: Label
var subtitle: Label
var subtitle_plate: Control
var prompt_label: Label
var touch: bool
var prompt_cache := ""
var timer_title := ""
var objective: Label
var is_boss := false
var _last_second := -1
var _message: Tween


func _init(printer: Print) -> void:
	p = printer


func compose(owner: Control, game: Variant, mobile: bool, rule_open: bool, acquired := false) -> void:
	touch = mobile
	is_boss = game.night==7
	var w := owner.size.x
	var h := owner.size.y
	var clock := p.plate(owner,Rect2(40,35,322,83),Color("15281ee8"),Color("8f9979"))
	p.centered(clock,Rect2(12,0,137,80),"第%d晚" % game.night,39,p.GOLD,2)
	_clock(clock,"06:55" if is_boss else "02:15")
	var stats := p.plate(owner,Rect2(45,123,204,47),Color("152820de"),Color("738368"),2)
	p.centered(stats,Rect2(0,0,204,46),"室友默契   %d / 5" % game.friends.size(),24,p.MILK)
	timer_title = _danger(game)
	timer_plate = p.plate(owner,Rect2(w*.5-264,59,528,90),Color("3e1715f8"),Color("ee5947"))
	timer_plate.visible = false
	timer_label = p.centered(timer_plate,Rect2(6,0,516,88),"",37,Color("ffb295"),2)
	if is_boss:
		_objective(owner,game)
	if game.panel=="play":
		var aim := owner.size*.5
		p.flat(owner,Rect2(aim-Vector2(5,5),Vector2(10,10)),Color("1f1008cc"))
		p.flat(owner,Rect2(aim-Vector2(3,3),Vector2(6,6)),Color("fffcdd"))
		prompt_label = p.centered(owner,Rect2(aim.x-412,aim.y+45,824,70),"",35,p.MILK)
		_outline(prompt_label)
		if touch:
			if not rule_open:
				_touch_layout(owner,game)
		else:
			_legend(owner,game,rule_open)
		if game.has_item:
			_item(owner,acquired)
	var center := maxf(1330,w*.5) if rule_open and not mobile else w*.5
	var sub_top := h-300 if rule_open and game.has_item else h-212
	subtitle_plate = p.plate(owner,Rect2(center-539,sub_top,1078,96),Color("14201cf4"),Color("9ea681"))
	subtitle_plate.visible = false
	subtitle = p.text(subtitle_plate,Rect2(21,1,1036,91),"",32,p.MILK,1,HORIZONTAL_ALIGNMENT_CENTER,true)
	if rule_open:
		_rules(owner,game)
		timer_plate.move_to_front()
		if touch:
			timer_plate.position.y = 5
			timer_plate.scale = Vector2(.85,.85)


func _legend(owner: Control, game: Variant, reading: bool) -> void:
	var keys := [["Tab","守则"],["E","交互"],["左键","清障"],["Esc","暂停"]]
	if reading:
		keys = [["Tab","收起守则"],["E","交互"]]
	elif game.night==1:
		keys = [["WASD","移动"],["鼠标","环顾"],["E","交互"],["Tab","守则"],["Esc","暂停"]]
	elif 15 in game.events:
		keys = [["空格","跳跃"],["Tab","守则"],["E","交互"],["Esc","暂停"]]
	var strip := p.layer(owner,Rect2(0,owner.size.y-83,1,57))
	var left := 0.0
	for pair in keys:
		var key_width := p.bold.get_string_size(pair[0],HORIZONTAL_ALIGNMENT_LEFT,-1,28).x+26
		var keycap := p.plate(strip,Rect2(left,0,key_width,51),Color("1d1915"),Color("e7dabd"))
		p.centered(keycap,Rect2(0,0,key_width,51),pair[0],28,p.MILK)
		left += key_width+13
		var action_width := p.bold.get_string_size(pair[1],HORIZONTAL_ALIGNMENT_LEFT,-1,31).x+10
		var hint := p.text(strip,Rect2(left,0,action_width,51),pair[1],31,p.MILK)
		_outline(hint)
		left += action_width+28
	strip.position.x = maxf(821 if reading else 0,(owner.size.x-left+28)*.5)


func _clock(owner: Control, digits: String) -> void:
	# Masks use A–F clockwise from the top, and G for the middle bar.
	const SEGMENTS := [63,6,91,79,102,109,125,7,127,111]
	var x := 159
	for c in digits:
		if c==":":
			for y in [28,49]:
				p.flat(owner,Rect2(x,y,6,6),p.GOLD)
			x += 11
			continue
		var bars := [Rect2(3,0,20,5),Rect2(22,4,5,16),Rect2(22,24,5,16),Rect2(3,39,20,5),Rect2(0,24,5,16),Rect2(0,4,5,16),Rect2(3,20,20,5)]
		for i in bars.size():
			var bar: Rect2 = bars[i]
			bar.position += Vector2(x,19)
			p.flat(owner,bar,p.GOLD if SEGMENTS[int(c)] & (1<<i) else Color("ffd77d0a"))
		x += 34


func _item(owner: Control, acquired: bool) -> void:
	var x := owner.size.x-272
	var y := 151.0 if touch else owner.size.y-177
	var box := p.layer(owner,Rect2(x+71,y,81,93),15)
	for i in 4:
		p.flat(box,Rect2(9+i*16,5*(i%3),12,45),Color("fff0c4"))
		p.flat(box,Rect2(9+i*16,5*(i%3),12,18),Color("e7a447"))
	p.flat(box,Rect2(0,30,80,64),Color("8a2617"))
	p.flat(box,Rect2(0,30,76,56),p.OXIDE)
	p.flat(box,Rect2(0,30,76,5),p.GOLD)
	p.centered(box,Rect2(0,35,76,47),"华子",24,p.GOLD,2)
	var item := p.centered(owner,Rect2(x-13,y+100,252,51),"老哥的华子  x1",28,p.MILK)
	_outline(item)
	if acquired:
		var take := box.create_tween().set_parallel()
		take.tween_property(box,"position",box.position,.37).from(owner.size*Vector2(.59,.61)).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		take.tween_property(box,"rotation_degrees",15.0,.42).from(-23.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		take.tween_property(box,"scale",Vector2.ONE,.34).from(Vector2(1.8,1.8)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		take.tween_property(item,"modulate:a",1.0,.14).from(0.0).set_delay(.18)


func _outline(label: Label) -> void:
	label.add_theme_constant_override("outline_size",8)
	label.add_theme_color_override("font_outline_color",Color("110c09cf"))


func _danger(game: Variant) -> String:
	if game.panel=="hiding":
		return "屏住呼吸"
	if is_boss:
		return "查房倒计时"
	for id in [12,13,14]:
		if id in game.events and id not in game.resolved:
			return {12:"门锁撬动中",13:"电价超额",14:"强制入职"}[id]
	return "紧急避险"


func _objective(owner: Control, game: Variant) -> void:
	var m := p.plate(owner,Rect2(owner.size.x*.5-349,165 if game.boss>0 else 54,698,77),Color("312319ee"),p.GOLD)
	objective = p.centered(m,Rect2(7,0,684,77),"",33,p.GOLD)
	update_progress(game)


func update_progress(game: Variant) -> void:
	if objective:
		var goals := ["前往绿门领取奖金","第一轮   ·   去东南墙拉电闸","第二轮   ·   香炉连点三次    %d / 3" % game.incense,"第三轮   ·   按住清障打碎合同    %d / %d" % [game.hits,game.CONTRACT_HITS]]
		objective.text = goals[game.boss]


func _touch_layout(owner: Control, game: Variant) -> void:
	var w := owner.size.x
	var h := owner.size.y
	var read := _touch(owner,Rect2(w-358,35,177,105),"rules","守则",p.DARK)
	if not game.notice.is_empty():
		var badge := p.plate(read,Rect2(138,-10,50,50),p.OXIDE,p.GOLD)
		p.centered(badge,Rect2(0,0,50,50),"!",32,p.MILK,2)
	_touch(owner,Rect2(w-162,35,120,105),"pause","暂停",p.DARK)
	_touch(owner,Rect2(w-202,h-470,143,133),"jump","跳",Color("2d453bcb"))
	_touch(owner,Rect2(w-401,h-238,154,148),"fire","开枪",Color("992d23d3"))
	_touch(owner,Rect2(w-236,h-289,193,184),"interact","交互",Color("2c4b40cb"))


func _touch(owner: Control, box: Rect2, id: String, title: String, color: Color) -> Button:
	var n := p.button(owner,box,id,title,color,35)
	n.focus_mode = Control.FOCUS_NONE
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.pressed.disconnect(p.chosen.bind(id))
	targets[id] = n
	return n


func hit_test(point: Vector2) -> String:
	for id in targets:
		var n: Button = targets[id]
		if Rect2(Vector2.ZERO,n.size).has_point(n.get_global_transform_with_canvas().affine_inverse()*point):
			return id
	return ""


func highlight(id: String, active: bool) -> void:
	if targets.has(id):
		targets[id].lit = active
		targets[id].queue_redraw()


func update(timer: float, prompt: String, toast: String) -> void:
	timer_plate.visible = timer>0
	if timer>0:
		timer_label.text = "%s    %04.1f s" % [timer_title,ceilf(timer*10)*.1]
		var second := ceili(timer)
		if second<=3 and second!=_last_second:
			var beat := timer_label.create_tween()
			timer_label.pivot_offset = timer_label.size*.5
			beat.tween_property(timer_label,"scale",Vector2.ONE,.19).from(Vector2(1.11,1.11)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_last_second = second
	if prompt!=prompt_cache and prompt_label!=null:
		prompt_cache = prompt
		prompt_label.text = (("" if touch else "[E]  ")+prompt) if prompt else ""
		if targets.has("interact"):
			var key: Variant = targets.interact
			key.caption = prompt if prompt and prompt.length()<=8 else "交互"
			key.paint = p.GREEN if prompt else Color("2c4b40cb")
			key.ink = p.GOLD if prompt else Color("e7ddc2bf")
			key.queue_redraw()
	if subtitle.text!=toast:
		subtitle.text = toast
		subtitle_plate.visible = not toast.is_empty()
		if subtitle_plate.visible:
			if _message and _message.is_valid():
				_message.kill()
			_message = subtitle_plate.create_tween().set_parallel()
			_message.tween_property(subtitle_plate,"modulate:a",1.0,.10).from(.15)
			_message.tween_property(subtitle_plate,"scale",Vector2.ONE,.12).from(Vector2(.98,.86)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _rules(owner: Control, game: Variant) -> void:
	var wide := touch
	var w := 1170 if wide else 690
	var h := 905 if wide else 829
	var frame := Rect2((owner.size-Vector2(w,h))*.5,Vector2(w,h)) if wide else Rect2(62,202,w,h)
	if wide:
		p.flat(owner,Rect2(Vector2.ZERO,owner.size),Color("120904a9"))
		p.hit(owner,Rect2(Vector2.ZERO,owner.size),"back","收起守则").focus_mode = Control.FOCUS_NONE
	var page := p.clipboard(owner,frame,0 if wide else -2.5)
	if not wide:
		var enter := page.create_tween().set_parallel()
		enter.tween_property(page,"position",frame.position,.16).from(frame.position+Vector2(-70,250)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		enter.tween_property(page,"rotation_degrees",-2.5,.19).from(-12.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if wide:
		page.mouse_filter = Control.MOUSE_FILTER_STOP
		p.button(page,Rect2(w-121,9,105,103),"back","关闭",p.OXIDE,33)
	p.centered(page,Rect2(30,43,w-60,63),"幸福小区 404 室临时合租守则",46 if wide else 38,p.INK,2)
	p.flat(page,Rect2(33,112,w-66,4),p.INK)
	var body: Control
	var top := 0.0
	var num := 35 if wide else 24
	if wide:
		var scroll := ScrollContainer.new()
		scroll.position = Vector2(16,133)
		scroll.size = Vector2(w-27,h-161)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		page.add_child(scroll)
		body = p.layer(scroll,Rect2(0,0,w-57,1))
		body.custom_minimum_size = body.size
		w -= 57
	else:
		body = p.layer(page,Rect2(0,132,w,h-150))
	if not game.notice.is_empty() and wide:
		_notice(body,Rect2(18,8,w-36,166),game.notice)
		top = 205
	var row_height := 125 if wide else 70
	for index in game.rules.size():
		p.text(body,Rect2(23,top,61,49 if wide else 33),"%d." % (index+1),num,p.OXIDE,2)
		var line := p.text(body,Rect2(70 if wide else 57,top,w-(98 if wide else 80),row_height),game.rules[index],num,p.INK,1,HORIZONTAL_ALIGNMENT_LEFT,true)
		line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		line.add_theme_constant_override("line_spacing",-roundi(num*.19))
		top += row_height
	if wide:
		body.custom_minimum_size.y = top+50
	elif not game.notice.is_empty():
		_notice(body,Rect2(98,561,w-90,121),game.notice)
	else:
		p.imprint(body,Rect2(268,577,388,84),"七 晚 试 睡 专 用",p.OXIDE,-5.0,39)


func _notice(owner: Control, rect: Rect2, notice: Dictionary) -> void:
	var page := p.layer(owner,rect,-2)
	var stick := page.create_tween().set_parallel()
	stick.tween_property(page,"rotation_degrees",-2.0,.21).from(-9.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	stick.tween_property(page,"scale",Vector2.ONE,.16).from(Vector2(1.10,1.10)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	stick.tween_property(page,"modulate:a",1.0,.10).from(.36)
	var face := Rect2(Vector2.ZERO,rect.size)
	p.shadow(page,face,Vector2(2,4))
	p.stock(page,face,Color("b32217"))
	var d := 135 if touch else 98
	p.text(page,Rect2(21,4,rect.size.x-d-50,rect.size.y-8),notice.text,37 if touch else 25,p.GOLD,2,HORIZONTAL_ALIGNMENT_LEFT,true)
	var stamp := p.layer(page,Rect2(rect.size.x-d-13,(rect.size.y-d)*.5,d,d),-19 if notice.is_fake else 2)
	var c := p.OXIDE if notice.is_fake else p.BLUE
	stamp.draw.connect(func():
		var m := stamp.size*.5
		stamp.draw_circle(m,m.x,p.PAPER)
		stamp.draw_arc(m,m.x-5,0,TAU,40,c,4)
		stamp.draw_arc(m,m.x-12,0,TAU,40,c,2)
	)
	p.centered(stamp,Rect2(0,0,d,d),"物业\n代章" if notice.is_fake else "业委\n公章",25 if touch else 19,c,2)
