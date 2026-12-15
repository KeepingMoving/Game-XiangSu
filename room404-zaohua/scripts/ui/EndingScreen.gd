extends Control
## A read-only record of the last game frame. The owning HUD supplies one clock
## across relayouts; neither this scene nor its shader saves or awards anything.
signal selected(action:String)
const Type:=preload("res://scripts/ui/camera_type.gd")
const WEB_TYPE_AT:=.09
const FILM_AT:=.35
const PRINT_AT:=.60
const SEAL_AT:=.90
const OPEN_AT:=1.08
const SEAL_HIT:=1.045
var freeze_texture:ImageTexture
var _row:Dictionary
var _origin:=Vector2(.50,.50)
var _crop_height:=1.
var _red:=Type.RED
var _good:=false
var _phone:=false
var _ready_for_action:=false
var _age:=-1.
var _pending_timestamp:=""
var _seal_words:=""
var _bracket:=Color("d0a28e")
var _order:Array[CanvasItem]=[]
@onready var _picture:TextureRect=%Picture
@onready var _frame:Control=%CameraFrame
@onready var _title:Label=%Title
@onready var _seal:Control=%SealStamp
@onready var _exit:Button=%home
@onready var _retry:Button=%retry
@onready var _mat:ShaderMaterial=_picture.material

func _ready()->void:
	_order=[%NightTag,_title,%RuleLine,%BreachRule,%Epitaph,%RecordLine]
	%CornerBrackets.draw.connect(_draw_finder)
	_seal.draw.connect(_draw_stamp)
	for b:Button in [_retry,_exit]:
		Type.bare(b)
		b.disabled=true
		b.draw.connect(_draw_dot.bind(b))
		for event:Signal in [b.focus_entered,b.focus_exited,b.mouse_entered,b.mouse_exited]:
			event.connect(b.queue_redraw)
		b.pressed.connect(_press.bind(b))
		b.add_theme_color_override("font_color",Type.PAPER)
		b.add_theme_color_override("font_hover_color",Type.GOLD)
		b.add_theme_color_override("font_pressed_color",Type.RED)
		b.add_theme_color_override("font_focus_color",Type.GOLD)
	_retry.focus_neighbor_right=_retry.get_path_to(_exit)
	_exit.focus_neighbor_left=_exit.get_path_to(_retry)
	resized.connect(_layout)
	%Copy.hide()
	%Actions.hide()
	_frame.hide()

func _press(b:Button)->void:
	if not _ready_for_action:return
	_ready_for_action=false
	_retry.disabled=true
	_exit.disabled=true
	selected.emit(str(b.name))

func present(record:Dictionary,texture:ImageTexture,time:String,focus:Vector2,span:float,
		mobile:bool,cut_to_black:bool,age:float)->void:
	_row=record
	freeze_texture=texture
	_origin=focus
	_crop_height=span
	_phone=mobile
	_good=_row.is_good_ending
	_red=Type.GOLD if _good else Type.RED
	_bracket=Color("d5bd97") if _good else Color("d39b92")
	_picture.texture=freeze_texture
	%LastFrame.texture=null if cut_to_black else freeze_texture
	%LastFrame.visible=not cut_to_black and freeze_texture!=null
	_mat.set_shader_parameter("daylight",_good)
	# Free the live 3D visitor first. A cold font atlas on the same
	# WebGL frame could starve the impact sound. Use the existing black
	# interval without postponing the shutter, image, stamp or input.
	if OS.has_feature("web") and cut_to_black and age<WEB_TYPE_AT:
		_pending_timestamp=time
	else:
		_set_record(time)
	seek(age)

func _set_record(time:String)->void:
	var label:Label=%Timestamp
	label.text=("楼道监控 · " if _good else "监控中断 · ")+time
	label.accessibility_name=_row.cam_prefix+"，"+label.text
	_tint(label,Type.GOLD if _good else Color("ce544a"))
	%NightTag.text=_row.night_tag
	_tint(%NightTag,Type.GOLD)
	_title.text=_row.title
	_tint(_title,Type.PAPER)
	_seal_words=_row.seal_text
	_seal.accessibility_name=_seal_words
	%BreachRule.text=_row.breach_rule
	_tint(%BreachRule,_red)
	%Epitaph.text=_row.epitaph
	_tint(%Epitaph,Type.PAPER)
	%Achievement.text="◆ "+str(_row.get("record_label","解锁成就"))+"："+str(_row.achievement_name)
	_tint(%Achievement,Type.GOLD)
	_retry.text=_row.get("retry_text","重新入驻")
	%Copy.show()
	_frame.show()
	_layout()

func _tint(l:Label,color:Color)->void:
	l.add_theme_color_override("font_color",color)

func _box(n:Control,x:float,y:float,w:float,h:float)->void:
	n.position=Vector2(roundf(x),roundf(y))
	n.size=Vector2(roundf(w),roundf(h))

func _layout()->void:
	if not is_node_ready() or _pending_timestamp or _row.is_empty() or size.x<=1.:return
	# Nominal typography is in a 1280 × 720 point space. Preserve the left
	# camera's aspect and scale text as a group on smaller landscape screens.
	var k:=minf(size.x/1280.,size.y/720.)
	var w:=size.x/k
	var h:=size.y/k
	%Page.scale=Vector2.ONE*k
	%Page.size=Vector2(w,h)
	var camera_w:=minf(w*.38,h*.98)
	var camera_h:=minf(h*.816,camera_w*1.145)
	var gap:=clampf(w*.051,46.,92.)
	var content_w:=minf(720.,w-camera_w-gap-w*.096)
	var margin:float=(w-camera_w-content_w-gap)*.5
	_box(_frame,margin,(h-camera_h)*.5,camera_w,camera_h)
	_box(%Timestamp,32.,21.,camera_w-57.,41.)
	%Timestamp.add_theme_font_size_override("font_size",22 if _phone else 18)
	%CornerBrackets.queue_redraw()
	_crop()
	var x:=margin+camera_w+gap
	var type_scale:=1. if not _phone else clampf(content_w/522.,1.,1.24)
	var body:=content_w/type_scale
	%Copy.scale=Vector2.ONE*type_scale
	var mark_width:=27. if _seal_words.length()<=2 else 49.
	var title_size:=Type.fit(Type.BOLD,_title.text,body-mark_width-19.,38,24)
	_title.add_theme_font_size_override("font_size",title_size)
	var length:=ceilf(Type.BOLD.get_string_size(_title.text,0,-1,title_size).x)
	_box(%NightTag,0,0,body,36.)
	_box(_title,-1,30,length+3,68.)
	_box(_seal,length+14,41,mark_width,46.)
	_seal.pivot_offset=_seal.size*.5
	_seal.queue_redraw()
	_box(%RuleLine,0,112,body,1)
	_box(%BreachRule,0,134,body,34)
	%Epitaph.text=_break_prose(_row.epitaph,body)
	_box(%Epitaph,0,190,body,100)
	# Use the actual shaped height, including Chinese punctuation, for each
	# paragraph. Do not push a short epitaph down to the height of a long one.
	var rule_h:=maxf(34.,_paragraph(%BreachRule,body,20,4))
	_box(%BreachRule,0,134,body,rule_h)
	var prose_y:=134.+rule_h+19.
	var prose_h:=_paragraph(%Epitaph,body,21,8)
	_box(%Epitaph,0,prose_y,body,prose_h+3.)
	var line_y:=prose_y+maxf(prose_h,69.)+24.
	_box(%RecordLine,0,line_y,body,1)
	_box(%Achievement,0,line_y+15,body,42)
	var height:float=line_y+59.
	var y:float=(h-height*type_scale)*.5-35.
	_box(%Copy,x,y,body,height)
	var btn_w:=161. if _retry.text.length()<=4 else 184.
	var actions_y:float=minf(h-90.,maxf(y+height*type_scale+38.,h*.788))
	_box(%Actions,x+content_w-btn_w-155.,actions_y,btn_w+155.,80.)
	_box(_retry,0,0,btn_w,80)
	_box(%Separator,btn_w,29,1,22)
	_box(_exit,btn_w+3.,0,152.,80.)
	for button:Button in [_retry,_exit]:
		button.add_theme_font_size_override("font_size",24 if _phone else 22)

## Break at a sentence boundary when both clauses fit. Automatic wrapping
## remains enabled for short tablets and unusually long visitor reviews.
func _break_prose(text:String,width:float)->String:
	if Type.SERIF.get_string_size(text,0,-1,21).x<=width:return text
	var cut:=0
	var score:=INF
	var clauses:=PackedStringArray()
	var last:=0
	for index:int in range(1,text.length()-2):
		if text[index] not in "。？！；，、":continue
		clauses.append(text.substr(last,index+1-last))
		last=index+1
		var left:=Type.SERIF.get_string_size(text.left(last),0,-1,21).x
		var right:=Type.SERIF.get_string_size(text.substr(last),0,-1,21).x
		if maxf(left,right)>width-2.:continue
		var cost:=absf(left-right)+(265. if text[index] in "，、" else 0.)
		if cost<score:
			score=cost
			cut=last
	if cut:return text.insert(cut,"\n")
	clauses.append(text.substr(last))
	var words:=""
	var rows:=PackedStringArray()
	for clause:String in clauses:
		if words and Type.SERIF.get_string_size(words+clause,0,-1,21).x>width-2.:
			rows.append(words)
			words=""
		words+=clause
	rows.append(words)
	return "\n".join(rows)

func _paragraph(l:Label,width:float,px:int,leading:int)->float:
	var font:=l.get_theme_font("font")
	var breaks:=font.get_string_size("口",0,width,px)
	var lines:=l.get_line_count()
	return maxf(l.get_minimum_size().y,breaks.y*maxi(lines,1)+leading*maxi(lines-1,0))

func _crop()->void:
	if not freeze_texture:return
	var size_px:=freeze_texture.get_size()
	var span:=Vector2(1.,1.)
	var aspect:float=_frame.size.aspect()/size_px.aspect()
	span.y=minf(_crop_height,1./aspect)
	span.x=span.y*aspect
	var start:=(_origin-span*.5).clamp(Vector2.ZERO,Vector2.ONE-span)
	_mat.set_shader_parameter("crop_start",start)
	_mat.set_shader_parameter("crop_span",span)

func _draw_finder()->void:
	var n:Control=%CornerBrackets
	for step:int in 40:
		n.draw_rect(Rect2(0,step*2,n.size.x,2),Color(.015,.008,.006,.81*pow(1.-step/40.,1.62)))
	Type.brackets(n,Rect2(Vector2(13,13),n.size-Vector2(26,26)),30.,_bracket,1.)

func _draw_stamp()->void:
	_seal.draw_rect(Rect2(Vector2.ONE,_seal.size-Vector2(2,2)),_red,false,2.)
	for i:int in mini(4,_seal_words.length()):
		var column:float=0. if _seal_words.length()<3 else (1.-floori(i/2.))*21.-10.5
		var x:=roundf(_seal.size.x*.5-9.+column)
		_seal.draw_string(Type.BOLD,Vector2(x,20.+19.*(i%2)),_seal_words[i],0,-1,18,_red)

func _draw_dot(b:Button)->void:
	if _ready_for_action and (b.is_hovered() or b.has_focus()):
		var px:=b.get_theme_font_size("font_size")
		var left:=.5*(b.size.x-Type.BOLD.get_string_size(b.text,0,-1,px).x)
		b.draw_circle(Vector2(left-14.,b.size.y*.5+1.),4.,Type.RED,true,-1.,true)

func seek(t:float)->void:
	if _age>=OPEN_AT+.19 and t>=OPEN_AT+.19:return
	_age=t
	if _pending_timestamp:
		if t<WEB_TYPE_AT:return
		var time:=_pending_timestamp
		_pending_timestamp=""
		_set_record(time)
	%Film.modulate.a=smoothstep(0.,FILM_AT,t) if %LastFrame.visible else 1.
	if t>=FILM_AT:
		%LastFrame.hide()
		%LastFrame.texture=null
	var fade:=smoothstep(FILM_AT,PRINT_AT,t)
	_frame.modulate.a=fade
	_mat.set_shader_parameter("interference",(1.-fade)*.62)
	for i:int in _order.size():
		var at:=PRINT_AT+i*.027
		_order[i].modulate.a=smoothstep(at,at+.165,t)
	_seal.visible=t>=SEAL_AT
	var impact:=clampf((t-SEAL_AT)/.18,0.,1.)
	_seal.scale=Vector2.ONE*(1.6-.6*impact*impact)
	_seal.modulate.a=smoothstep(0.,.36,impact)
	var open:=t>=OPEN_AT
	%Achievement.modulate.a=smoothstep(OPEN_AT,OPEN_AT+.145,t)
	%Actions.visible=open
	%Actions.modulate.a=smoothstep(OPEN_AT,OPEN_AT+.18,t)
	if open and not _ready_for_action:
		_ready_for_action=true
		_retry.disabled=false
		_exit.disabled=false
		if not _phone:_retry.grab_focus()
