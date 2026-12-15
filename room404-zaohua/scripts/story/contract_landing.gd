extends Node3D
## A second set projected on the contract. These props have no collision or exit.
const M:=preload("res://scripts/apartment/palette_model.gd")
const FONT:=preload("res://room404/assets/archive_semibold.otf")
const Motion:=preload("res://room404/world/resident_motion.gd")
const C:=preload("res://room404/world/cast.gd")
const Contract:=preload("res://scripts/story/contract.gd")
const INK:="26332b"
const PAPER:="e1d4aa"
const GREEN:="4e7861"
const RUST:="8d4428"
const BLUE:="3e71ac"
var mat:ShaderMaterial
var fade:GradientTexture2D
var meters:Node3D
var back:Node3D
var forms:Array[Node3D]=[]
var hands:Array[Node3D]=[]
var imprints:Array[Node3D]=[]
var boxes:Array[Node3D]=[]
var imitations:Array[Node3D]=[]
var names:Array[Node3D]=[]
var bills:Array[Node3D]=[]
var actors:Array[Dictionary]=[]
var bulb:OmniLight3D
var aid:Label3D
var film_time:=0.
var old:=""
var zoom:=0.
var start:Transform3D
var last_board:=-1
var help:Node3D
var ad_set:Node3D
var ad_label:Label3D
var ad_title:Label3D
var witness:Node3D
var _glyphs:Node3D
var _clockwise:=0.

func obj(id:String,pos:Vector3,yaw:float=0.,parent:Node3D=self)->M:
	var m:=M.new(parent,id,mat,FONT,pos,yaw)
	m.root.set_meta("fade",fade)
	return m

func lantern(at:Vector3,tone:String,energy:float,radius:float)->OmniLight3D:
	var light:=OmniLight3D.new()
	light.position=at
	light.light_color=Color(tone)
	light.light_energy=energy
	light.omni_range=radius
	light.omni_attenuation=.9
	add_child(light)
	return light

func build(room,entries:Array)->void:
	mat=room._surface.duplicate()
	mat.set_shader_parameter("powered",1.)
	mat.set_shader_parameter("cozy",0.)
	mat.set_shader_parameter("morning",0.)
	mat.set_shader_parameter("dusk",.18)
	fade=room._fade
	var structure:=obj("账页折廊",Vector3.ZERO)
	structure.b(0.,-.113,-2.,6.,.198,16.,"6c705d",M.FLOOR_TILE)
	structure.b(0.,3.83,-2.,6.,.2,16.,"737a66",M.PAINT)
	for d:float in [-1.,1.]:
		structure.b(2.83*d,1.85,-2.,.18,3.74,16.,"bec0a1",M.PAINT)
		structure.b(2.719*d,.704,-2.,.06,1.4,16.,GREEN,M.PAINT)
		structure.b(2.708*d,1.402,-2.,.13,.073,16.,INK)
		for i:int in 3:structure.b((2.54-i*.088)*d,3.509,-2.,.061,.062,16.,"495549",M.STEEL)
		for j:int in 4:
			var z:=2.4-j*3.145
			structure.b(2.681*d,1.22,z,.118,2.429,1.52,"253a34",M.STEEL)
			for i:int in 10:structure.b(2.578*d,1.22,z-.68+i*.151,.051,2.23,.039,"668471",M.STEEL)
			for i:float in [.184,.93,1.7,2.24]:structure.b(2.537*d,i,z,.079,.102,1.53,"485f4c",M.STEEL)
			structure.b(2.503*d,1.699,z,.04,.292,.589,PAPER)
			structure.label(str(401+j*2+int(d>0)),2.46*d,1.7,z,.177,RUST,false,-90.*d)
			for i:int in 4:
				var y:=1.25+i*.326
				structure.b(2.65*d,y,z-1.1,.025,.311,.559,PAPER)
				structure.label("押　玖佰元",2.63*d,y,z-1.12,.094,INK,false,-90.*d)
	for i:int in 5:
		var z:=2.04-2.54*i
		structure.b(0,3.58,z,5.33,.314,.215,"86937c",M.PAINT)
		structure.b(0,3.341,z,1.98,.173,.253,"233730")
		structure.b(0,3.215,z,1.838,.054,.136,"d5ffd0",M.BULB)
		if i in [1,3]:lantern(Vector3(0,2.96,z),"91f7bf",1.8,4.8)
	structure.b(0,1.78,-8.94,5.76,3.8,.15,"202a22")
	for i:int in 9:structure.b(-.014,.133*i,-6.546-.277*i,2.51,.174,.31,"818979",M.STEEL)
	for i:int in 12:
		structure.b(0,.003,-7.58+.846*i,2.48,.012,.833,"a1ab86",M.PLAID)
		for j:int in 3:structure.b(.14,.012,-7.86+.846*i+.182*j,1.893,.009,.012,"4d6b5b")
		structure.b(-.908,.013,-7.59+.846*i,.046,.01,.778,"8e553b")
	structure.flush()
	bulb=lantern(Vector3(.25,2.6,2.),"ffcf96",1.72,5.)
	lantern(Vector3(-2.28,1.775,1.068),"fbc892",1.21,3.)
	var card:=obj("计费石碑",Vector3(-.09,.0,-.55))
	meters=card.root
	card.b(0,.152,0,2.517,.281,.772,INK,M.STEEL)
	card.b(0,1.336,0,2.179,2.125,.443,"425f4b",M.PAINT)
	card.b(0,2.369,0,2.354,.137,.631,"232924",M.WOOD)
	for i:int in 2:
		var x:float=-.51+i*1.02
		card.b(x,1.529,.268,.848,1.254,.086,"353f37",M.STEEL)
		card.b(x,1.649,.351,.739,.728,.101,"a09a7c",M.STEEL)
		card.b(x,1.728,.412,.633,.319,.067,"111f1a")
		card.label("2188" if i==0 else "8031",x,1.73,.451,.203,"fde2ab",true)
		var copy:=card.label("8031" if i==0 else "2188",x+.017,1.688,.454,.203,"608fb9",true)
		copy.modulate.a=.65
		card.label("民　用" if i==0 else "商　用",x,1.457,.417,.105,"39322b")
		for k:int in 5:card.b(x-.267+.132*k,1.099,.298,.042,.384,.079,RUST,M.STEEL)
	card.label("四 栋　／　联 合 缴 费",0,.597,.234,.129,PAPER)
	card.flush()
	var over:=obj("复写底联",Vector3(0.,0.,-.281),180.,meters)
	back=over.root
	over.b(.0,1.4,0.,1.884,1.332,.053,"223e46",M.PAINT)
	over.label("民 404　·　2188",0,1.639,.042,.19,"a9e3ee",true)
	over.label("商 504　·　8031",0,1.205,.042,.19,"a9e3ee",true)
	for y:float in [1.04,1.484]:over.b(0,y,.039,1.601,.009,.012,"83bcba",M.LED)
	over.flush()
	var lettering:=obj("守夜人",Vector3(.0,1.99,-.352),180.,meters)
	_glyphs=lettering.root
	lettering.label("应 卯　　分 户 记 账",.0,.0,.0,.125,"edc06c",true)
	lettering.b(.0,-.067,.0,1.26,.009,.015,"f6bd57",M.LED)
	lettering.flush()
	for idx:int in 3:_copy(idx)
	for j:int in 7:
		var m:=obj("Name"+str(j),Vector3(-1.95+float(j%4)*1.039,1.877 if j<4 else 1.12,.531))
		m.b(0,0,0,.983,.554,.029,"1b332e")
		m.b(0,.193,.018,.914,.007,.006,"c29c59")
		m.label(String(entries[j][1]).split("（")[0],0,.032,.026,.155,PAPER,true)
		m.label("到",.345,-.147,.028,.113,"d74629",true)
		m.flush(false)
		names.append(m.root)
	var board:=obj("红袖章",Vector3(-1.459,1.71,-.209),21.)
	help=board.root
	help.scale=Vector3.ONE*.745
	board.b(.0,0,.0,.992,.71,.064,"8b5936",M.WOOD)
	board.b(.0,0,.038,.948,.667,.031,"182b22")
	board.b(-.434,-.441,.019,.248,.387,.141,"30362e",M.PLAID)
	board.b(-.434,-.475,.082,.263,.158,.081,"b4271c")
	board.b(-.433,-.24,.077,.139,.152,.087,"bb875f")
	board.label("夜巡",-.427,-.475,.14,.075,"ffda8c",true)
	board.label("肃 静",.0,.099,.061,.195,"faf5e4",true)
	aid=board.label("",.0,-.123,.061,.137,"ecd69a",true)
	board.flush()
	_assist()
	for i:int in 32:
		var m:=obj("账纸"+str(i),Vector3.ZERO)
		m.b(.0,0,0,.281,.346,.012,"b1b18a" if i%3 else "839d82",M.PAINT)
		m.b(.0,.07,.008,.216,.008,.01,RUST)
		for j:int in 5:m.b(-.025,-.095+j*.028,.009,.156,.006,.006,INK)
		m.flush(false)
		bills.append(m.root)
	hide()

func _copy(i:int)->void:
	var pos:=Vector3((i-1.)*1.529,.0,-.907+.236*absf(i-1.))
	var actor:=obj("守契人"+str(i),pos,-(i-1)*9.)
	actor.root.scale=Vector3.ONE*.793
	C.landlord(actor)
	var head:=obj("Aunt",Vector3(0,2.349,.026),0.,actor.root)
	head.root.scale=Vector3.ONE*1.34
	C.face(head,"e6b58a","49293d","landlord")
	head.flush()
	actors.append({"boss":actor.root,"aunt":head.root})
	forms.append(actor.root)
	var m:=obj("掌下联"+str(i),pos+Vector3(.0,1.01,.935))
	hands.append(m.root)
	m.b(.0,0,0,.992,.662,.047,PAPER)
	for j:int in 4:m.b(-.055,.128-j*.103,.028,.759,.009,.008,"746142")
	m.label("本 人 自 愿",-.171,.205,.029,.087,INK,true)
	# Five block fingers on the edge of the receipt, including a thumb.
	for j:int in 4:
		m.b(.375-.086*j,.302+.016*sin(j*2.),.083,.081,.205,.078,"d6a47f",M.SKIN,-7)
		m.b(.389-.086*j,.245+.015*sin(j*2.),.126,.061,.076,.018,"f0bd9e")
	m.b(.433,.166,.09,.096,.247,.091,"c79277",M.SKIN,37.)
	m.flush()
	var stamp:=obj("蓝凹印",Vector3(.0,.0,.039),.0,m.root)
	imprints.append(stamp.root)
	for j:int in 23:
		var rad:=j*TAU/23.
		stamp.b(.211+.131*cos(rad),-.093+.131*sin(rad),.0,.043,.015,.02,BLUE,M.STEEL,rad_to_deg(rad)+90)
	stamp.label("四栋",.21,-.094,.016,.081,BLUE,true)
	stamp.b(-.177,-.177,.004,.43,.023,.014,BLUE)
	stamp.flush()
	var false_seal:=obj("平面圆印",Vector3(.0,.0,.033),.0,m.root)
	imitations.append(false_seal.root)
	for j:int in 23:
		var angle:=j*TAU/23.
		false_seal.b(.211+.131*cos(angle),-.093+.131*sin(angle),.0,.043,.015,.002,BLUE,0,rad_to_deg(angle)+90)
	false_seal.label("四栋",.21,-.094,.004,.081,BLUE,true)
	false_seal.b(-.177,-.079,.001,.43,.014,.002,BLUE)
	false_seal.flush(false)
	var box:=obj("印泥",Vector3(-.278,-.126,.127),.0,m.root)
	boxes.append(box.root)
	box.b(0.,0.,0.,.329,.261,.16,"4c2920",M.WOOD)
	box.b(0.,0.,.103,.276,.217,.074,"ad271d")
	box.label("印",0,0,.146,.147,"ffad66")
	box.flush()

func frame(cam:Camera3D,s:Dictionary,dt:float,openness:float=.0)->void:
	show()
	film_time+=dt
	if not cam.current:cam.make_current()
	cam.projection=Camera3D.PROJECTION_PERSPECTIVE
	bulb.light_energy=(1.66 if s.circuits.light else .42)+.085*sin(film_time*6.4)
	var step:int=s.board
	meters.visible=step==1
	if step==1:
		_clockwise=move_toward(_clockwise,.0 if s.circuits.light else 1.,dt*1.75)
		meters.rotation.y=PI*smoothstep(.0,1.,_clockwise)
	else:_clockwise=.0
	back.visible=true
	_glyphs.visible=s.f.get("guan",false)
	_assist_frame(s)
	for i:int in 3:
		var active:bool=step==2 and not i in s.fake_boxes or step==3 and i==1
		forms[i].visible=active
		hands[i].visible=active and step==2
		imprints[i].visible=i==s.left_slot
		imitations[i].visible=i!=s.left_slot and (i+1)%3!=s.left_slot
		boxes[i].visible=i!=s.left_slot
		if active:
			var frozen:bool=step==2 and s.ad_left>0. and i!=s.left_slot
			Motion.landlady(actors[i],.39 if frozen else fposmod(.16*film_time+.23*i,1.),true,0)
			forms[i].get_node("Coat/Offer/Lease").hide()
			forms[i].get_node("Coat/Point/Key").hide()
			forms[i].position.y=.006*sin(film_time*1.3+i)
			C.articulate(actors[i].aunt.get_node("Mouth"),.0 if frozen or s.aid_time>0. else openness)
	for k:int in names.size():names[k].visible=step==3 and s.roll<7 and (k<s.roll or k==s.roll and s.page=="named")
	for i:int in bills.size():
		var t:float=fposmod(.218*film_time+i*.293,1.)
		bills[i].position=Vector3((-1. if i%2 else 1.)*(2.36+.31*sin(i*7.+t)),3.7-3.8*t,-6.37+fmod(5.16*i,7.25))
		bills[i].rotation=Vector3(.46*sin(t*TAU),float(i)+1.8*t,sin(t*4.+i))
	help.visible=step==1 and s.aid_time>0.
	if help.visible:
		aid.text="%.1f 秒"%s.aid_time
		help.position.y=1.57+.13*smoothstep(.0,.4,5.-s.aid_time)-.52*(1.-smoothstep(.0,.4,s.aid_time))
	var eye:=Vector3(.10,1.65,4.31)
	var at:=Vector3(1.285,1.436,0.)
	var fov:=52.
	if step==1:
		eye=Vector3(.18,1.59,3.71)
		at=Vector3(.96,1.392,-.38)
		fov=51. if s.aid_time>0. else 49.
	elif step==2:
		var aspect:=get_viewport().get_visible_rect().size.aspect()
		var focus_width:=maxf(1.22,aspect)
		eye=Vector3(.32,1.684,5.25)
		at=Vector3(1.815,1.305,-.49)
		fov=rad_to_deg(2.*atan(.873/focus_width))
		if s.scan>=0:
			var sheet:Vector3=hands[s.scan].position
			eye=sheet+Vector3(.0,.096,1.39)
			at=sheet+Vector3(.424,-.034,0.)
			fov=rad_to_deg(2.*atan(.897/focus_width))
	elif s.roll==7:
		eye=Vector3(.0,1.78,1.19)
		at=Vector3(.58,1.735,-.91)
		fov=48.
	var key:=str([step,s.scan,s.roll==7,s.circuits.light])
	if key!=old:
		start=cam.global_transform
		old=key
		zoom=0.
	zoom=minf(1.,zoom+dt*2.15)
	var pose:=Transform3D(Basis.IDENTITY,eye+Vector3(.026*sin(film_time),.018*sin(film_time*1.48),0.)).looking_at(at)
	cam.global_transform=start.interpolate_with(pose,smoothstep(0.,1.,zoom))
	cam.fov=lerpf(cam.fov,fov,minf(1.,dt*7.))

func _assist()->void:
	var set_top:=obj("一百零二集",Vector3(-.064,2.739,-.67))
	ad_set=set_top.root
	set_top.b(0,0,0,1.237,.579,.357,"4b3024",M.WOOD)
	set_top.b(0,0,.175,1.19,.502,.047,"292827",M.STEEL)
	set_top.b(-.074,0,.206,.95,.38,.02,"1c343d",M.ENAMEL)
	for z:float in [-.08,.08]:
		set_top.b(.492,z,.225,.086,.082,.048,"af8c64",M.BRASS,32.)
	ad_title=set_top.label("",-.075,.063,.225,.134,"ffe3af",true)
	ad_label=set_top.label("",-.076,-.087,.225,.116,"eec882",true)
	set_top.flush()
	var hand:=obj("保管员的手",Vector3(-1.4,.27,1.04))
	witness=hand.root
	hand.b(0,-.221,.0,.42,.434,.283,"343e34",M.PLAID)
	hand.b(0,-.116,.022,.46,.078,.301,"daced1",M.PLAID)
	hand.b(.0,.039,.008,.326,.225,.195,"b7835c",M.SKIN)
	hand.b(-.081,.243,.013,.079,.326,.094,"d9996a",M.SKIN,-.5)
	hand.b(-.081,.401,.063,.058,.053,.013,"ffe2b2")
	for j:int in 3:
		hand.b(-.004+.073*j,.126,.062,.065,.122,.113,"ce946c",M.SKIN)
		hand.b(-.004+.073*j,.152,.122,.05,.043,.021,"e8b18a")
	hand.b(-.068,.037,.131,.267,.083,.053,"bb835d",M.SKIN,7.)
	hand.flush()

func _assist_frame(s:Dictionary)->void:
	var active:bool=s.board==2 and s.scan<0
	ad_set.visible=active and s.ad_left>0.
	if ad_set.visible:
		var left:float=s.ad_left
		ad_title.text="这集我请" if s.f.get("fed_tv",false) else "跳过扣九百"
		ad_label.text="还剩 %d 秒"%ceili(left)
		var t:=smoothstep(.0,.51,Contract.AD_SECONDS-left)
		ad_set.position.y=lerpf(3.467,2.582,t)+.018*sin(5.*film_time)
		ad_set.rotation.z=.074*sin(8.*film_time)*(1.-t)+.037
	witness.visible=active and "bed" in s.friends
	if witness.visible:
		witness.position=hands[s.left_slot].position+Vector3(.0,-.784+.023*sin(4.*film_time),.149)
