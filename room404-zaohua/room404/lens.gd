extends Control

const AUNT := preload("res://room404/assets/aunt.png")
const GUARD := preload("res://room404/assets/guard.png")
const TYPE := preload("res://room404/assets/sans.ttf")
const Dialogue := preload("res://room404/rules/dialogue.gd")
var panel := ""
var timer := 0.0
var visitor := false
var touch := false
var fade := 0.0
var flash := 0.0
var _clock := 0.0
var _active_time := 0.0
var _last := ""
var _aunt_line := "慈祥阿姨    " + Dialogue.words("bargain")
var _guard_line := "夜巡志愿者    " + Dialogue.words("rounds")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func _process(delta: float) -> void:
	if panel!=_last:
		_active_time = 0.
		_last = panel
	_active_time += delta
	_clock += delta
	if panel in ["peek", "hiding"] or fade > 0 or flash > 0 or visible:
		fade = maxf(0.0, fade - delta * 2.5)
		flash = maxf(0.0, flash - delta * 7)
		visible = panel in ["peek","hiding"] or fade > 0 or flash > 0
		if visible:
			queue_redraw()

func _plate(y: float, width: float, height: float, ink: Color, bg: Color, caption: String, fs: int) -> void:
	var rect := Rect2((1920-width)*0.5, y, width, height)
	for border in [10,5,0]:
		var color := bg if not border else ink.darkened(0.32)
		draw_rect(rect.grow_individual(border,-border,border,-border), color)
	draw_string(TYPE,Vector2(rect.position.x,y+height*.5+fs*.33),caption,HORIZONTAL_ALIGNMENT_CENTER,width,fs,ink)

func _draw() -> void:
	var k := size.y / 1080.0
	if panel == "peek":
		draw_rect(Rect2(Vector2.ZERO,size),Color.BLACK)
		var photo := AUNT if visitor else GUARD
		var fit := maxf(k,size.x/1920.0) if size.aspect() < 1.91 else k*1.07
		var extent := Vector2(1920,1080) * fit
		draw_texture_rect(photo,Rect2((size-extent)*0.5,extent),false)
		var opening := smoothstep(0.,.22,_active_time)
		if opening<1.:
			draw_arc(size*.5,size.length()*.5*(1.+opening),0.,TAU,84,Color("100D0B"),size.length(),true)
		draw_set_transform(Vector2((size.x-1920*k)*0.5,0),0,Vector2.ONE*k)
		if visitor:
			var alert := Color("ff7970").lightened(0.21*sin(_clock*8))
			_plate(84,476,82,alert,Color("410e10fa"),"门锁撬动中    %04.1f s" % timer,40)
			_plate(858,796,81,Color("fff2cd"),Color("122820f7"),_aunt_line,34)
		else:
			if timer>0:
				_plate(84,476,82,Color("ff9886"),Color("410e10fa"),"电价超额    %04.1f s" % timer,40)
			_plate(852,748,81,Color("ffeac8"),Color("14251ef5"),_guard_line,33)
		_plate(955,720,100,Color("fff1ce"),Color("171714ed"),
			("轻触屏幕" if touch else "[ E ]") + ("  离开猫眼，快关灯躲衣柜！" if visitor else "  离开猫眼"),34)
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	elif panel == "hiding":
		var shutter := smoothstep(.17,.39,_active_time)
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.,.07,.04,shutter*.48))
		for i in 9:
			var y := (i-.3)*size.y/8 + 5.*sin(_active_time*2.64)
			var half := size.y/21.2*shutter
			draw_rect(Rect2(0,y-half,size.x,2.*half),Color("090f11"))
			draw_rect(Rect2(0,y-half,size.x,4.*shutter),Color("3c4949"))
	if fade > 0:
		draw_rect(Rect2(Vector2.ZERO,size), Color(0.055,0.038,0.02,fade))
	if flash > 0:
		draw_rect(Rect2(Vector2.ZERO,size), Color(0.99,0.79,0.45,flash*0.35))
