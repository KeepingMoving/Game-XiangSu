extends Button
## One hit target and rendering path for ALL lines. No outcome is bound here.
const Type:=preload("res://scripts/ui/camera_type.gd")
const Wash:=preload("res://scripts/ui/verdict_ink.gdshader")
const PALE:=Color("f4ead6")
const SUN:=Color("e3c394")
var title:=""
var words:=""
var kind:=""
var active:=false
var marked:=false
var exposed:=false
var _age:=0.
var _mist:ColorRect
var _body_px:=33
var _hot:=false
var _lamp:=true
var _number:=0
var _touch:=false
var _armed:=&""

func setup(id:String,style:String,caption:String,fn:Callable,number:int=0,touch:bool=false)->void:
	name=id
	kind=style
	title=caption
	accessibility_name=caption
	_number=number
	_touch=touch
	Type.bare(self)
	for event:Signal in [mouse_entered,mouse_exited,focus_entered,focus_exited,button_down,button_up]:
		event.connect(queue_redraw)
	if kind=="row":
		# One control serves two pages. Release can only commit the line
		# which was under the pointer when the press began.
		button_down.connect(func()->void:_armed=name)
		pressed.connect(_submit.bind(fn))
	else:
		pressed.connect(fn.bind(id))

func _submit(fn:Callable)->void:
	if _armed!=name:return
	_armed=&""
	fn.call(str(name))

## Measure a page once, using the longest line for every row. Individual
## fitting can silently mark one choice by shrinking its type.
static func common_size(lines:Array,width:float,touch:bool)->int:
	var px:=38 if touch else 34
	for line:String in lines:
		px=Type.fit(Type.SERIF,line,width-64.,px,27)
	return px

func set_line(heading:String,phrase:String,px:int,done:bool,reading:bool)->void:
	if title==heading and words==phrase and _body_px==px and marked==done and active==reading:return
	if heading!=title or phrase!=words:_armed=&""
	title=heading
	words=phrase
	_body_px=px
	accessibility_name=title+"。"+words+("，已问" if done else "")
	marked=done
	active=reading
	queue_redraw()

func highlight(on:bool)->void:
	if active==on:return
	active=on
	queue_redraw()

func power(powered:bool,watching:bool,taped:bool)->void:
	if _lamp==powered and active==watching and disabled==(not powered or taped):return
	_lamp=powered
	active=watching
	disabled=not powered or taped
	tooltip_text="电视未通电" if not powered else ("监控已接通" if taped else "")
	queue_redraw()

func reveal(seconds:float)->void:
	if not exposed:
		exposed=true
		accessibility_name+="，禁忌"
		_mist=ColorRect.new()
		_mist.mouse_filter=Control.MOUSE_FILTER_IGNORE
		_mist.show_behind_parent=true
		_mist.position=Vector2(-26.,-12.)
		_mist.size=size+Vector2(76,54)
		var mat:=ShaderMaterial.new()
		mat.shader=Wash
		_mist.material=mat
		add_child(_mist)
	_age=clampf(seconds/.4,0.,1.)
	_mist.material.set_shader_parameter("spread",1.-pow(1.-_age,2.))
	queue_redraw()

func _draw()->void:
	_hot=(is_hovered() or has_focus()) and not disabled
	var c:=size*.5
	var glow:=_hot or active
	if kind=="row":
		_draw_row(glow)
		return
	var px:=36 if kind=="exit" else 32
	if _touch:px+=4
	var color:=SUN if glow else Color("d7cdbc")
	var label:=title
	if kind=="monitor":
		var lamp:=Vector2(37,c.y)
		var red:=Color("ff483d") if _lamp else Color("b95749")
		if active and _lamp:red=Color("87e7cd")
		draw_rect(Rect2(Vector2.ZERO,size),Color("0c0d0db9"))
		for k:int in range(1,10):draw_circle(lamp,11.+k*3,Color(red,.084-.008*k))
		draw_circle(lamp,10.,red,true,-1.,true)
		Type.brackets(self,Rect2(Vector2.ONE,size-Vector2(2,2)),20.,Color("d5c7ab") if _hot else Color("af9f87"),2.)
		draw_string(Type.BOLD,Vector2(70,c.y+14),title,HORIZONTAL_ALIGNMENT_LEFT,-1,39,PALE)
		if not _lamp:
			draw_line(lamp+Vector2(-14,14),lamp+Vector2(14,-14),Color("0c0d0d"),4,true)
		return
	if kind=="tab":
		px=35 if _touch else 31
		if active:draw_rect(Rect2(c.x-32,size.y-10,64,2.5),SUN)
		color=SUN if glow else Color("a69d8f")
	if kind=="utility":color=SUN if glow else Color("c5bdad")
	if kind=="exit":color=SUN if glow else PALE
	if disabled:color.a=.34
	px=Type.fit(Type.BOLD,label,size.x-12,px)
	var width:=Type.BOLD.get_string_size(label,0,-1,px).x
	var x:float=(size.x-width)*.5
	draw_string(Type.BOLD,Vector2(x,c.y+px*.355+float(button_pressed)*2.),label,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)
	if _hot and kind!="tab":draw_rect(Rect2(x,size.y*.83,width,1.5),Color(SUN,.72))

func _draw_row(glow:bool)->void:
	var focus:=glow and not exposed
	var hue:=SUN if focus else Color("cbbca4")
	var col:=PALE if focus else Color("dfddd5")
	if exposed:
		hue=Type.PAPER.lerp(Color("ef9c86"),_age)
		col=Color("fff1e4")
	if focus or exposed:
		var diamond:=Vector2(21,50)
		var d:=12. if not button_pressed else 9.
		var amber:=Color("f5d19a") if not exposed else Color("d64934")
		for j:int in range(1,9):
			draw_circle(diamond,11.+j*4.,Color(amber,.052-.005*j))
		draw_colored_polygon(PackedVector2Array([diamond-Vector2(0,d),diamond+Vector2(d,0),diamond+Vector2(0,d),diamond-Vector2(d,0)]),amber)
	elif not _touch:
		draw_string(Type.SERIF,Vector2(12,59),str(_number),HORIZONTAL_ALIGNMENT_LEFT,-1,24,Color("a29379"))
	draw_string(Type.BOLD,Vector2(49,62),"["+title+"]",HORIZONTAL_ALIGNMENT_LEFT,-1,42 if _touch else 38,hue)
	draw_string(Type.SERIF,Vector2(49,115),words,HORIZONTAL_ALIGNMENT_LEFT,-1,_body_px,col)
	if marked:
		draw_string(Type.SERIF,Vector2(size.x-97.,59.),"已问",HORIZONTAL_ALIGNMENT_LEFT,-1,25,Color("a49a82"))
	if exposed:
		var tint:=Color("ca4439")
		tint.a=smoothstep(.0,.43,_age)
		var spacing:=33.+7.*smoothstep(.0,1.,_age)
		var start:=size.x-14.-spacing*4.
		for i:int in 4:
			draw_string(Type.BOLD,Vector2(start+i*spacing,63.),"〔禁忌〕"[i],HORIZONTAL_ALIGNMENT_LEFT,-1,36,tint)
