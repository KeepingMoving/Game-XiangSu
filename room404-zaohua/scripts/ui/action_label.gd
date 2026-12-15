extends Button
## Reusable physical labels. Font size and articulation depend on material.
const SONG = preload("res://room404/assets/song.ttf")
const SANS = preload("res://room404/assets/sans.ttf")
const DARK := Color("2a251f")
const CREAM := Color("ffedc9")
const OXIDE := Color("a1261a")
const GOLD := Color("ffd77b")
var kind: String = "metal"
var glyph: String = ""
var px: int = 37
var tint: Color = Color("265747")
var caption: String = "":
	set(v):
		if v!=caption:
			caption=v
			accessibility_name=v
			queue_redraw()
# Carbon uses a single mouse/touch/keyboard dispatcher. Classic uses native GUI focus.
var indicated:=false:
	set(value):
		if value==indicated:return
		indicated=value
		if indicated:_enter()
		else:_refresh()
var pressed_in: bool = false:
	set(v):
		pressed_in=v
		set_process(true)
var marked: bool = false:
	set(v):
		if marked==v: return
		marked=v
		queue_redraw()
var active_line:=false:
	set(v):
		if v==active_line:return
		active_line=v
		queue_redraw()
var _focus: float = 0.
var _sunk: float = 0.
var _sweep: float = 1.

func _ready() -> void:
	flat=true
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for state:String in ["normal","hover","pressed","focus","disabled","hover_pressed"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	for sig:Signal in [mouse_entered,focus_entered]:
		sig.connect(_enter)
	for sig:Signal in [button_up,button_down,mouse_exited,focus_exited]:
		sig.connect(_refresh)
	set_process(false)

func _refresh() -> void: set_process(true)

func _enter() -> void:
	_sweep=0.
	set_process(true)

func _process(dt:float) -> void:
	var hot:float=1. if (indicated or is_hovered() or has_focus()) and not disabled else .0
	var down:float=1. if (is_pressed() or pressed_in) and not disabled else .0
	_focus=move_toward(_focus,hot,dt*8.)
	_sunk=move_toward(_sunk,down,dt*17.)
	_sweep=move_toward(_sweep,1.,dt*2.25)
	queue_redraw()
	if _focus==hot and _sunk==down and _sweep==1.: set_process(false)

func _plate(r:Rect2,corner:float,col:Color) -> void:
	var a:=r.position
	var b:=r.end
	var u:=Vector2(corner,0)
	var v:=Vector2(0,corner)
	var c:=Vector2(a.x,b.y)
	var d:=Vector2(b.x,a.y)
	draw_colored_polygon(PackedVector2Array([a+u,d-u,d+v,b-v,b-u,c+u,c-v,a+v]),col)

func _rivet(pos:Vector2,rad:float=7.) -> void:
	draw_circle(pos+Vector2(0,2),rad+2,Color("0c09079b"))
	draw_circle(pos,rad,Color("b49b68"))
	draw_circle(pos-Vector2(1,2),rad*.75,Color("e6d09c"))
	draw_line(pos-Vector2(4,3),pos+Vector2(4,3),Color("625033"),2.,true)

func _type(f:Font,t:String,r:Rect2,pt:int,col:Color,left:bool=false,shadow:bool=false) -> void:
	while pt>18 and f.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>r.size.x-3: pt-=1
	var at:=Vector2(r.position.x,roundf(r.get_center().y+(f.get_ascent(pt)-f.get_descent(pt))*.5))
	var a:=HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_CENTER
	if shadow: draw_string(f,at+Vector2(1,3),t,a,r.size.x,pt,Color("0c130ca8"))
	draw_string(f,at,t,a,r.size.x,pt,col)

func _draw() -> void:
	var rect:=Rect2(0,roundf(4*_sunk-2*_focus),size.x,size.y-6)
	var mid:=rect.get_center()
	var w:=rect.size.x
	var h:=rect.size.y
	var tone:=tint.lightened(_focus*.1).darkened(_sunk*.17)
	if disabled: tone=tone.lerp(Color("3b403c"),.68)
	var ink:=CREAM.lerp(GOLD,.68*_focus) if not disabled else Color("c3b99e")
	match kind:
		"ask","list":
			var hot:=_focus if not disabled else .0
			if active_line:
				draw_rect(rect,Color("40786421"))
				draw_rect(Rect2(0,0,6,h),Color("296653"))
			if hot>0.0: draw_rect(rect.grow_individual(-2,0,-2,0),Color(.71,.36,.11,.115*hot))
			var colour:=OXIDE if hot>.4 else tint
			if disabled or marked: colour=Color("786344")
			if active_line:colour=Color("1c5545")
			var center:=Vector2(49+5*hot,mid.y)
			_plate(Rect2(center-Vector2(34,34),Vector2(68,68)),7,colour)
			_plate(Rect2(center-Vector2(30,30),Vector2(60,60)),5,Color("f1dfb7"))
			if kind=="ask":
				_icon(center,colour)
			else:
				_type(SONG,glyph,Rect2(center-Vector2(32,32),Vector2(64,64)),34,colour)
			var label:=Rect2(103+hot*6,rect.position.y,w-155,h)
			_type(SANS,caption,label,px,colour if hot>.4 or disabled else DARK,true)
			if marked:
				_tick(Vector2(w-36,mid.y),Color("38735a"))
			else:
				_arrow(Vector2(w-33+hot*7,mid.y),colour)
			draw_line(Vector2(0,h+2),Vector2(w,h+2),Color("69412075"),2.)
			if hot>.15: draw_line(Vector2(3,h+2),Vector2(w*hot,h+2),colour,3.)
		"strip","index":
			_plate(Rect2(rect.position+Vector2(0,4),rect.size),6,Color("1a100e64"))
			_plate(rect,7,tone)
			var inside:=rect.grow(-3.)
			_plate(inside,5,Color("efdeb8").lightened(.18*_focus) if not marked else tint)
			draw_line(Vector2(7,rect.position.y+4),Vector2(w-7,rect.position.y+4),Color("fff7cf87"),2.)
			var col:=CREAM if marked else tint
			if glyph!="":
				_icon(Vector2(43,mid.y),col)
				_type(SANS,caption,rect.grow_individual(-79,0,-15,0),px,col)
			else: _type(SANS if kind=="index" else SONG,caption,rect.grow(-4.),px,col)
		"link","plain":
			var mark:=tint.lerp(OXIDE if kind=="link" else Color("fcd183"),_focus)
			if disabled: mark=Color("afad98")
			if kind=="link":
				draw_line(Vector2(16,h-8),Vector2(w-16,h-8),Color(mark,.3+.5*_focus),2.)
			if glyph!="":
				_icon(Vector2(39,mid.y),mark)
				_type(SANS,caption,rect.grow_individual(-74,0,-12,0),px,mark,true,kind!="link")
			else:
				_type(SANS,caption,rect,px,mark,false,true)
		_:
			var rad:=minf(h*.2,16)
			_plate(Rect2(rect.position+Vector2(3,8),rect.size),rad,Color("0c0706a1"))
			_plate(Rect2(rect.position+Vector2(0,5),rect.size),rad,tone.darkened(.57))
			_plate(rect,rad,(tone.lightened(.37)).lerp(GOLD,_focus))
			_plate(rect.grow(-3),rad-2,tone.darkened(.22))
			_plate(rect.grow(-6),rad-5,tone)
			draw_rect(Rect2(11,rect.position.y+7,w-22,3),Color("fdf1c238"))
			draw_rect(Rect2(11,rect.end.y-12,w-22,5),Color("140e0628"))
			for i:int in 9:
				var x:float=19.+fmod((i+3)*49.724,w-43)
				draw_rect(Rect2(x,rect.position.y+4+(i%2)*(h-9),3+i%7,2),Color("24120946"))
			if _sweep<1.:
				var x:float=(_sweep*(w-92))+12
				draw_rect(Rect2(x,rect.position.y+7,66,3),Color("fff8b774"))
			if kind=="tag":
				for x:float in [25.,w-25]: _rivet(Vector2(x,mid.y))
			if glyph!="":
				var inset:=85. if kind=="tag" else 52.
				_icon(Vector2(inset,mid.y),ink)
				_type(SONG if kind=="tag" else SANS,caption,rect.grow_individual(-inset-39,0,-inset+17,0),px,ink,false,true)
			else: _type(SANS,caption,rect.grow(-12.),px,ink,false,true)

func _arrow(q:Vector2,col:Color) -> void:
	draw_polyline(PackedVector2Array([q+Vector2(-6,-11),q+Vector2(6,0),q+Vector2(-6,11)]),col,4.,true)

func _tick(q:Vector2,col:Color) -> void:
	draw_polyline(PackedVector2Array([q+Vector2(-14,0),q+Vector2(-4,11),q+Vector2(18,-12)]),col,5.,true)

func _icon(o:Vector2,col:Color) -> void:
	var scale_factor:=.87 if kind=="ask" else 1.
	draw_set_transform(o,0,Vector2.ONE*scale_factor)
	match glyph:
		"check","proof":
			draw_arc(Vector2(-4,-4),14,0.,TAU,30,col,5,true)
			draw_line(Vector2(7,7),Vector2(21,21),col,7,true)
			draw_arc(Vector2(-4,-4),8,3.35,4.73,6,col,2.5,true)
		"bait":
			draw_circle(Vector2(10,-19),5,col,false,4.,true)
			draw_line(Vector2(10,-14),Vector2(10,9),col,5.,true)
			draw_arc(Vector2(-3,9),13,.0,PI,16,col,5.,true)
			draw_colored_polygon(PackedVector2Array([Vector2(-18,-7),Vector2(-22,11),Vector2(-8,8)]),col)
		"gesture":
			draw_circle(Vector2(1,7),13,col)
			for j:int in 4: draw_rect(Rect2(-12+j*7,-21+abs(1-j)*4,5,28),col)
			draw_line(Vector2(-19,-3),Vector2(-8,13),col,6.,true)
		"key":
			draw_arc(Vector2(10,-9),13,0.,TAU,24,col,7.,true)
			draw_line(Vector2(1,1),Vector2(-21,23),col,8.,true)
			for j:int in [8,16]: draw_line(Vector2(-j,j),Vector2(-j+7,j+7),col,6.,true)
		"film","tv":
			draw_rect(Rect2(-23,-16,46,32),col,false,4.)
			draw_colored_polygon(PackedVector2Array([Vector2(-7,-10),Vector2(10,0),Vector2(-7,10)]),col)
			draw_line(Vector2(-11,22),Vector2(11,22),col,4.)
		"book","file":
			draw_rect(Rect2(-20,-17,40,34),col,false,4.)
			draw_line(Vector2(-8,-17),Vector2(-8,17),col,3.)
			for j:int in 2: draw_rect(Rect2(-2,-9+j*8,14,3),col)
		"badge":
			for i:int in [-1,1]: draw_line(Vector2(7*i,4),Vector2(12*i,22),col,8.,true)
			draw_circle(Vector2(0,-6),15,col,false,5.,true)
			draw_circle(Vector2(0,-6),6,col)
		"gear":
			draw_arc(Vector2.ZERO,14,0.,TAU,28,col,6.,true)
			draw_circle(Vector2.ZERO,5,col)
			for j:int in 8:
				var ray:=Vector2.RIGHT.rotated(j*TAU/8.)
				draw_line(ray*14,ray*22,col,6.,true)
		"back":
			draw_polyline(PackedVector2Array([Vector2(-5,-16),Vector2(-20,0),Vector2(-5,16)]),col,4.,true)
			draw_line(Vector2(-20,0),Vector2(20,0),col,5.)
		"take":
			for j:int in 2: draw_rect(Rect2(-19+j*11,-14+j*8,27,21),col,false,4.)
		_: _tick(Vector2.ZERO,col)
	draw_set_transform(Vector2.ZERO)
