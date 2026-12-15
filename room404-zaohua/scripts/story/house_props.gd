extends RefCounted
## Metres in the existing room. Only the three new hotspots add collision shapes.
const M:=preload("res://room404/world/model.gd")
const Avatar:=preload("res://scripts/apartment/tenant_model.gd")
const B:=preload("res://scripts/story/almanac.gd")
const Home:=preload("res://scripts/story/household.gd")
const Props:=preload("res://scripts/apartment/item_models.gd")
const GUEST:=Vector3(-.84,0.,3.12)
const SEAT:=Vector3(-.944,0,-.055)
const CUP:=Vector3(.249,.921,-.143)
const SLIPPERS:=Vector3(1.88,.097,3.31)
var intruder:=preload("res://scripts/story/night_intruder.gd").new()
var inserts:=preload("res://scripts/story/inserts.gd").new()
var a
var p:Dictionary
var hero:Dictionary
var table_glass:Node3D
var tissue:Node3D
var tip:Label3D
var sixth:Node3D
var cloak:Node3D
var old_cloth:Node3D
var ticket:Node3D
var tray:Node3D
var shadow:Node3D
var silhouette:Node3D
var mug:Node3D
var _clock:=0.
var _water:=ShaderMaterial.new()
var _reflection:=-1.
var _flyer_title:Label3D
var _linen:Node3D
var _revealed:=0.
var _was_covered:=true
var _portrait_light:OmniLight3D
var supper:=preload("res://scripts/story/supper_scene.gd").new()
var _steam:Dictionary={}
var _writing:Label3D
var _last_layer:=-1
var _cover_model:M
var _taped:Node3D

func build(room)->void:
	a=room
	p=room._parts
	hero=Avatar.build(room,room._surface,room._fade)
	hero.person.hide()
	_portrait_light=OmniLight3D.new()
	_portrait_light.light_color=Color("fff1dc")
	_portrait_light.omni_range=2.1
	_portrait_light.light_energy=1.28
	room.add_child(_portrait_light)
	_portrait_light.hide()
	cover()
	evidence()
	detail_inserts()
	residents()
	inserts.build(room)
	for l:Label3D in p.boss.find_children("*","Label3D",true,false):
		if l.text.contains("1000"):l.text="押金 900 元"
	supper.build(room)
	_writing=p.writing.find_children("*","Label3D",true,false)[0]
	for key:String in ["mirror","window"]:_steam[key]=room.fixtures.steam_spots[key][2]
	for key:String in ["flyer","pink"]:
		for l:Label3D in p[key].find_children("*","Label3D",true,false):
			if l.text.length()>2:
				if key=="flyer":_flyer_title=l
				else:l.text="转 正 单"
	_linen=linen()

func linen()->Node3D:
	# The same window ray selects the cord and the curtain. Keep this
	# decorative mesh out of the character and receiver collision layers.
	var m:M=a._model("cloth_rail",Vector3(-3.435,1.69,-.397),90.)
	m.b(0,0,0,2.31,.012,.012,"c0a681")
	for i:int in 12:
		var x:=.293+i*.039
		var y:=-.293+.018*sin(.54*i)
		var depth:=.013+.009*cos(i*1.55)
		m.b(x,y,depth,.04,.603,.031,"cec6ac" if i%4==0 else "e5dfca",M.PLAID)
		m.b(x,y-.245,depth+.002,.04,.028,.035,"587b88")
		m.b(x,y-.271,depth+.002,.04,.008,.035,"587b88")
	for x:float in [.331,.672]:
		m.b(x,.012,.012,.034,.129,.069,"c58b54",M.WOOD,-5.)
		m.b(x,.018,.05,.04,.017,.017,"a99e88",M.STEEL)
	m.flush(false)
	return m.root

func cover()->void:
	var m:M=a._model("velvet",a.SHRINE,-45.)
	_cover_model=m
	cloak=m.root
	# Folded, faded cotton. No emissive material is visible through it.
	for i:int in 27:
		var x:float=(i-13)*.047
		var ripple:float=sin(i*1.8)*.023
		var z:float=.384+.16*maxf(0.,1.-absf(x)*1.85)+ripple
		var hem:float=.51+.064*cos(i*.45)+.038*sin(i*2.46)
		var tone:String=["ad2b25","992522","b21e16","972023","a12c25"][i%5]
		m.b(x,2.31+ripple*.46,.029,.052,.065,.997,tone,M.PLAID)
		m.b(x,1.632,.367+ripple,.052,1.41,.062,tone,M.PLAID,0.,0.,-10.)
		m.b(x,1.006,.474,.053,.176,.258,tone,M.PLAID)
		m.b(x,.5*(1.06+hem),.554+ripple,.051,1.06-hem,.077,tone,M.PLAID)
		m.b(x,hem+.068,.596+ripple,.048,.018,.008,"b26939")
		if i%3==0:m.b(x,hem-.037,.543+ripple,.018,.098,.02,"6b231a")
	for d:float in [-1.,1.]:
		for i:int in 14:
			var z:float=.461-.066*i
			m.b(d*(.612+.02*sin(i*2.)),1.48,z,.045,1.652+.081*sin(i),.072,"73251d",M.PLAID)
	for i:int in 26:
		var theta:=float(i)*TAU/26.
		m.b(.229*cos(theta),1.72+.229*sin(theta),.405-.042*sin(theta),.062,.016,.016,"c58a49",0,rad_to_deg(theta)+90.)
	m.post(Vector3(-.49,.61,.59),Vector3(-.52,.027,.89),.009,"a6412d")
	m.flush()
	var flat:M=a._model("fallen",Vector3(2.676,.029,-2.794),-21.)
	old_cloth=flat.root
	for i:int in 14:
		flat.b(.039*(i-7),.011+.019*sin(1.16*i),.07*sin(i*.6),.056,.036,.495+.048*cos(i*2.),"812820" if i%2 else "9c332a",M.PLAID)
	flat.flush(false)

func _hotspot(name:String,pos:Vector3,dims:Vector3)->void:
	var probe:M=a._model(name+"_probe",pos)
	var body:=probe.collider(name,0,0,0,dims.x,dims.y,dims.z)
	body.collision_layer=4
	body.collision_mask=0

func evidence()->void:
	for key:String in Home.GLOW:
		var label:Label3D=p[key].find_children("*","Label3D",true,false)[0]
		var words:String=Home.GLOW[key][1]
		if key!="T08":words=words.replace("，","，\n")
		label.text=words.replace("。","。\n").trim_suffix("\n")
	_hotspot("cup",CUP,Vector3(.272,.264,.206))
	_hotspot("shoes",SLIPPERS,Vector3(1.98,.25,.707))
	_hotspot("receipt",Vector3(.225,.786,.089),Vector3(.192,.018,.242))
	var glass:M=a._model("under_glass",Vector3(.222,.775,.092),-12.)
	table_glass=glass.root
	glass.b(0,.004,0,.211,.005,.249,"ad863f")
	glass.b(0,.009,0,.203,.004,.246,"f1dfb3")
	for i:int in 6:
		glass.b(-.019,.012,-.077+i*inserts.ROW_GAP,.118+.025*cos(i),.002,.006,"886c4a")
	glass.b(.055,.013,.066,.054,.002,.038,"a3271b",0,0,-7.)
	glass.label("玖佰",-.034,.016,.077,.026,"642a1d").rotation.x=-PI*.5
	glass.flush(false)
	var copy:M=a._model("carbon",glass.root.position,-12.)
	tissue=copy.root
	copy.b(.007,.006,0,.207,.003,.254,"1d538c")
	copy.flush(false)
	var paper:M=a._model("stub",CUP+Vector3(.018,.095,.022),-12.)
	ticket=paper.root
	paper.b(0,.015,0,.229,.005,.148,"ead9b6")
	paper.b(0,.018,.036,.214,.002,.011,"ae2921")
	paper.flush()
	var shoe:M=a._model("sixth",Vector3(.554,0,3.411),-16.)
	sixth=shoe.root
	for side:float in [-1.,1.]:
		shoe.b(.092*side,.041,0,.149,.071,.328,"523f34")
		shoe.b(.092*side,.084,0,.148,.021,.324,"e4cc9d")
		shoe.b(.092*side,.134,-.073,.156,.089,.146,"204844",M.PLAID)
		shoe.b(.092*side,.185,-.074,.035,.017,.035,"f3e0b9")
	shoe.flush()
	var rings:M=a._model("dust_circles",SEAT,-14.)
	for x:int in [-1,1]:
		for z:int in [-1,1]:
			for j:int in 13:
				var angle:=j*TAU/13.
				rings.b(.206*x+.059*cos(angle),.012,.206*z+.059*sin(angle),.025,.01,.015,"8b7659",0,0,-rad_to_deg(angle))
	rings.flush(false)
	var strip:M=a._model("paper_leg",Vector3(-.906,.196,.161),-8.)
	strip.b(0,0,0,.068,.384,.052,"234e84",M.PAINT)
	for i:int in 9:strip.b(.005*sin(i),-.17+.041*i,.029,.069,.013,.007,"adbed3")
	strip.flush()
	var tape:M=a._model("tape_seal",Vector3(0,1.534,3.776))
	_taped=tape.root
	for i:int in 3:tape.b(.013*i,.04*i-.04,0,.162,.055,.008,"232022",0,float(i-1)*17.)
	tape.flush()

# Visible inspection clues use the same facts as the paper on the right.
# These are visual meshes only and cannot intercept an interaction ray.
func detail_inserts()->void:
	var milk:M=a._model("milk_receipt",Vector3(1.778,.014,3.052),-18.)
	milk.b(0,0,0,.223,.004,.286,"e4ca96")
	milk.b(.0,.003,-.113,.192,.002,.011,"a53d2b")
	milk.b(.0,.003,-.087,.184,.002,.005,"9e412a")
	for j:int in 3:milk.b(.044,.004,-.046+.025*j,.093-j*.009,.002,.007,"72614f")
	milk.b(-.057,.004,-.025,.064,.002,.051,"b35643",0,0,-4.)
	milk.flush(false)
	var pool:M=a._model("water_edge",Vector3(-.818,0.,-2.872),-24.)
	var patch:=MeshInstance3D.new()
	var mesh:=QuadMesh.new()
	mesh.size=Vector2(.932,.71)
	patch.position.y=.009
	patch.rotation.x=-PI*.5
	patch.mesh=mesh
	patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_water.shader=preload("res://scripts/story/puddle.gdshader")
	patch.material_override=_water
	pool.root.add_child(patch)

func residents()->void:
	var fish:M=a._model("fish",Vector3.ZERO,0.,"worker")
	for side:float in [-1.,1.]:
		for i:int in 4:
			var dx:=.119*side+.019*sin(i*4.)
			fish.b(dx,.29+.108*i,.235,.052,.029,.012,"9fc2c1",M.PLAID,7.)
			fish.b(dx-.035,.289+.108*i,.235,.022,.022,.011,"e1b464",0,45.)
			fish.b(dx+.012,.291+.108*i,.243,.007,.008,.003,"112635")
	fish.flush(false)
	var bowl:M=a._model("empty",Vector3(0,.96,.446),0.,"demon")
	bowl.disk(0,0,0,.191,.119,"992623",M.ENAMEL)
	bowl.disk(0,.061,0,.208,.038,"f2dec0",M.ENAMEL)
	bowl.disk(0,.082,0,.174,.015,"806656")
	bowl.disk(0,.09,0,.133,.013,"fff1d0")
	bowl.flush()
	var plates:M=a._model("dumplings",Vector3(-.261,.787,.0),0.)
	tray=plates.root
	for x:float in [0.,.528]:
		plates.disk(x,.054,.003,.124,.083,"557186",M.ENAMEL)
		plates.disk(x,.101,.003,.142,.036,"faf0d2",M.ENAMEL)
		for i:int in 8:
			plates.b(x+.079*cos(i*.787),.139+.009*sin(i*3.),.079*sin(i*.787),.062,.04,.043,"e9d8ad",0,12.,45*i)
	plates.flush()
	var dark:M=a._model("under_stamp",Vector3(.416,.823,.0),22.)
	shadow=dark.root
	dark.disk(0,0,0,.084,.067,"452c22",M.ENAMEL)
	dark.disk(0,.042,0,.074,.021,"af1e18",M.PLAID)
	dark.b(0,.128,0,.071,.147,.063,"864729",M.WOOD)
	dark.flush()
	var row:M=a._model("guest_line",Vector3(.0,.782,.073))
	silhouette=row.root
	row.b(.0,.004,.0,.326,.007,.255,"eee2bf")
	row.b(.0,.009,.045,.279,.004,.009,"4b6891")
	row.b(.0,.01,-.085,.269,.003,.011,"9b2d23")
	row.flush(false)

func present(s:Dictionary,dt:float)->void:
	_clock+=dt
	var in_menu:bool=s.mode=="menu"
	var opening:bool=s.mode=="intro"
	var contract:bool=s.mode=="table"
	var folded:bool=s.cover
	if s.mode=="breach":return
	intruder.present(a,s)
	if folded:_revealed=0.
	else:_revealed=minf(1.,_revealed+dt*1.6) if s.night==3 else 1.
	cloak.visible=folded or _revealed<1.
	cloak.scale.y=maxf(.01,1.-_revealed)
	cloak.position=a.SHRINE+Vector3(-.5,0.,.54)*_revealed
	old_cloth.visible=not folded and _revealed>.9
	p.general.visible=not folded and s.altar_level==0
	p.mosaic.visible=not folded and s.altar_level==2
	p.frugal.visible=false
	if folded:a._lights.altar.light_energy=0.
	for candle:MeshInstance3D in a._candles:candle.visible=not folded and s.circuits.altar
	for i:int in 3:a._rods[i].visible=not folded and i<s.incense
	for key:String in Home.GLOW:
		if Home.prompt(s,key).is_empty():
			a._show(key,false)
			a.targets.erase(key)
	p.milk_receipt.visible=s.night>=2 and not s.f.get("shoes",false) and not in_menu
	p.water_edge.visible=s.get("wet",false) and not in_menu
	if p.water_edge.visible:
		var light:=1. if s.circuits.light else .32
		if light!=_reflection:
			_reflection=light
			_water.set_shader_parameter("illumination",light)
	p.shoes.rotation.y=deg_to_rad(192 if s.f.get("shoes") else 12)
	p.shoes.position=Vector3(2.792,0,3.13) if s.f.get("shoes") else Vector3(1.007,0,3.499)
	sixth.visible=s.mode=="shoes" or s.f.get("shoe_end",false)
	sixth.rotation.y=PI if s.f.get("shoe_end") else -.28
	p.stool.position=GUEST if s.get("moved",false) else SEAT
	p.paper_leg.visible=s.get("fifth",false)
	p.fifth.hide()
	_taped.visible=s.taped
	a.targets.cup=CUP
	a.targets.shoes=SLIPPERS
	a.targets.receipt=Vector3(.222,.79,.092)
	a.targets.stool=p.stool.position+Vector3.UP*.33
	_linen.visible=s.night==5 and not s.f.get("warn",false) and not s.f.get("towel",false) and s.mode=="room"
	if _flyer_title and s.trash=="ads":
		var ink:="代 领 单"
		if s.night==1 and s.f.get("draft",false):ink="答 辩 稿"
		if s.night==3 and s.f.get("unsorted",false):ink="抄 表 联"
		if ink!=_flyer_title.text:_flyer_title.text=ink
	# The parcel and its physical hit body share the same parent.
	var parcel:bool=s.mode=="room" and s.get("stock",{}).get("packet",false)
	if parcel:
		p.packet.position=Vector3(.415,.04,3.226)
		a.targets.packet=p.packet.position+Vector3.UP*.09
	else:
		a.targets.erase("packet")
		if p.packet.visible:a._show("packet",false)
	p.mat.visible=not s.trash
	if p.mat.visible:a.targets.mat=Vector3(0,.025,3.311)
	else:a.targets.erase("mat")
	if s.get("ink_floor","") and s.get("wiped",false):
		_writing.text=s.ink_floor
		p.writing.position=a.fixtures.IMPRESSIONS[clampi(s.dirt-1,0,2)]
	_steam.mirror.text="五〇四\n陈福来" if s.night<=2 else ("鱼纹\n周明" if s.night==3 else "空碗")
	_steam.window.text="小满\n两瓶奶"
	var words:String=["","民生快讯\n四栋晚报","第 102 集\n大结局","三台 · 监控","试播" if s.night==3 else ("样张" if s.night==4 else "无信号")][s.channel]
	if s.night==6 and s.channel==1:words="周明　林晓雪\n陆明　　▏"
	if a.fixtures.panel.text!=words:a.fixtures.panel.text=words
	# The old lease owns the overhead VIP placard and its interaction body.
	if p.vip.visible:a._show("vip",false)
	supper.present(s)
	ticket.visible=s.page=="read" and s.title.contains("两联")
	var offset:=inserts.ROW_GAP
	if opening:offset=inserts.ROW_GAP*smoothstep(34.5,35.99,s.age)
	if s.mode=="film":offset=.0
	tissue.position.z=.092+offset
	table_glass.visible=s.mode!="film"
	tissue.visible=s.mode!="film"
	a._parts.table.get_node("Ashtray").visible=not contract and s.mode!="film" and not ticket.visible
	tray.visible=contract
	shadow.visible=contract and s.trial>=3
	silhouette.visible=contract
	var host:bool=contract or (opening and s.intro_shot in ["landlady","room","paper","carbon","coat"])
	p.boss.visible=host
	if host:
		p.boss.scale=Vector3.ONE*(.72 if contract else .77)
		p.boss.position=Vector3(-.42,-.21,-1.15) if contract else (Vector3(.1,0.,3.186) if s.age<30. else Vector3(-.729,.0,-.806))
		p.boss.rotation.y=.29 if contract else (PI if s.age<30. else .76)
		a.Cast.landlady(p,fposmod(s.age*.132,1.),true,0)
		p.boss.get_node("Coat/Offer/Lease").visible=false
		p.boss.get_node("Coat/Point/Key").visible=false
	var on_stage:bool=in_menu or (opening and s.intro_shot=="button")
	hero.person.visible=on_stage
	_portrait_light.visible=on_stage
	if on_stage:
		hero.person.position=Vector3(1.36,.0,.519)
		hero.person.rotation.y=.179+.033*sin(.71*_clock)
		hero.head.rotation.x=-.055+.025*sin(_clock*.71)
		hero.head.rotation.y=.095+.049*sin(_clock*.83)
		var eyes:=0.
		if opening:
			var time:float=s.age-18.85
			eyes=smoothstep(.04,.27,time)*(1.-smoothstep(2.52,2.89,time))
			var follow:=smoothstep(.12,.58,time)*(1.-smoothstep(2.62,3.18,time))
			hero.head.rotation.x+=.277*follow+.014*sin(time*4.42)*eyes
			hero.head.rotation.y-=.184*follow+.27*smoothstep(2.58,3.4,time)
		hero.head.idle(_clock,s.get("tenant_lips",0.),eyes)
		_portrait_light.position=hero.person.position+Vector3(.76,1.92,1.1)
	inserts.animate(s,hero.person,p.wardrobe)
