extends Button

## Raised enamel signs. Their cut corners and slotted screws echo the apartment door.
var ink := Color("fff1c9")
var paint := Color("234439")
var glyph_id := ""
var caption := ""
var font: Font
var px := 36
var rivets := false
var lit := false:
	set(value):
		lit = value
		_refresh()
var _heat := 0.0
var _press := 0.0
var _glint := 1.0
var alignment_mode := HORIZONTAL_ALIGNMENT_CENTER


func _ready() -> void:
	flat = true
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","focus","disabled","hover_pressed"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	for sig in [focus_entered,focus_exited,mouse_entered,mouse_exited,button_down,button_up]:
		sig.connect(_refresh)
	mouse_entered.connect(_sweep)
	focus_entered.connect(_sweep)
	set_process(false)


func _sweep() -> void:
	_glint = 0
	_refresh()


func _refresh() -> void:
	set_process(true)


func _process(dt: float) -> void:
	var target_heat := 1.0 if is_hovered() or has_focus() else 0.0
	var target_press := 1.0 if is_pressed() or lit else 0.0
	_heat = move_toward(_heat,target_heat,dt*8.0)
	_press = move_toward(_press,target_press,dt*19.0)
	_glint = minf(1.0,_glint+dt*2.5)
	queue_redraw()
	if _heat==target_heat and _press==target_press and _glint>=1.0:
		set_process(false)


func _draw() -> void:
	var face := paint.lightened(.12*_heat).darkened(.14*_press)
	var box := Rect2(Vector2(0,roundf(6*_press-2*_heat)),size-Vector2(0,8))
	var frame := paint.lightened(.37).lerp(Color("ffd676"),_heat)
	_panel(Rect2(Vector2(2,9),size-Vector2(3,6)),Color("100a08a6"))
	_panel(Rect2(Vector2(0,6),box.size),paint.darkened(.60))
	_panel(box,frame)
	_panel(box.grow(-3),face.darkened(.22))
	_panel(box.grow(-6),face)
	draw_rect(Rect2(box.position+Vector2(10,6),Vector2(box.size.x-20,3)),Color("ffffff38"))
	draw_rect(Rect2(box.position+Vector2(6,10),Vector2(3,box.size.y-19)),Color("ffffff19"))
	draw_rect(Rect2(box.end-Vector2(box.size.x-9,11),Vector2(box.size.x-18,5)),Color("1107002c"))
	if _glint<1.0:
		var t := _glint*1.28-.2
		for i in 6:
			var along := t-i*.024
			if along>0 and along<.97:
				var glint_x := 14+along*(box.size.x-28)
				var bar := Rect2(glint_x,box.position.y+6,(box.size.x-28)*.024,6)
				draw_rect(bar, Color(1,.95,.73,.56-.084*i))
	var m := box.get_center()
	if rivets:
		for x in [24, size.x-24]:
			_screw(Vector2(x,m.y))
	if not glyph_id.is_empty():
		_glyph(Vector2(71,m.y))
	var x0 := 117 if glyph_id else 10
	var w := box.size.x-x0-(47 if rivets else 10)
	var text_size := px
	while text_size>18 and font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,text_size).x>w:
		text_size -= 1
	var offset := Vector2(x0, roundf(m.y+(font.get_ascent(text_size)-font.get_descent(text_size))*.5))
	draw_string(font,offset+Vector2(0,3),caption,alignment_mode,w,text_size,Color("0c0a0b51"))
	draw_string(font,offset,caption,alignment_mode,w,text_size,ink)


func _panel(box: Rect2, tint: Color) -> void:
	var p := box.position
	var w := box.size.x
	var h := box.size.y
	draw_colored_polygon(PackedVector2Array([
		p+Vector2(10,0),p+Vector2(w-10,0),p+Vector2(w-10,5),p+Vector2(w-5,5),
		p+Vector2(w-5,10),p+Vector2(w,10),p+Vector2(w,h-10),p+Vector2(w-5,h-10),
		p+Vector2(w-5,h-5),p+Vector2(w-10,h-5),p+Vector2(w-10,h),p+Vector2(10,h),
		p+Vector2(10,h-5),p+Vector2(5,h-5),p+Vector2(5,h-10),p+Vector2(0,h-10),
		p+Vector2(0,10),p+Vector2(5,10),p+Vector2(5,5),p+Vector2(10,5)
	]),tint)


func _screw(p: Vector2) -> void:
	draw_circle(p+Vector2(1,2),7,Color("201a15aa"))
	draw_circle(p,6,Color("bb9f6a"))
	draw_arc(p,5,PI,TAU,5,Color("f0dbad"),2)
	draw_line(p-Vector2(3,2),p+Vector2(3,2),Color("53422f"),2)


func _glyph(center: Vector2) -> void:
	var stencil: Array
	match glyph_id:
		"start","retry":
			stencil = [
				"       ###  ",
				"      ##### ",
				"     ##   ##",
				"     ##   ##",
				"     ##   ##",
				"    ####### ",
				"   ### ###  ",
				"  ###       ",
				" ### #      ",
				"### #       ",
				"####        ",
				"  #         "
			]
		"replay":
			stencil = [
				"            ",
				" ########## ",
				"##        ##",
				"#   ##     #",
				"#   ###    #",
				"#   ####   #",
				"#   ###    #",
				"#   ##     #",
				"##        ##",
				" ########## ",
				"            ",
				"  ########  "
			]
		"album":
			stencil = [
				"            ",
				" ####       ",
				"########### ",
				"#         # ",
				"# ##########",
				"# ##########",
				"# ##########",
				"# ##########",
				"# ##########",
				"############",
				"            ",
				"            "
			]
		_:
			stencil = [
				"     ##     ",
				" ##  ##  ## ",
				" ########## ",
				"  ###  ###  ",
				" ###    ### ",
				"###      ###",
				"###      ###",
				" ###    ### ",
				"  ###  ###  ",
				" ########## ",
				" ##  ##  ## ",
				"     ##     "
			]
	var gold := Color("ffda8c") if ink.v>.70 else ink
	for y in stencil.size():
		for x in stencil[y].length():
			if stencil[y][x]=="#":
				draw_rect(Rect2(center+Vector2(x-6,y-6)*4, Vector2(4,4)),gold)
