extends "res://scripts/boss/voxel_set.gd"
## Terminal-only set dressing. Panels own the clock. These scenes create no new gameplay contacts.
const Guest=preload("res://scripts/ui/visitor_cast.gd")
const Items=preload("res://scripts/apartment/item_models.gd")
const Group=preload("res://scripts/boss/collector.gd")
const MoveOut=preload("res://scripts/finals/move_out.gd")
const FOG=preload("res://scripts/apartment/vapor.gdshader")
const LOOP_TEXT:="又来个兜里只剩三百块的愣头青，\n我赌两包辣条……"
const NEXT_FLAT:="新房不错，\n记得按时泡面。"
const INK:="3d382e"
const CHECKOUT:=7 # A camera cut, never a seventh legacy film ID.
const STAGE:=Vector3(37.,0,0.)
var root:Node3D
var room:Node3D
var number:=0
var nodes:Dictionary={}
var marchers:Array[Node3D]=[]
var cash:Array[Node3D]=[]
var landlady:Group
var _leaving:MoveOut
var _glass:ShaderMaterial
var _used:Dictionary={}
var _notes:Array[Label3D]=[]

func start(parent:Node3D,apartment:Node3D,idx:int)->void:
	stop()
	number=idx
	room=apartment
	root=Node3D.new()
	root.name="Finale_%02d"%idx
	parent.add_child(root)
	root.position=STAGE if idx in [2,3,4,CHECKOUT] else Vector3.ZERO
	material.set_shader_parameter("cozy",.92)
	material.set_shader_parameter("dusk",.0)
	material.set_shader_parameter("morning",1.)
	match number:
		1:_family()
		2:_flat()
		3:
			_hall()
			_inspect()
		4:
			_hall()
			_new_owner()
		5:_turncoats()
		6:_below()
		CHECKOUT:_checkout()

func stop()->void:
	if is_instance_valid(root):
		root.hide()
		root.queue_free()
	root=null
	room=null
	landlady=null
	nodes.clear()
	marchers.clear()
	cash.clear()
	_notes.clear()
	_used.clear()
	_glass=null
	_leaving=null
	number=0

func _part(key:String,at:Vector3=Vector3.ZERO,yaw:float=0.)->Model:
	var m:=batch(root,key,at,yaw)
	nodes[key]=m.root
	return m

func _cash(n:int,funeral:bool=false)->void:
	for i:int in n:
		var note:=batch(root,"Note")
		note.b(0,0,0,.246,.124,.009,GOLD if funeral else RED)
		note.b(0,0,.007,.226,.109,.005,PAPER)
		note.b(-.032,.009,.011,.145,.052,.006,BOARD if funeral else RED)
		note.label("天地银行" if funeral else "100",-.023,.008,.018,.033,LIME,true)
		note.flush(false)
		cash.append(note.root)

func _family()->void:
	var liu:=_part("NeighborLiu",Vector3(-1.286,0,1.743),34.)
	Guest.make(liu,5,false)
	var hand:=batch(liu.root,"Salute",Vector3(.27,1.22,.136))
	hand.b(.033,.13,.023,.116,.327,.126,STEEL,Model.PLAID)
	hand.b(.04,.282,.013,.126,.159,.104,"e5ab7a")
	for j:int in 4:hand.b(-.01+j*.032,.374,.014,.026,.094+.025*(j%2),.046,"e5ab7a")
	hand.flush(false)
	nodes.salute=hand.root
	_cash(13)
	glow(root,Vector3(-2.61,3.1,1.37),"ffe8b2",1.65,5.85)

func _flat()->void:
	var m:=_part("NewRoom")
	m.b(0,1.64,-1.67,8.,3.4,.12,"faf3d8")
	m.b(0,-.075,0,7.8,.15,6.,TILE,Model.FLOOR_TILE)
	for side:int in [-1,1]:
		m.b(3.9*side,1.55,-.5,.184,3.2,6.4,PAPER)
	m.b(0,.104,-1.566,8.,.153,.064,"a58269",Model.WOOD)
	m.b(0,.435,-1.084,1.91,.864,.889,"d7d9d3",Model.ENAMEL)
	m.b(0,.874,-1.036,2.05,.091,1.007,"ecede4",Model.ENAMEL)
	for x:float in [-.432,.432]:
		m.b(x,.498,-.624,.797,.62,.022,"d1c69e",Model.ENAMEL)
		m.b(x*.44,.672,-.597,.187,.039,.045,"8e907e",Model.STEEL)
	m.disk(0,.944,-.944,.39,.051,"f5f0d9",Model.ENAMEL)
	m.disk(0,.99,-.944,.34,.044,"afc7c5",Model.WATER)
	m.b(0,1.064,-1.365,.084,.317,.074,"adb7ba",Model.STEEL)
	m.b(0,1.189,-1.209,.084,.058,.323,"bcbfb4",Model.STEEL)
	m.b(0,1.151,-1.061,.076,.109,.071,"8d9d97",Model.STEEL)
	m.b(0,1.974,-1.576,1.55,1.309,.096,"8e7150",Model.STEEL)
	m.b(0,1.974,-1.51,1.46,1.222,.046,"779293",Model.GLASS)
	m.b(0,2.733,-1.423,1.64,.096,.1,LIME,Model.BULB)
	for j:int in 5:m.b(-.573+j*.072,2.251+.034*j,-1.468,.118,.073,.012,"a7bab7",Model.GLASS)
	m.b(-1.36,1.861,-1.476,.789,.049,.071,STEEL,Model.STEEL)
	m.b(-1.36,1.49,-1.452,.562,.762,.078,GREEN,Model.PLAID)
	m.b(-.683,1.093,-1.226,.134,.354,.144,STEEL,Model.ENAMEL)
	m.b(-.683,1.301,-1.226,.052,.064,.074,PAPER)
	m.b(.716,1.07,-1.161,.151,.298,.147,LIME,Model.ENAMEL)
	m.b(.716,1.249,-1.161,.081,.06,.072,RED)
	m.b(1.396,1.902,-1.572,.861,.646,.051,BOARD,Model.WOOD)
	m.b(1.396,1.902,-1.535,.812,.597,.026,LIME)
	m.label("新租约\n月租 ¥ 2,500",1.396,1.902,-1.511,.113,RED,true)
	m.flush()
	var q:=QuadMesh.new()
	q.size=Vector2(1.43,1.191)
	var pane:=MeshInstance3D.new()
	pane.mesh=q
	_glass=ShaderMaterial.new()
	_glass.shader=FOG
	pane.material_override=_glass
	pane.position=Vector3(.0,1.97,-1.441)
	root.add_child(pane)
	var l:=m.label(NEXT_FLAT,0,1.966,-1.414,.166,"e6f6ed",true)
	l.rotation.z=.049
	l.outline_size=4
	l.outline_modulate=Color("4e7474")
	_notes.append(l)
	glow(root,Vector3(.5,2.94,.6),"fbf3e4",2.81,6.2)
	glow(root,Vector3(-1.61,1.83,-.09),"c3e6ef",.8,3.85)
	_leaving=MoveOut.new()
	_leaving.build(root,material)

func _hall()->void:
	var h:=_part("InspectionLanding")
	h.b(0,-.083,0,9.,.165,12.,"a79585",Model.FLOOR_TILE)
	for x:int in [-1,1]:
		h.b(3.21*x,.605,-.5,.164,1.22,10.,GREEN,Model.PAINT)
		h.b(3.21*x,2.19,-.5,.164,1.984,10.,LIME,Model.PAINT)
		h.b(3.101*x,1.216,-.5,.058,.05,10.,LEAF)
		h.b(3.092*x,2.85,-.5,.078,.064,10.,TRIM,Model.STEEL)
		h.b(x*2.224,1.664,-4.728,2.12,3.33,.144,LIME,Model.PAINT)
		h.b(x*2.224,.622,-4.624,2.12,1.276,.051,GREEN,Model.PAINT)
		h.b(x*2.227,1.259,-4.522,1.215,2.534,.127,STEEL,Model.STEEL)
		for j:int in 8:h.b(x*2.227+.126*(j-3.5),1.823,-4.409,.026,1.116,.049,TRIM,Model.STEEL)
		h.b(x*2.246,1.237,-4.313,.507,.249,.089,LIME)
		h.label("404" if x>0 else "403",x*2.246,1.237,-4.252,.153,TRIM,true)
	h.b(0,3.269,-.5,6.633,.174,10.5,LIME,Model.PAINT)
	h.b(0,3.122,-1.296,.162,.085,1.452,"ffdb94",Model.BULB)
	h.b(0,1.662,-6.86,4.461,3.378,.178,TRIM,Model.PAINT)
	for i:int in 12:h.b(0,.073+.139*i,-4.224-i*.214,2.36,.17,.255,TILE,Model.FLOOR_TILE)
	h.b(0,2.75,-4.58,1.097,.32,.076,LEAF)
	h.label("四 楼",0,2.751,-4.528,.201,LIME,true)
	h.flush()
	glow(root,Vector3(.5,2.881,2.13),"ffdb91",2.22,7.88)
	glow(root,Vector3(-2.1,2.491,-1.404),"acc9ff",1.6,5.21)
	glow(root,Vector3(0,2.374,-4.56),"fbce93",2.025,4.7)

func _boss(at:Vector3)->void:
	landlady=Group.new()
	landlady.build(root)
	landlady.root.position=at
	landlady.root.scale=Vector3.ONE*.806
	landlady.box.hide()
	landlady.ledger.hide()
	landlady._torch.get_node("Torch").hide()
	landlady._flash.hide()
	landlady._vip.hide()
	landlady._stars.hide()
	for col:Node in landlady.root.find_children("*","Area3D",true,false):col.collision_layer=0

func _gate()->void:
	var surround:=_part("ApartmentFrame")
	for side:int in [-1,1]:
		surround.b(2.267*side,1.608,.974,2.013,3.286,.229,LIME,Model.PAINT)
		surround.b(2.267*side,.621,1.116,2.013,1.277,.055,GREEN,Model.PAINT)
		surround.b(2.267*side,1.242,1.171,2.013,.061,.055,LEAF,Model.PAINT)
		surround.b(2.267*side,.079,1.17,2.013,.145,.087,TRIM,Model.WOOD)
		surround.b(1.207*side,1.367,1.062,.14,2.747,.188,STEEL,Model.STEEL)
		surround.b(1.295*side,1.367,1.105,.061,2.747,.132,TRIM,Model.STEEL)
		for h:float in [.387,2.214]:
			surround.b(1.197*side,h,1.166,.077,.179,.047,BOARD,Model.BRASS)
	surround.b(0,2.976,.977,2.556,.534,.228,LIME,Model.PAINT)
	surround.b(0,2.744,1.112,2.699,.093,.124,STEEL,Model.STEEL)
	surround.b(-1.584,1.449,1.131,.169,.25,.079,PAPER,Model.ENAMEL)
	surround.b(-1.584,1.453,1.191,.07,.142,.053,TRIM,Model.STEEL)
	surround.flush()
	var door:=_part("SteelGate",Vector3(1.14,.0,1.125))
	for x:float in [-2.226,-.046]:
		door.b(x,1.348,0,.107,2.682,.104,STEEL,Model.STEEL)
	for h:float in [.057,.864,1.492,2.649]:
		door.b(-1.139,h,0,2.269,.086,.104,STEEL,Model.STEEL)
	for j:int in 12:
		var x:=-.207-.168*j
		door.b(x,1.35,0,.046,2.64,.041,STEEL,Model.STEEL)
		for i:int in 2:door.b(x+.071,.41+1.698*i,0,.156,.039,.039,STEEL,Model.STEEL)
	door.b(-1.129,1.182,0,2.154,.564,.083,"6b787c",Model.STEEL)
	door.b(-1.613,1.193,.061,.656,.35,.056,LIME,Model.ENAMEL)
	door.label("404",-1.614,1.196,.108,.27,TRIM,true)
	door.b(-1.996,1.183,.093,.176,.289,.108,GOLD,Model.BRASS)
	door.b(-1.894,1.232,.186,.351,.058,.064,TRIM,Model.STEEL)
	door.b(-.795,1.274,.074,.884,.255,.031,RED,Model.PAINT,-4.)
	door.label("按   时   交   租",-.79,1.273,.103,.106,LIME,true).rotation.z=-.068
	door.flush()
	var latch:=_part("Latch")
	latch.b(0,0,0,.172,.231,.122,TRIM,Model.STEEL)
	latch.b(0,0,.071,.138,.182,.046,BOARD,Model.BRASS)
	latch.flush(false)

## The final callback cuts to the existing landing and the actual deposit handover.
func _checkout()->void:
	_hall()
	_boss(Vector3(.55,0,-2.44))
	_cash(3)
	for i:int in cash.size():
		var bill:=cash[i]
		bill.reparent(landlady._torch,false)
		bill.position=Vector3(-.18+.087*i,.38+.027*float(i%2),.47+.015*i)
		bill.scale=Vector3.ONE*1.46
		bill.rotation=Vector3(-.12,.0,.44-i*.36)
	var baggage:=_part("Luggage",Vector3(-.35,0,-1.73),-13.)
	baggage.b(0,.41,0,.57,.72,.309,"574132",Model.PLAID)
	for side:int in [-1,1]:
		baggage.b(side*.219,.065,0,.072,.13,.214,TRIM)
		baggage.b(side*.12,.924,0,.03,.346,.038,STEEL,Model.STEEL)
		baggage.b(side*.228,.417,.158,.031,.716,.014,"986747",Model.WOOD)
	baggage.b(0,1.104,0,.31,.054,.079,TRIM)
	baggage.b(.03,.545,.168,.186,.102,.012,PAPER,Model.PAINT, -8.)
	baggage.flush()
	glow(root,Vector3(1.37,1.72,-1.25),"ffcf88",1.12,2.17)
	glow(root,Vector3(-.41,2.24,-4.04),"ffedc7",2.65,4.32)

func _return_deposit(camera:Camera3D,t:float)->void:
	var handover:=smoothstep(.31,1.86,t)
	landlady.root.rotation.y=-.25+.09*handover
	landlady._head.rotation.x=.1+.14*(1.-handover)
	landlady._head.rotation.y=-.34*(1.-handover)
	landlady._chest.rotation.x=.14*handover
	landlady._arm.rotation.x=1.4-.13*handover
	landlady._torch.rotation.x=1.47-1.6*handover
	landlady._torch.rotation.y=-.77+.47*handover
	landlady._lids.visible=t>.77 and t<.87
	_cue(t,.18,"cctv_relay")
	_cue(t,1.3,"cash_ding")
	_view(camera,Vector3(-.82,2.69,1.45),Vector3(.65,1.17,-2.38),46.5-handover*2.6)

func _inspect()->void:
	_gate()
	_boss(Vector3(.364,0,.331))
	for j:int in 3:
		var civilian:=_part("Inspector"+str(j))
		marchers.append(civilian.root)
		Guest.make(civilian,[3,7,3][j],false)
		civilian.b(0,1.063,.471,.442,.211,.021,["304c80","af2820","336853"][j])
		civilian.label(["街 道","消 防","供 电"][j],0,1.064,.491,.092,LIME,true)
		civilian.b(.347,.945,.157,.133,.142,.146,GOLD,Model.BRASS)
		civilian.b(.353,.537,.183,.035,.798,.029,WARM)
		for k:int in 9:civilian.b(.364,.269+.072*k,.203,.022,.007,.012,INK)
		civilian.flush()
	var gift:=_part("CivicPennant",Vector3(0,2.153,.934))
	gift.b(0,0,0,1.462,.046,.054,WOOD,Model.WOOD)
	for k:int in [-1,1]:gift.b(k*.731,0,0,.066,.074,.079,GOLD,Model.BRASS)
	gift.b(0,-.633,.016,1.298,1.232,.044,RED,Model.FLORAL)
	gift.b(0,-.652,.046,1.239,1.13,.023,"981c18",Model.PLAID)
	for i:int in 29:gift.b(.044*(i-14),-1.254+.009*absf(i-14),.032,.034,.178,.034,WARM,Model.BRASS)
	gift.label("热 心 租 客\n违 建 克 星",0,-.591,.084,.226,"ffe093",true)
	gift.label("幸福街道办事处",0,-1.018,.081,.079,"ffdc8d",true)
	gift.flush()

func _new_owner()->void:
	_boss(Vector3(1.334,0,-1.468))
	var me:=_part("NewOwner",Vector3(-.68,0,-1.44),14.)
	for side:int in [-1,1]:
		me.b(.115*side,.396,.032,.188,.729,.22,STEEL)
		me.b(.113*side,.061,.098,.218,.121,.296,TRIM)
		me.b(.299*side,1.1,.03,.17,.517,.2,RED,Model.FLORAL,side*11.)
		me.b(.348*side,.812,.079,.144,.171,.141,"edb68e")
	me.b(0,1.074,0,.503,.732,.334,RED,Model.FLORAL)
	me.b(0,1.314,0,.559,.169,.326,RED,Model.FLORAL)
	me.b(0,.916,.113,.523,.103,.148,TRIM,Model.WOOD)
	me.b(0,1.391,0,.156,.136,.135,"e6a37e")
	Guest._head(me,5,false,"edac85",0)
	me.flush()
	var keys:=batch(me.root,"Keys",Vector3(.166,.932,.229))
	nodes.keys=keys.root
	for i:int in 6:
		var x:float=(i-2.5)*.051
		keys.b(x,-.126,.013*i,.028,.261,.026,GOLD,Model.BRASS,i*2.)
		keys.b(x,-.236,.013*i,.066,.032,.033,GOLD,Model.BRASS)
		keys.b(x,-.012,.013*i,.051,.078,.033,WARM,Model.BRASS,7.)
	keys.flush()
	Items.build(_part("LandladyMop"),"mop")
	var mud:=_part("Dirt")
	for k:int in 16:mud.b(1.16+.357*cos(k*3.),.016,-.96+.286*sin(k*4.),.319,.019,.144,TRIM,0,k*17.)
	mud.flush()
	var lease:=_part("Transfer",Vector3(.0,1.45,.753))
	lease.b(0,0,0,3.42,1.68,.077,BOARD,Model.WOOD)
	lease.b(0,0,.045,3.32,1.58,.03,LIME,Model.PAINT)
	lease.label("404 室股权转让\n与欠薪赔付协议",0,.14,.081,.292,RED,true)
	lease.label("违建 504    ·    欠薪    ·    克扣押金",0,-.479,.079,.132,TRIM,true)
	lease.flush()
	glow(lease.root,Vector3(0,.216,.761),WARM,1.49,3.27)
	var rubber:=_part("Stamp")
	rubber.b(0,.184,0,.614,.38,.59,WOOD,Model.WOOD)
	rubber.b(0,0,0,.67,.11,.654,RED)
	rubber.label("房东代章",0,.193,.311,.119,WARM,true)
	rubber.flush()
	var mark:=batch(landlady._head,"Stamped",Vector3(.0,.124,.286))
	mark.b(0,.006,.0,.391,.139,.014,RED)
	mark.label("已转让",0,.0,.018,.104,LIME,true)
	mark.flush()
	nodes.mark=mark.root

func _turncoats()->void:
	var ray:=_part("RedLaser")
	ray.b(0,0,0,.021,1.,.021,ALERT,Model.NEON)
	ray.flush(false)
	var amp:=_part("Volume",Vector3(.24,2.331,-3.014))
	amp.b(0,0,0,1.396,.39,.043,BLACK)
	amp.label("广场舞  200%",0,.013,.041,.189,ALERT,true)
	amp.flush(false)
	var liu:=_part("Report",Vector3(1.514,.0,2.821),197.)
	Guest.make(liu,5,false)
	liu.b(0,1.114,.438,1.158,.727,.033,LIME)
	liu.b(0,1.371,.462,1.094,.151,.031,RED)
	liu.label("住户违规记录",0,1.378,.488,.096,LIME,true)
	for i:int in 6:liu.b(-.408+.156*i,.857+.029*i,.469,.082,.09+.059*i,.019,RED)
	liu.flush(false)
	var chains:=_part("Fused",Vector3(3.6,1.52,2.29),-90.)
	for j:int in [-1,1]:chains.b(0,0,0,1.,.068,.046,RED,0,j*34.)
	chains.label("停止供电",0,0,.069,.123,WARM,true)
	chains.flush(false)
	_cash(21,true)

func _below()->void:
	root.position=Vector3(-2.763,.0,-.34)
	root.rotation.y=-PI*.5
	material.set_shader_parameter("morning",.0)
	var paper:=_part("LastPage",Vector3(0,.038,-.168))
	paper.b(0,0,0,.673,.009,.392,"c2a06c",Model.PAINT)
	paper.b(0,.009,0,.664,.008,.383,LIME,Model.PAINT,0,2.)
	paper.b(0,.015,-.16,.651,.004,.05,RED)
	for i:int in 5:paper.b(0,.016,-.109+.057*i,.604,.002,.0015,BOARD)
	paper.label("乙酉年   七月十五",0,.021,-.155,.031,LIME,true).rotation.x=-PI*.5
	for i:int in 12:paper.b(-.31+.056*i,.019,-.19,.011,.009,.031,TRIM,Model.STEEL)
	paper.flush(false)
	for i:int in 2:
		var msg:String=LOOP_TEXT.split("\n")[i]
		for j:int in msg.length():
			var glyph:=paper.label(msg[j],-.278+.037*j,.021,-.022+.091*i+.003*sin(j),.035,INK,true)
			glyph.rotation.x=-PI*.5
			glyph.rotate_y(.052*sin(j*4.1))
			_notes.append(glyph)
	var hand:=_part("ColdFingers")
	hand.b(.12,.091,.092,.162,.067,.181,"c3bea9",0,0,18.)
	hand.post(Vector3(.18,.102,.134),Vector3(.426,.133,.318),.094,"b4b5aa")
	for j:int in 4:
		hand.b(.054+j*.027,.081,.046,.031,.047,.12,"dedbcc",0,0,9.,-23.)
		hand.b(.048+j*.026,.066,.0,.021,.018,.024,"ab9c91")
	hand.b(.012,.097,.075,.042,.046,.094,"c8c8c1",0,0,28.,18.)
	hand.post(Vector3(.0,.01,.0),Vector3(.09,.219,-.01),.016,GOLD,Model.WOOD)
	hand.post(Vector3(.0,.0,.0),Vector3(.008,.021,0),.008,TRIM)
	hand.flush()
	var tobacco:=_part("Borrowed",Vector3(-.248,.069,.013),16.)
	tobacco.b(0,0,0,.13,.016,.018,LIME)
	tobacco.b(-.052,.0,.0,.039,.016,.018,BOARD)
	tobacco.b(-.018,.0,.0,.008,.017,.019,RED)
	tobacco.flush()
	glow(root,Vector3(.243,.347,-.42),"accdee",.394,1.041)

func _cue(t:float,at:float,key:String)->void:
	if t<at or _used.has(at) or GlobalState.s.panel=="win":return
	_used[at]=true
	AudioManager.play_fx(key,Vector3.INF,-4.)

func _view(cam:Camera3D,at:Vector3,focus:Vector3,fov:float)->void:
	cam.projection=Camera3D.PROJECTION_PERSPECTIVE
	cam.fov=fov
	cam.global_position=root.to_global(at)
	cam.look_at(root.to_global(focus))

func frame(camera:Camera3D,s:Dictionary)->void:
	if not is_instance_valid(root):return
	var t:float=s.elapsed if s.panel!="win" else s.end_duration
	var finish:bool=s.panel=="win"
	if not camera.current:camera.make_current()
	match number:
		CHECKOUT:_return_deposit(camera,t)
		1:
			nodes.salute.rotation.z=-.32+.46*sin(6.*t)
			var v:=smoothstep(.22,7.56,t)
			camera.projection=Camera3D.PROJECTION_ORTHOGONAL
			camera.size=lerpf(4.07,12.23,v)*maxf(1.,1.65/camera.get_viewport().get_visible_rect().size.aspect())
			var aim:=Vector3(-.01,1.155,-.386).lerp(Vector3(.0,.798,.054),v)
			var angle:=lerpf(.184,PI*.25,v)
			if finish:aim-=Vector3(cos(angle),0,-sin(angle))*camera.size*.311
			camera.position=aim+Vector3(sin(angle),lerpf(.41,1.,v),cos(angle))*14.
			camera.look_at(aim)
			for j:int in cash.size():
				var phase:=clampf((t-.113*j)*.46,.0,1.)
				var d:=1.-phase
				cash[j].position=Vector3(1.72*d*cos(j*3.7),.889+2.4*d,.19+d*1.253*sin(j*4.7))
				cash[j].rotation=Vector3(-1.57+3.32*d,2.63*j*d,3.827*j*d)
				cash[j].visible=phase<.992
			_cue(t,2.16,"cash_ding")
		2:
			_leaving.animate(camera,t,finish)
			_glass.set_shader_parameter("mist",smoothstep(4.14,6.47,t))
			_glass.set_shader_parameter("elapsed",t)
			_notes[0].text=NEXT_FLAT.left(floori(NEXT_FLAT.length()*smoothstep(5.72,8.24,t)))
			_cue(t,.578,"document_drop")
			_cue(t,.729,"cash_ding")
			for i:int in 11:_cue(t,1.401+i*.174,"step1" if i%2 else "step2")
			_cue(t,3.68,"pour")
			_cue(t,5.85,"pencil")
		3:
			var kick:=smoothstep(.1,.367,t)
			var rebound:=.243*sin((t-.367)*19.)*exp(-maxf(0.,t-.367)*5.7) if kick==1. else 0.
			nodes.SteelGate.rotation.y=kick*1.724+rebound
			nodes.SteelGate.position.x=1.14+1.596*smoothstep(.22,.757,t)
			nodes.SteelGate.visible=t<1.026
			var hardware:=smoothstep(.117,.819,t)
			nodes.Latch.position=Vector3(-1.066-hardware*1.785,1.092*(1.-hardware)+2.426*(1.-hardware)*hardware,1.149+.776*hardware)
			nodes.Latch.rotation=Vector3(hardware*8.,hardware*4.,hardware*9.)
			nodes.Latch.visible=hardware<1.
			var run:=smoothstep(.678,4.83,t)
			for i:int in marchers.size():
				var person:Node3D=marchers[i]
				person.position=Vector3((i-1)*.94-.552,(1.-run)*.078*absf(sin(t*10.+i)),-4.16+run*3.665+.164*(i%2))
				person.rotation.y=.07*sin(t*2.+i)
				person.rotation.z=(1.-run)*.03*sin(t*7.+i)
			var fold:=smoothstep(2.53,4.9,t)
			landlady.root.position=Vector3(.316+1.003*fold,0.,-.391+.57*smoothstep(.31,.863,t))
			landlady._feet[0].rotation.x=-1.192*sin(PI*smoothstep(.0,.88,t))
			landlady._arm.rotation.x=.29+.39*fold
			landlady._torch.rotation.x=.63+.66*fold
			landlady.root.rotation.y=-1.617*fold
			landlady._chest.rotation.x=fold*.83
			landlady._chest.position.y=1.-fold*.371
			landlady._lids.visible=fold>.7
			landlady._mouth.scale.y=1.+.42*sin(t*9.)
			nodes.CivicPennant.scale.y=maxf(.001,smoothstep(6.55,7.541,t))
			nodes.CivicPennant.visible=t>6.55
			var f:=smoothstep(5.92,8.51,t)
			var pan:=.67 if finish else 0.
			_view(camera,Vector3(.462-pan,1.534,3.23+run*.71-f*1.08),Vector3(.245-pan,1.117+f*.382,.0),55.-f*5.)
			camera.rotate_object_local(Vector3.BACK,.042*sin(35.*t)*(1.-smoothstep(.127,.542,t)))
			_cue(t,.256,"breaker_clank")
			for i:int in 9:_cue(t,.748+.363*i,"step1" if i%2 else "step2")
			_cue(t,5.424,"cash_ding")
			_cue(t,6.66,"paper_flip")
		4:
			var close:=smoothstep(2.,2.961,t)
			var fall:=smoothstep(3.25,3.631,t)
			var bob:=sin(t*5.)
			nodes.Transfer.position.y=1.45+2.62*close
			nodes.Transfer.visible=close<1.
			nodes.Stamp.visible=t>2.7 and t<4.38
			nodes.Stamp.position=Vector3(1.341,3.34-1.139*fall+1.51*smoothstep(3.66,4.19,t),-1.431)
			nodes.mark.visible=fall>.95
			nodes.NewOwner.position.z=-1.47+2.244*smoothstep(4.,9.,t)
			nodes.NewOwner.position.y=(.03+.03*bob) if t>4. and t<9. else .0
			nodes.keys.rotation.z=.235*bob
			landlady._chest.rotation.x=.32*fall+.54*smoothstep(4.,5.,t)+.106*sin(t*5.)
			landlady._chest.position.y=1.-fall*.26
			landlady._lids.visible=true
			nodes.LandladyMop.position=Vector3(1.145+.4*bob,0.,-.811)
			nodes.LandladyMop.rotation.z=.37*bob
			nodes.LandladyMop.rotation.x=-.18
			nodes.LandladyMop.visible=t>4.
			nodes.Dirt.scale.x=maxf(.04,1.-smoothstep(5.,10.,t))
			var pan:=.86 if finish else 0.
			_view(camera,Vector3(-pan,.96+.5*(1.-close),3.21),Vector3(.12-pan,1.39-.47*close,-1.42*close),51.+3.*close)
			_cue(t,.0,"cash_ding")
			_cue(t,3.6,"seal_release")
			_cue(t,5.28,"scrub")
			_cue(t,8.31,"scrub")
		5:_betrayal(t,camera)
		6:
			var in_bed:=smoothstep(2.61,6.18,t)
			_view(camera,Vector3(.024-(.151 if finish else 0.),.367,.278-.125*in_bed),Vector3(.015-(.219 if finish else 0.),.041,-.875+.732*in_bed),72.)
			var count:=floori(_notes.size()*smoothstep(5.,11.56,t))
			for i:int in _notes.size():_notes[i].visible=i<count
			var hand:Node3D=nodes.ColdFingers
			var ref:Label3D=_notes[mini(count,_notes.size()-1)]
			hand.position=Vector3(ref.position.x,.058+.005*sin(t*26.),ref.position.z-.166+.005*cos(t*31.))
			if t>11.6:hand.position.x+=.199*smoothstep(11.6,12.4,t)
			nodes.Borrowed.position.x=-.241+.008*sin(t*1.82)
			_cue(t,1.113,"stamp_slam")
			_cue(t,3.22,"spring_back")
			for k:int in 6:_cue(t,5.15+k*.98,"pencil_sign")

func _betrayal(t:float,camera:Camera3D)->void:
	nodes.Volume.rotation.z=.045*sin(t*21.)
	nodes.Volume.scale=Vector3.ONE*(1.+.064*cos(t*12.))
	nodes.Report.visible=t>5.
	nodes.Fused.visible=t>3.
	var from:=Vector3(3.44,1.241,-.43)
	var target:=Vector3(.0,1.067,1.733)+Vector3(sin(t*9.),cos(t*7.),0.)*.19
	var span:=target-from
	nodes.RedLaser.visible=t>2.9 and t<7.
	nodes.RedLaser.transform=Transform3D(Basis(Quaternion(Vector3.UP,span.normalized())).scaled_local(Vector3.ONE+Vector3.UP*(span.length()-1.)),(from+target)*.5)
	for j:int in cash.size():
		var q:=minf(1.,maxf(0.,(t-7.5-.117*j)*.52))
		cash[j].visible=q>0.
		cash[j].position=Vector3(1.822*sin(j)*q,.119+1.741*(1.-q)+2.433*q*(1.-q),3.028-2.4*q)
		cash[j].rotation=Vector3(-1.571*q,j*2.4*q,6.28*q)
	if t>5.7 and t<8.31:_view(camera,Vector3(.946,1.54,.772),Vector3(1.514,1.24,2.85),53.)
	if t>=8.31 and t<11.:_view(camera,Vector3(-1.,1.32,1.116),Vector3(.28,1.54,2.92),69.)
	if t>11.:
		var kick:=smoothstep(11.,13.2,t)
		_view(camera,Vector3(-.17,.824+.676*(1.-kick)+2.43*kick*(1.-kick),1.854-4.213*kick),Vector3(.08,1.72,3.36),65.+kick*14.)
		camera.rotate_object_local(Vector3.BACK,TAU*kick)
	for point:float in [.01,3.,6.,11.]:_cue(t,point,"slide_switch")
	_cue(t,7.4,"coin_change")
	_cue(t,11.13,"document_drop")
