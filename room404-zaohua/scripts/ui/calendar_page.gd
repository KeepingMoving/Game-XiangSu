extends RefCounted
## The table and the binder share one printed leaf. Only the session decides
## which objects are usable and which dates have actually been turned.
const Print:=preload("res://room404/ui/print_shop.gd")
const Ink:=preload("res://scripts/ui/ink.gd")
const PaperHit:=preload("res://scripts/ui/paper_hit.gd")
const Art:=preload("res://scripts/ui/calendar_print.gd")
const PEN_PRESSURE:=preload("res://scripts/ui/paper_ink.gdshader")
const FOLD:=preload("res://scripts/ui/paper_fold.gdshader")
const Almanac:=preload("res://scripts/story/almanac.gd")
const DESK:=Vector2(1800,960)
const LEAF:=Rect2(0,0,1110,804)
const TEAL:=Color("214e4a")
const VERMILION:=Color("a13b29")
var p:Print
var a:Ink

func _init(printer:Print)->void:
	p=printer
	a=Ink.new(p)

static func _line(book:Dictionary,key:String,n:int)->String:
	var values:Variant=book.get(key)
	if values is Array and n>=0 and n<values.size() and values[n] is String:return values[n]
	return ""

func lay_out(root:Control,g,turning:bool)->void:
	var s:Dictionary=g.s
	var n:int=s.night
	var back:bool=s.page=="diary"
	var desk:=p.layer(root,Rect2((root.size-DESK)*.5,DESK))
	var area:=Rect2(Vector2.ZERO,DESK)
	p.shadow(desk,area.grow(16),Vector2(9,24))
	a.texture(desk,area.grow(14),3,Color("4a291c"))
	a.texture(desk,area,3,Color("855334"))
	var joints:=p.layer(desk,area)
	joints.draw.connect(Art.wood.bind(joints))
	var actions:Dictionary={}
	for row:Array in s.list:actions[row[0]]=row
	var objects:=p.layer(desk,Rect2(0,0,581,788))
	var cup:=_cup(objects,"cup" in actions)
	var receipt:=_under_glass(objects,actions.has("letter") or actions.has("align"),"handover" in actions)
	if back:objects.modulate=Color(.61,.59,.54)
	var pad:=p.layer(desk,Rect2(626,85,1110,804),-.8)
	_binding(pad)
	var page:=p.layer(pad,LEAF)
	if back:_reverse(page,n,s.body,_line(g.book,"ink",n),"翻回正面")
	else:_front(page,n,_line(g.book,"daily",n))
	if turning:_flip(pad,g.book,n,back)
	var hooks:=p.layer(pad,LEAF)
	hooks.draw.connect(Art.hooks.bind(hooks))
	var turn:="table" if back else "diary"
	if turn in actions:PaperHit.new().mount(pad,LEAF,actions[turn],"leaf",TEAL)
	if "handover" in actions:PaperHit.new().mount(receipt,Rect2(Vector2.ZERO,receipt.size),actions.handover,"glass",TEAL)
	if "cup" in actions:PaperHit.new().mount(cup,Rect2(Vector2.ZERO,cup.size),actions.cup,"cup",TEAL)
	for id:String in ["letter","align"]:
		if id in actions:_loose_ticket(desk,actions[id])
	if "close" in actions:a.option(desk,Rect2(71,798,460,113),actions.close,"tag",Ink.JADE,43,"back")

func _cup(objects:Control,available:bool)->Control:
	var cup:=p.layer(objects,Rect2(53,35,503,272))
	var saucer:=p.layer(cup,Rect2(0,0,363,267))
	saucer.draw.connect(Art.mug.bind(saucer))
	if not available:return cup
	var note:=a.sheet(cup,Rect2(327,60,162,148),6.4,Color("efdaaa"),false)
	a.tape(note,Vector2(66,2),108,-4.,35.)
	a.fit(note,Rect2(11,15,144,60),"轻敲",39,TEAL,true,1)
	a.fit(note,Rect2(11,69,144,60),"杯沿",39,TEAL,true,1)
	return cup

func _under_glass(objects:Control,extra:bool,available:bool)->Control:
	var h:=293. if extra else 360.
	var box:=p.layer(objects,Rect2(57,335. if extra else 370.,505,h),-3.5)
	var stub:=a.sheet(box,Rect2(36,-13,449,h-5),7.3,Color("c09664"),false)
	a.divider(stub,14,39,420,Color("6630248b"),true)
	var slip:=a.sheet(box,Rect2(0,0,505,h),.0,Color("c8d9c8"),false)
	a.punch(slip,Vector2(9,32),h-50,37)
	a.divider(slip,52,100,410,TEAL)
	a.divider(slip,52,107,410,TEAL)
	a.fit(slip,Rect2(54,13,407,83),"短住交接联",51,TEAL,true,1)
	a.fit(slip,Rect2(64,116,386,68),"四栋  404　　　玖佰元整",33,Ink.PEN)
	if not extra:
		a.stamp(slip,Rect2(256,174,190,62),"住户留存",-7.,Color("904638d4"))
		a.fit(slip,Rect2(64,176,177,60),"第 04 号",30,TEAL,true)
	a.divider(slip,52,h-98.,418,Color("315e61a3"),true)
	if available:a.fit(slip,Rect2(57,h-95.,398,86),"掀开玻璃",41,TEAL,true,1)
	var glass:=p.layer(box,Rect2(-18,-21,541,h+43))
	glass.draw.connect(Art.glass.bind(glass))
	return box

func _loose_ticket(desk:Control,row:Array)->void:
	var red:bool=row[0]=="align"
	var card:=a.sheet(desk,Rect2(66,666,484,104),2.2,Color("f0afa0") if red else Color("f5daa2"),false)
	for x:int in [15,434]:a.punch(card,Vector2(x,13),77,28)
	a.fit(card,Rect2(52,5,380,94),row[1],36,VERMILION if red else TEAL,true,1)
	PaperHit.new().mount(card,Rect2(Vector2.ZERO,card.size),row,"ticket",TEAL)

func _binding(pad:Control)->void:
	var board:=LEAF.grow_individual(24,38,24,34)
	p.shadow(pad,board,Vector2(8,21))
	a.texture(pad,board,1,Color("28473a"))
	p.flat(pad,board.grow(-8),Color("94663d"))
	p.flat(pad,board.grow(-12),Color("253f37"))
	for i:int in range(7,0,-1):
		p.flat(pad,Rect2(i*1.4,i*3.1,LEAF.size.x,LEAF.size.y),Color("e9cf9c") if i%2 else Color("b79569"))

func _front(page:Control,n:int,daily:String)->void:
	a.texture(page,LEAF,0,Color("faebc8"))
	var frame:=p.layer(page,LEAF)
	frame.draw.connect(Art.frame.bind(frame))
	a.fit(page,Rect2(101,62,396,85),"幸 福 小 区",54,TEAL,true)
	a.fit(page,Rect2(639,70,378,75),"四 栋　·　老 黄 历",36,VERMILION,true,2)
	var print_area:=p.layer(page,Rect2(87,177,633,337))
	print_area.draw.connect(Art.neighbourhood.bind(print_area,n))
	_stain(print_area,.0)
	a.fit(page,Rect2(753,169,258,82),Almanac.NIGHTS[n][0],48,VERMILION,true,1)
	a.fit(page,Rect2(741,203,280,315),str(14+n),219,TEAL,true,1)
	a.divider(page,87,523,934,TEAL)
	a.divider(page,87,530,934,TEAL)
	if daily:
		var line:=a.paragraph(page,Rect2(87,547,934,119),daily,53 if daily.length()<=7 else 44,Ink.INK,true,1)
		line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		if daily.length()<=7:
			var ornament:=p.layer(page,LEAF)
			ornament.draw.connect(Art.flourish.bind(ornament))
	_cut(page,n)
	_footer(page,"翻看纸背")

func _reverse(page:Control,n:int,words:String,ink:String,turn:String)->void:
	a.texture(page,LEAF,0,Color("f5e4bd"))
	var bleed:=p.layer(page,Rect2(396,249,633,337))
	bleed.scale.x=-1.
	bleed.modulate=Color(1,1,1,.055)
	bleed.draw.connect(Art.neighbourhood.bind(bleed,n))
	a.fit(page,Rect2(81,65,611,74),"%d 日　　　%s"%[14+n,Almanac.NIGHTS[n][0]],43,TEAL,true)
	if n>=4:a.stamp(page,Rect2(800,64,220,74),"四栋 404",3.2,Color("954536bd"))
	else:a.fit(page,Rect2(706,70,315,63),"四栋　404",34,Color("936d4c"),true,2)
	a.divider(page,79,141,949,Color("a54632a1"))
	a.divider(page,79,148,949,Color("a5463262"))
	for y:int in range(230,660,66):a.divider(page,79,y,949,Color("32545628"))
	if words:
		var pencil:=a.paragraph(page,Rect2(86,170,939,365 if ink else 482),words,45,Color("373635"),true)
		pencil.name="OriginalText"
		pencil.rotation_degrees=-.36
		_pen(pencil,-.085)
	if ink:
		var blue:=a.paragraph(page,Rect2(101,535,902,126),ink,40,Color("184886"),false,2)
		blue.name="MarginInk"
		blue.rotation_degrees=-1.4
		_pen(blue,-.19)
	_cut(page,n)
	_footer(page,turn)

func _cut(page:Control,n:int)->void:
	if n>6:return
	var cut:=p.layer(page,Rect2(1090,173.+n*70.,20,30))
	cut.draw.connect(func()->void:
		cut.draw_colored_polygon(PackedVector2Array([Vector2(21,0),Vector2(0,16),Vector2(21,30)]),Color("946841"))
		cut.draw_line(Vector2(1,16),Vector2(19,28),Color("fcda9e"),4.,true))

func _pen(label:Label,slant:float)->void:
	var font:=FontVariation.new()
	font.base_font=label.get_theme_font("font")
	font.variation_transform=Transform2D(Vector2.RIGHT,Vector2(slant,1.),Vector2.ZERO)
	label.add_theme_font_override("font",font)
	_stain(label,1.6 if slant<-.1 else .95)

func _stain(node:CanvasItem,pressure:float)->void:
	var ink:=ShaderMaterial.new()
	ink.shader=PEN_PRESSURE
	ink.set_shader_parameter("pressure",pressure)
	node.material=ink

func _footer(page:Control,turn:String)->void:
	a.divider(page,86,672,936,Color("966f4680"),true)
	a.fit(page,Rect2(84,687,439,77),"幸福小区　·　住户留存",30,Color("795530"),true)
	if turn:a.fit(page,Rect2(617,682,362,82),turn,41,VERMILION,true,2)

func _flip(pad:Control,book:Dictionary,n:int,to_back:bool)->void:
	# Peel the old leaf from its edge, leaving the rings fixed. The paper roll
	# and shadow move together. A pause, resize or dismissal frees the tween.
	var mask:=p.layer(pad,LEAF)
	mask.clip_contents=true
	var old:=p.layer(mask,LEAF)
	if to_back:_front(old,n,_line(book,"daily",n))
	else:_reverse(old,n,_line(book,"diary",n),_line(book,"ink",n),"翻回正面")
	var roll:=p.flat(pad,Rect2(0,0,LEAF.size.x,1),Color.WHITE)
	var fold:=ShaderMaterial.new()
	fold.shader=FOLD
	roll.material=fold
	roll.scale.y=1. if to_back else -1.
	roll.modulate.a=.0
	var tween:=mask.create_tween()
	tween.tween_method(func(t:float)->void:
		var lift:=sin(PI*t)
		mask.size.y=LEAF.size.y*(1.-t)
		if not to_back:
			mask.position.y=LEAF.size.y*t
			old.position.y=-mask.position.y
		var y:=mask.size.y if to_back else mask.position.y
		roll.size.y=3.+211.*lift
		roll.position.y=y-roll.scale.y*roll.size.y*.518
		roll.modulate.a=minf(1.,lift*3.5)
	,.0,1.,.31).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(roll.queue_free)
	tween.tween_callback(mask.queue_free)

func reread(root:Control,g)->void:
	var s:Dictionary=g.s
	var stand:=p.layer(root,Rect2((root.size-Vector2(1590,876))*.5,Vector2(1590,876)))
	var board:=Rect2(0,0,1590,876)
	p.shadow(stand,board)
	a.texture(stand,board,3,Color("623a28"))
	a.texture(stand,board.grow(-14),1,Color("2a453b"))
	var page:=a.sheet(stand,Rect2(40,31,1110,804),-.61)
	_reverse(page,s.read_day,s.body,_line(g.book,"ink",s.read_day),"")
	a.tape(page,Vector2(516,4),256,4.3)
	a.fit(stand,Rect2(1180,89,352,84),s.label,50,Ink.CREAM,true,1)
	a.divider(stand,1209,183,291,Ink.BRASS)
	a.option(stand,Rect2(1192,547,341,110),s.list[0],"strip",TEAL,38,"back")
	a.button(stand,Rect2(1192,674,341,110),"dismiss","合上手账","tag",TEAL,38)
	Ink.slide(page,Vector2(-20,14),.17)
