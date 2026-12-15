extends RefCounted
## Art direction shared by the tenant's documents, cast captions and property notices.
const InkButton := preload("res://scripts/ui/action_label.gd")
const Grain := preload("res://scripts/ui/fibre.gdshader")
const SONG := preload("res://room404/assets/song.ttf")
const SANS := preload("res://room404/assets/sans.ttf")
const RED := Color("a12b1f")
const JADE := Color("24594b")
const INK := Color("352922")
const CREAM := Color("ffeec9")
const BRASS := Color("d2ae69")
const OIL := Color("162721")
const BLUE := Color("1d4b59")
const PEN := Color("324c62")
const P := preload("res://room404/ui/print_shop.gd")
var p: P

func _init(printer: P) -> void:
	p = printer

func label(parent:Control,r:Rect2,value:String,px:int,tint:Color=INK,serif:bool=false,align:int=0,wrap:bool=false) -> Label:
	var l:Label=p.text(parent,r,value,px,tint,0,align,wrap)
	l.add_theme_font_override("font",SONG if serif else SANS)
	l.add_theme_constant_override("line_spacing",-roundi(px*(.19 if serif else .10)))
	return l

func fit(parent:Control,r:Rect2,value:String,px:int,tint:Color=INK,serif:bool=false,align:int=0) -> Label:
	var f:Font=SONG if serif else SANS
	while px>17 and f.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>r.size.x-2: px-=1
	return label(parent,r,value,px,tint,serif,align)

func button(parent:Control,r:Rect2,id:String,value:String,kind:String="metal",tint:Color=JADE,px:int=38,icon:String="") -> InkButton:
	var b:=InkButton.new()
	b.name=id
	b.kind=kind
	b.px=px
	b.tint=tint
	b.glyph=icon
	b.caption=value
	b.size=r.size
	b.position=r.position
	if p.chosen.is_valid():b.pressed.connect(p.chosen.bind(id))
	parent.add_child(b)
	return b

func texture(parent:Control,r:Rect2,kind:int,tint:Color=Color.WHITE,strength:float=1.0) -> ColorRect:
	var paper:=p.flat(parent,r,tint)
	var shader:=ShaderMaterial.new()
	shader.shader=Grain
	shader.set_shader_parameter("kind",kind)
	shader.set_shader_parameter("extent",r.size)
	shader.set_shader_parameter("strength",strength)
	paper.material=shader
	return paper

func sheet(parent:Control,r:Rect2,tilt:float=0.,tint:Color=Color("f7e5bc"),leaves:bool=true) -> Control:
	var paper:=p.layer(parent,r,tilt)
	var edge:=Rect2(Vector2.ZERO,r.size)
	p.shadow(paper,edge,Vector2(6,15))
	if leaves:
		for i:int in [2,1]:
			var back:=texture(paper,Rect2(i*3,i*6,r.size.x-4,r.size.y),0,tint.darkened(.12*i))
			back.rotation_degrees=(-.6 if i==2 else .45)
	texture(paper,edge,0,tint)
	return paper

func tape(parent:Control,at:Vector2,length:float,tilt:float,wide:float=51.) -> Control:
	var band:Control=p.layer(parent,Rect2(at-Vector2(length,wide)*.5,Vector2(length,wide)),tilt)
	texture(band,Rect2(Vector2.ZERO,band.size),2,Color("E6CE95AB"))
	return band

func divider(parent:Control,x:float,y:float,w:float,tint:Color=Color("7555386f"),dashed:bool=false) -> void:
	if dashed:
		var dash:=p.layer(parent,Rect2(x,y,w,4.))
		dash.draw.connect(func()->void: dash.draw_dashed_line(Vector2.ZERO,Vector2(w,0),tint,2.,9.))
	else: p.flat(parent,Rect2(x,y,w,2),tint)

func pins(parent:Control,x:float,y:float,col:Color=RED) -> void:
	var pin:=p.layer(parent,Rect2(x-16,y-16,32,32))
	pin.draw.connect(func()->void:
		pin.draw_circle(Vector2(20,23),15,Color("24160787"))
		pin.draw_circle(Vector2(16,18),15,col.darkened(.48))
		pin.draw_circle(Vector2(16,15),14,col)
		pin.draw_circle(Vector2(15,14),10,col.lightened(.16))
		pin.draw_arc(Vector2(15,14),9.,PI,4.6,12,Color("fff9d498"),3.,true))

func punch(parent:Control,at:Vector2,height:float,step:int=44) -> void:
	var holes:=p.layer(parent,Rect2(at,Vector2(42,height)))
	holes.draw.connect(func()->void:
		for y:int in range(4,int(height),step):
			holes.draw_circle(Vector2(12,y+2),7,Color("fff1be"))
			holes.draw_circle(Vector2(12,y),7,Color("835539"))
			holes.draw_circle(Vector2(12,y-1),6,Color("322318")))

func stamp(parent:Control,r:Rect2,text:String,angle:float=-8.,col:Color=RED) -> Control:
	var node:=p.layer(parent,r,angle)
	var w:float=r.size.x
	var h:float=r.size.y
	for pad:int in [1,9]:
		var line:float=5. if pad==1 else 1.8
		for y:float in [float(pad),h-pad-line]: p.flat(node,Rect2(pad,y,w-2*pad,line),col)
		for x:float in [float(pad),w-pad-line]: p.flat(node,Rect2(x,pad,line,h-2*pad),col)
	fit(node,Rect2(12,-2,w-24,h),text,roundi(h*.64),col,true,1)
	var rub:=p.layer(node,Rect2(0,0,w,h))
	rub.draw.connect(func()->void:
		var dice:=RandomNumberGenerator.new()
		dice.seed=408
		for i:int in int(w*.94):
			rub.draw_rect(Rect2(dice.randf()*w,dice.randf()*h,1.+dice.randf()*5.,1.+dice.randf()*2.8),Color("F6E2B768")))
	return node

func card(parent:Control,r:Rect2,tilt:float=0.) -> Control:
	var n:=p.layer(parent,r,tilt)
	var f:=Rect2(Vector2.ZERO,r.size)
	p.shadow(n,f.grow(18))
	texture(n,f.grow(17),3,Color("724325"))
	texture(n,f.grow(9),3,Color("aa7043"))
	var paper:=sheet(n,f.grow(-15),0.,Color("f9e8be"))
	p.clip(n,f.size.x)
	return paper

static func slide(n:Control,offset:Vector2,seconds:float=.22) -> void:
	# A new answer can arrive before the previous ink has settled.
	if n.has_meta("slide_ink"):
		var last:Tween=n.get_meta("slide_ink")
		if last.is_valid():
			last.kill()
			n.position=n.get_meta("rest_position")
			n.modulate.a=n.get_meta("rest_opacity")
	var t:=n.create_tween().set_parallel(true)
	n.set_meta("slide_ink",t)
	n.set_meta("rest_position",n.position)
	n.set_meta("rest_opacity",n.modulate.a)
	t.tween_property(n,"position",n.position,seconds).from(n.position+offset).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(n,"modulate:a",n.modulate.a,seconds*.64).from(.0)

## Two balanced lines, even at fractional viewport scales. Prefer a pause to a mid-sentence break.
static func caption(l:Label,msg:String,pt:int=41,font:Font=SANS)->void:
	var w:=l.size.x-16.
	var text:=msg
	l.autowrap_mode=TextServer.AUTOWRAP_OFF
	if font.get_string_size(msg,0,-1,pt).x>w:
		var cut:=0
		var best:=INF
		for j:int in range(1,msg.length()):
			if msg[j] in "，。；、？！…）”！.": continue
			var lx:=font.get_string_size(msg.left(j),0,-1,pt).x
			var rx:=font.get_string_size(msg.substr(j),0,-1,pt).x
			var cost:=maxf(lx,rx)+(.0 if msg[j-1] in "，。；、？！…）" else pt*3.5)
			if maxf(lx,rx)>w: cost+=w
			if cost<best:
				best=cost
				cut=j
		text=msg.left(cut)+"\n"+msg.substr(cut)
		while pt>25 and font.get_multiline_string_size(text,0,-1.,pt).x>w: pt-=1
	l.text=text
	l.add_theme_font_size_override("font_size",pt)
	l.add_theme_constant_override("line_spacing",-roundi(pt*.235))

## Fit complete multi-line originals, including line breaks in a carbon copy.
func paragraph(parent:Control,r:Rect2,words:String,px:int,tone:Color=INK,serif:bool=false,align:int=0)->Label:
	var font:Font=SONG if serif else SANS
	var line_gap:=-roundi(px*(.12 if serif else .036))
	var flags:=TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
	while px>21:
		var needed:=font.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,r.size.x-4,px,-1,flags).y
		if needed<=r.size.y:break
		px-=1
		line_gap=-roundi(px*(.12 if serif else .036))
	var value:=label(parent,r,words,px,tone,serif,align,true)
	value.add_theme_constant_override("line_spacing",line_gap)
	value.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	return value

## Colons are valid in the lease command vocabulary but invalid in Godot node names.
func option(parent:Control,r:Rect2,row:Array,kind:String="index",tint:Color=JADE,px:int=37,icon:String="")->InkButton:
	var id:String=row[0]
	var item:=button(parent,r,id.replace(":","_"),row[1],kind,tint,px,icon)
	item.set_meta("story_id",id)
	item.disabled=row.size()>=4 and not row[3]
	if item.disabled:
		item.modulate=Color(.84,.79,.74,.73)
	return item
