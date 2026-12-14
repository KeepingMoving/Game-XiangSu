extends Control
## The leasing office records all viewings on a small camcorder.
const FONT := preload("res://room404/assets/sans.ttf")
const PAPER := Color("fff2d5")
const GOLD := Color("ffda85")
const GREEN := Color("81e9b1")
const RED := Color("ff9886")
var mobile := false
var paused := false
var shot := ""
var elapsed := 0.0
var cursor := 0.0
var shot_fraction := 0.0
var speaker := ""
var line := ""
var tip := ""
var safe := Rect2()
var fade := 0.0
var _shade := GradientTexture2D.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	_shade.width = 2
	_shade.height = 96
	_shade.fill_to = Vector2.DOWN
	_shade.gradient = Gradient.new()
	_shade.gradient.colors = PackedColorArray([Color("100d0900"),Color("0e100ed6"),Color("080c0cf7")])
	_shade.gradient.offsets = PackedFloat32Array([0,.72,1])
	resized.connect(_resize)
	_resize()

func _resize() -> void:
	safe = Rect2(Vector2.ZERO,size)
	if mobile:
		var screen := DisplayServer.get_display_safe_area()
		var win := get_window()
		if screen.has_area() and win.size.x>0 and win.size.y>0:
			var transform := get_global_transform_with_canvas().affine_inverse()*get_viewport().get_stretch_transform().affine_inverse()
			var v := safe.intersection(Rect2(transform*Vector2(screen.position-win.position),transform.basis_xform(Vector2(screen.size))))
			if v.size.x>size.x*.70 and v.size.y>size.y*.70:
				safe = v
	queue_redraw()

func skip_rect() -> Rect2:
	return Rect2(safe.end.x-260,safe.position.y+12,225,103)

func pause_rect() -> Rect2:
	return Rect2(safe.end.x-385,safe.position.y+12,106,103)

func _label(box: Rect2, text: String, font_px: int, color: Color, shadow := false) -> void:
	var pt := box.position + Vector2(0,box.size.y*.5+font_px*.34)
	if shadow:
		draw_string_outline(FONT,pt,text,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,font_px,6,Color("100e0cc9"))
	draw_string(FONT,pt,text,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,font_px,color)

func _card(r: Rect2, bg: Color, stroke: Color) -> void:
	for v in [0,3]:
		var box := r.grow(-v)
		var paint := bg if v else stroke
		draw_rect(box.grow_individual(-8,0,-8,0),paint)
		draw_rect(box.grow_individual(0,-8,0,-8),paint)

func _draw() -> void:
	if size.x<size.y:
		draw_rect(Rect2(Vector2.ZERO,size),Color("14231f"))
		_label(Rect2(0,size.y*.5-80,size.x,160),"请旋转手机，横屏看房",75,GOLD)
		return
	var w := safe.size.x
	var h := safe.size.y
	var left := safe.position.x
	var top := safe.position.y
	var ink := Color("090c0bfd")
	var accent := GREEN if shot=="green" else (RED if shot=="red" else GOLD)
	draw_rect(Rect2(0,0,size.x,top+66),ink)
	draw_texture_rect(_shade,Rect2(0,top+h-290,size.x,290),false)
	draw_rect(Rect2(0,top+h-46,size.x,size.y-top-h+46),ink)
	if shot=="evidence" and shot_fraction<.812:
		var aim := size*.5
		var r := lerpf(55.,20.,smoothstep(.12,.51,shot_fraction))
		for i in 4:
			var angle := i*PI/2.
			draw_arc(aim,r,angle-.41,angle+.41,9,Color("201810e3"),9,true)
			draw_arc(aim,r,angle-.41,angle+.41,9,PAPER,4,true)
		draw_circle(aim,3.,PAPER)
	draw_rect(Rect2(left+54,top+26,14,14),Color("f56548") if fmod(elapsed,1.2)<.85 else Color("72372c"))
	_label(Rect2(left+79,top,371,66),"幸 福 小 区   /   404 交 房 录 像",25,PAPER)
	_label(Rect2(left+472,top,172,66),"00 : %02d : %02d" % [int(elapsed),int(elapsed*25)%25],24,Color("c7b48f"))
	if not paused and line:
		var opacity := clampf(shot_fraction*10.,0.,1.)
		var offset := (1.-opacity)*18.
		var baseline := top+h-127+offset
		var fs := 52 if mobile else 47
		var max_width := w-116.
		while fs>33 and FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>max_width:
			fs -= 1
		var hint_width := FONT.get_string_size(tip,HORIZONTAL_ALIGNMENT_LEFT,-1,32).x+68
		var x := safe.get_center().x
		var badge := Rect2(x-hint_width*.5,baseline-64,hint_width,63)
		if tip:
			_card(badge,Color("14251df8"),accent.darkened(.28))
			_label(badge,tip,32,accent)
		_label(Rect2(left+32,baseline+3,w-64,76),line,fs,PAPER,true)
		if speaker:
			var tag := Rect2(left+54,top+99,244,58)
			_card(tag,Color("261411ed"),Color("d8985a"))
			_label(tag,speaker,31,PAPER)
	if fade>0:
		draw_rect(Rect2(Vector2.ZERO,size),Color(.04,.04,.03,fade))
	var width := w-92
	var at := top+h-25
	draw_rect(Rect2(left+46,at,width,5),Color("645741"))
	draw_rect(Rect2(left+46,at,width*cursor,5),accent)
	if paused:
		draw_rect(Rect2(Vector2.ZERO,size),Color("100f0ddc"))
		_label(Rect2(left,top+h*.5-112,w,113),"交房录像已暂停",65,GOLD)
		_label(Rect2(left,top+h*.5+5,w,81),"轻触画面继续" if mobile else "空格或点击画面继续",36,PAPER)
	var skip := skip_rect()
	var pause := pause_rect()
	var mouse := get_local_mouse_position()
	for box: Rect2 in [skip,pause]:
		_card(box,Color("3e4936fa") if box.has_point(mouse) else Color("15201ded"),Color("ae9a6d"))
	_label(skip,"跳过  ››" if mobile else "Esc   跳过",34,PAPER)
	var c := pause.get_center()
	if paused:
		draw_colored_polygon(PackedVector2Array([c+Vector2(-10,-17),c+Vector2(17,0),c+Vector2(-10,17)]),PAPER)
	else:
		for dx in [-11,4]:
			draw_rect(Rect2(c+Vector2(dx,-16),Vector2(8,32)),PAPER)
