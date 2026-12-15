extends Control
## 1600 x 900 nominal layout. Hit areas and drawing share this single local coordinate space.
const Type:=preload("res://scripts/ui/camera_type.gd")
const SONG:=Type.SERIF
const HEAVY:=Type.BOLD
const IVORY:=Color("f6efde")
const GOLD:=Color("d9b780")
const DUST:=Color("bbb4a1")
const RED:=Color("ec6958")
const INK:=Color("090d0d")
const BLUE:=Color("92c1cb")
const LINE:=Color("d7c6974e")
const Bright:=Color("f5d79f")
var s:Dictionary
var game
var w:=1600.
var h:=900.
var margin:=.0
var u:=1.
var left:=0.
var top:=0.
var elapsed:=0.
var hits:Dictionary={}
var nav:Array[String]=[]
var hover:=""
var armed:=""
var pressed:=""
var revision:=-1
var surfaces:=preload("res://scripts/story/physical_surfaces.gd").new()
var last_focus:=""
var _gradients:Dictionary={}
var _strings:Dictionary={}
var bounds_errors:Array[String]=[]
var inspect:=false

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR

func ramp(r:Rect2,from:Color,to:Color,vertical:bool=false)->void:
	var k:=[from,to,vertical]
	if k not in _gradients:
		var v:=GradientTexture2D.new()
		v.gradient=Gradient.new()
		v.gradient.colors=PackedColorArray([from,to])
		v.fill_to=Vector2.DOWN if vertical else Vector2.RIGHT
		v.width=4 if vertical else 180
		v.height=180 if vertical else 4
		_gradients[k]=v
	draw_texture_rect(_gradients[k],r,false)

func shade(r:Rect2,alpha:float=.94)->void:
	draw_rect(r,Color(INK,alpha))

func rule(x:float,y:float,width:float,tone:Color=LINE)->void:
	draw_rect(Rect2(x,y,width,1.),tone)

func measure(t:String,px:int,f:Font=SONG)->float:
	return f.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x

func txt(t:String,x:float,y:float,px:int,tint:Color=IVORY,f:Font=SONG,width:float=-1.,align:int=0,shadow:bool=true)->void:
	if not t:return
	var pt:=px
	if width>0.:pt=Type.fit(f,t,width,px,16)
	var at:=Vector2(roundf(x),roundf(y+f.get_ascent(pt)))
	if inspect and (x<-.5 or y<-.5 or x+minf(width if width>0 else INF,measure(t,pt,f))>w+2. or y+pt>h+2.):
		var detail:="%s / %s  %s  (%.0f, %.0f)"%[s.mode,s.page,t.left(26),x,y]
		if detail not in bounds_errors:bounds_errors.append(detail)
	if shadow:draw_string(f,at+Vector2(1.,2.),t,align,width,pt,Color(.008,.013,.012,tint.a*.82))
	draw_string(f,at,t,align,width,pt,tint)

func wrap_copy(t:String,width:float,px:int,f:Font=SONG)->PackedStringArray:
	var key:=[t,roundi(width),px,f]
	if key in _strings:return _strings[key]
	var result:=PackedStringArray()
	for para:String in t.split("\n"):
		var remaining:=para
		if not para:result.append("")
		while not remaining.is_empty():
			var cut:=mini(remaining.length(),maxi(1,floori(width/px)))
			while cut>1 and measure(remaining.left(cut),px,f)>width:cut-=1
			while cut<remaining.length() and measure(remaining.left(cut+1),px,f)<=width:cut+=1
			if cut<remaining.length() and cut>2:
				while cut>3 and (remaining[cut] in "！？，。．：、；》）」】…％”" or remaining.length()-cut<3):cut-=1
				if remaining[cut-1] in "（“「《【":cut-=1
			result.append(remaining.left(cut))
			remaining=remaining.substr(cut)
	if _strings.size()>340:_strings.clear()
	_strings[key]=result
	return result

func prose(words:String,r:Rect2,px:int,tone:Color=IVORY,lead:int=9,f:Font=SONG,minimum:int=19)->float:
	if not words:return 0.
	var lines:=wrap_copy(words,r.size.x,px,f)
	while px>minimum and lines.size()*(px+lead)>r.size.y:
		px-=1
		lines=wrap_copy(words,r.size.x,px,f)
	if inspect and lines.size()*(px+lead)>r.size.y+1.:
		var detail:="%s / %s  行高 %d 超过 %.0f  %s"%[s.mode,s.page,lines.size()*(px+lead),r.size.y,words.left(22)]
		if detail not in bounds_errors:bounds_errors.append(detail)
	for i:int in lines.size():txt(lines[i],r.position.x,r.position.y+(px+lead)*i,px,tone,f)
	return lines.size()*(px+lead)

func region(id:String,r:Rect2,tab:bool=true)->void:
	if not id:return
	hits[id]=r
	if tab and id not in nav:nav.append(id)
	if inspect and (r.position.x<-.2 or r.position.y<-.2 or r.end.x>w+.2 or r.end.y>h+.2):
		var mistake:="控件越界 "+id+" "+str(r)
		if mistake not in bounds_errors:bounds_errors.append(mistake)

func hit(at:Vector2)->String:
	if revision!=game.revision:return ""
	var keys:=hits.keys()
	keys.reverse()
	for key:String in keys:
		if hits[key].has_point(at/u) and surfaces.contains(key,at):return key
	return ""

func focused(id:String)->bool:
	return id!="" and id in [hover,armed,pressed]

func diamond(at:Vector2,rad:float,tint:Color=GOLD)->void:
	var v:=PackedVector2Array([at+Vector2.UP*rad,at+Vector2.RIGHT*rad,at+Vector2.DOWN*rad,at+Vector2.LEFT*rad])
	draw_colored_polygon(v,tint)

func button(id:String,label:String,r:Rect2,px:int=29,tint:Color=IVORY,active:bool=true)->void:
	var on:=focused(id) and active
	var x:=r.position.x+28.
	var y:=r.get_center().y
	if on:
		ramp(Rect2(r.position.x-8,r.position.y+4,r.size.x,r.size.y-8),Color("8e352e77"),Color("51191d00"))
		diamond(Vector2(r.position.x+7.,y),8.,Bright)
	if active:region(id,r)
	txt(label,x,y-.65*px,px,(Bright if on else tint) if active else Color("787a72"),SONG,r.size.x-34.)

func stamp(words:String,x:float,y:float,px:int=22,tint:Color=Color("c34b3e"))->void:
	var width:=px+12.
	var height:=words.length()*px*1.11+9.
	draw_rect(Rect2(x,y,width,height),tint,false,2.)
	for i:int in words.length():txt(words[i],x+6.,y+3.+px*1.11*i,px,tint,HEAVY,-1.,0,false)

func bar(x:float,y:float,length:float,value:float,tint:Color=GOLD)->void:
	rule(x,y+3.,length,Color("cec4a568"))
	var amount:=length*clampf(value,.0,1.)
	if amount>0.:
		draw_rect(Rect2(x,y,amount,6),tint)
		draw_rect(Rect2(x+amount-1.,y-4.,2.,14.),Color(Bright,tint.a))

func cover(tex:Texture2D,r:Rect2,part:Rect2=Rect2(0.,0.,1.,1.),tint:Color=Color.WHITE)->void:
	var available:Vector2=tex.get_size()*part.size
	var aspect:float=r.size.aspect()
	var crop:=Vector2(minf(available.x,available.y*aspect),minf(available.y,available.x/aspect))
	var start:=tex.get_size()*part.position+(available-crop)*.5
	draw_texture_rect_region(tex,r,Rect2(start,crop),tint)

func fit()->void:
	u=minf(size.x/1600.,size.y/900.)
	if u<=0.:return
	w=size.x/u
	h=size.y/u
	top=(h-900.)*.5
	left=(w-1600.)*.5
	var inset:Vector4=DeviceAdapter.safe_margins()
	margin=maxf(50.,maxf(inset.x,inset.z)/u+24.)
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*u)
	hits.clear()
	nav.clear()
	if revision!=game.revision:
		revision=game.revision
		hover=""
		armed=""
		pressed=""
