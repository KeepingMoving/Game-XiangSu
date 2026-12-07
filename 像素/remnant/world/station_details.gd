extends RefCounted
## Voxel furnishings, discoverable objects and entry-controlled shutters.

const Kit := preload("res://remnant/world/voxel_set.gd")
const Art := preload("res://remnant/world/station_dressing.gd")
const Visit := preload("res://remnant/world/station_profile.gd")
const INK := "263f46"
const DARK := "425754"
const BRASS := "bf9b65"
const JADE := "6bb79c"
const LIGHT := "b2f0cb"
const PICKUP_NAMES := {
	"supply":"维修箱","battery1":"B-01","battery2":"B-02","key":"库房钥匙","station_key":"站长令",
	"root1":"根须 I","root2":"根须 II","fuse":"备用保险丝","backup":"备援电源","shaft":"X1",
	"shaft2":"X2","shrine":"灵韵祭坛","boss_supply":"战备柜","lift":"X3","monitor":"监控台",
	"corpse":"遗物包","sun":"神树残枝","ammo_c1":"补给","ammo_b2":"补给","smg":"黑鸦装备",
	"jade":"镇魂玉","compass":"引力罗盘"
}

func build(station, g: Kit) -> void:
	_doors(station)
	for id: String in station.markers():
		match id:
			"gate","blast","lock","pillar","lift": continue
			"shaft","shaft2":
				# Shared engine housings remain on site even when one exit is dead.
				pickup(station,id,station.marker(id))
			_:
				var point: Vector3 = station.marker(id)
				if id not in ["root1","root2","sun","shrine"]:
					g.b(point.x,point.y-0.46,point.z,1.1,0.77,0.70,"56645d",true)
					g.b(point.x,point.y-0.065,point.z,1.18,0.07,0.76,BRASS)
				pickup(station,id,point)

func _doors(station) -> void:
	door(station,"blast",Vector3(-3.6,-4.2,-41.45),Vector3(5.95,2.65,0.38),"封印祭坛")
	door(station,"escape",Vector3(-3.6,-4.2,-75.98),Vector3(5.90,2.55,0.40),"紧急疏散")
	door(station,"lock",Vector3(-26.70,0,11.0),Vector3(4.18,2.55,0.33),"失物金库")
	door(station,"gate",Vector3(0.40,-2.02,-3.90),Vector3(2.35,1.01,0.24),"检票")
	door(station,"lift",Vector3(37.0,-4.2,-68.55),Vector3(3.95,2.55,0.32),"紧急电梯")
	var pillar := Kit.new()
	pillar.name = "SealCore"
	pillar.position = Vector3(-4.0,-4.20,-60.5)
	station.add_child(pillar)
	pillar.b(0,0.17,0,2.2,0.34,2.2,DARK,true)
	for n in range(10):
		var w := 1.30 - float(n%4)*0.16
		pillar.b(0,0.41+n*0.23,0,w,0.23,w,BRASS if n%3==2 else "507867",true)
		if n%4==0:
			pillar.b(0,0.54+n*0.23,0,w+0.05,0.07,w+0.05,LIGHT,false,Kit.BEACON)
	pillar.b(0,2.76,0,0.55,0.27,0.55,LIGHT,false,Kit.BEACON)
	pillar.finish()
	station.register_gate("pillar",pillar)

func door(station,id: String,at: Vector3,dimensions: Vector3,caption: String) -> void:
	var model := Kit.new()
	model.name = "Barrier_"+id
	model.position = at
	model.set_font(preload("res://remnant/ui/sans.ttf"))
	station.add_child(model)
	model.add_collision(Vector3.UP*dimensions.y*0.5,dimensions)
	model.b(0,dimensions.y*0.5,0,dimensions.x,dimensions.y,dimensions.z,"477066")
	for n in range(maxi(2,roundi(dimensions.x/0.38))):
		var npos: float = -dimensions.x/2+0.18+n*0.38
		model.b(npos,dimensions.y*0.53,dimensions.z*0.5+0.025,0.14,dimensions.y*0.90,0.06,"b59460" if n%3==1 else "648779")
	if id=="lock":
		model.b(0,1.02,-dimensions.z*0.5-0.09,0.54,0.14,0.13,"dbae69")
		for child in model.get_children():
			if child is StaticBody3D: child.add_to_group("remnant_spirit_passage")
	var label := model.letter(Vector3(0,dimensions.y+0.23,0),caption,0.26,"fce4a2")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	model.finish()
	station.register_gate(id,model)

func pickup(station,id: String,world_point: Vector3) -> void:
	var item := Kit.new()
	item.position = world_point
	item.name = "Point_"+id
	item.set_font(preload("res://remnant/ui/sans.ttf"))
	station.add_child(item)
	match id:
		"battery1","battery2":
			item.b(0,0.21,0,0.85,0.40,0.44,"dfa553")
			item.b(0,0.25,0.24,0.55,0.15,0.04,LIGHT,false,Kit.BEACON)
			item.b(0,0.45,0,0.40,0.10,0.20,DARK)
			for x in [-0.35,0.35]: item.b(x,0.22,0,0.10,0.46,0.48,INK)
		"key","station_key":
			item.b(0,0.12,0,0.56,0.19,0.39,BRASS)
			item.b(0,0.25,0,0.40,0.11,0.30,"e2c486",false,Kit.BEACON)
			item.b(0,0.33,0,0.22,0.13,0.20,JADE)
		"monitor","backup":
			item.b(0,0.32,0,0.92,0.64,0.48,INK)
			item.b(0,0.36,0.26,0.69,0.40,0.07,JADE,false,Kit.FIXTURE)
			for j in range(3): item.b(-0.08+j%2*0.12,0.27+j*0.10,0.31,0.40-j*0.07,0.024,0.02,"c2d5a8",false,Kit.BEACON)
		"root1","root2","sun":
			item.b(0,-0.62,0,0.78,1.25,0.69,"59725f")
			for k in range(8):
				var v := Vector3(float(k%3)*0.20,float(k)*0.21-0.9,float(k%2)*0.16)
				item.box(v,Vector3(0.34,0.32,0.37),Color(BRASS))
				if k%2==1: item.box(v+Vector3(0.28,0.13,0),Vector3(0.21,0.12,0.18),Color(LIGHT),false,Kit.BEACON)
			item.visible = id!="sun"
		"curio","toy","bell","pack","chest","cache","evidence","jade","compass":
			_relic(item,id)
		"shaft","shaft2","shrine":
			for k in range(12):
				var angle := TAU*k/12.0
				item.b(cos(angle)*0.54,0.12,sin(angle)*0.54,0.24,0.22,0.24,BRASS)
			item.b(0,0.17,0,0.62,0.32,0.62,"537769")
			item.b(0,0.39,0,0.25,0.18,0.25,LIGHT,false,Kit.BEACON)
		_:
			item.b(0,0.12,0,0.84,0.40,0.56,"9a7350" if id!="corpse" else "565251")
			for d in [-0.29,0.29]:
				item.b(d,0.12,0,0.11,0.44,0.58,INK)
			item.b(0,0.17,0.30,0.26,0.12,0.06,"efba70",false,Kit.BEACON)
	if PICKUP_NAMES.has(id):
		var label := item.letter(Vector3(0,0.85,0),PICKUP_NAMES[id],0.26,"f5ddaa")
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.visibility_range_end = 32.0
	item.finish()
	station.register_pickup(id,item)

func _relic(item: Kit,id: String) -> void:
	item.b(0,0.035,0,0.75,0.07,0.58,"384d47")
	match id:
		"curio":
			item.b(0,0.115,0,0.71,0.085,0.10,BRASS)
			item.b(-0.29,0.20,0,0.22,0.20,0.18,JADE)
		"toy":
			item.b(0,0.23,0,0.39,0.26,0.31,"a67751")
			item.b(0.17,0.38,-0.03,0.18,0.17,0.19,"d1a679")
			item.b(0.31,0.38,-0.01,0.12,0.06,0.12,BRASS)
		"bell":
			for i in range(4): item.b(0,0.12+i*0.09,0,0.42-0.06*i,0.11,0.36-0.04*i,BRASS)
		"pack","evidence":
			item.b(0,0.11,0,0.53,0.14,0.36,"d2b68f" if id=="pack" else "a1a07c")
			for n in range(3): item.b(-0.02,0.19,-0.08+n*0.07,0.28-0.03*n,0.014,0.023,INK)
		"compass","jade":
			for n in range(8):
				var a := float(n)*TAU/8.0
				item.b(cos(a)*0.23,0.18,sin(a)*0.23,0.14,0.19,0.14,JADE if id=="jade" else BRASS)
			if id=="compass": item.b(0,0.23,0,0.36,0.1,0.08,LIGHT)
		_:
			Art.new().bronze_mask(item,Vector3(0,0.32,0),0.27)

func dress_architecture(g: Kit,p: Visit) -> void:
	_arrivals(g)
	# Merchant displays face the U-shaped aisles. Some of the waiting figures never move.
	for x in [-34.0,-20.0,-7.2]:
		g.b(x,0.63,18.7,2.15,1.25,1.15,"745f4a",true)
		for n in range(5):
			g.b(x+(n-2)*0.36,1.37,18.7,0.24,0.30+n%3*0.11,0.32,["a0b8a1","c6aa78","9e7560"][n%3])
	for idx in range(6):
		var x: float = -35.0+idx*4.70
		var pos := Vector3(x,0,22.8)
		g.box(pos+Vector3.UP*0.07,Vector3(0.77,0.14,0.72),Color("51615f"))
		g.box(pos+Vector3.UP*0.55,Vector3(0.19,0.82,0.16),Color("89988f"))
		g.box(pos+Vector3.UP*1.20,Vector3(0.53,0.65,0.33),Color("b8b7a1"))
		g.box(pos+Vector3.UP*1.75,Vector3(0.32,0.38,0.33),Color("c5c0a9"))
	for k in range(7):
		var z := 5+k*2.49
		g.b(-37.63,1.28,z,0.32,2.55,2.23,"557271",true)
		g.b(-37.43,1.40,z,0.11,1.18,2.08,"344b51")
		g.b(-37.42,2.44,z,0.12,0.12,2.14,"d69d70",false,Kit.FIXTURE)
	for i in range(5):
		var x := 6.5+i*4.9
		g.b(x,0.74,3.16,3.7,1.48,1.15,"466267",true)
		g.b(x,1.88,3.35,2.1,0.91,0.55,INK)
		g.b(x,1.90,3.65,1.84,0.56,0.07,"8dd3bc",false,Kit.FIXTURE)
	# First expedition equipment and a seated pioneer silhouette just off the spawn line.
	for i in range(3):
		g.b(7.2,0.49,35+i*1.24,1.6,0.98,1.07,"737869",true)
		for x in [6.65,7.75]: g.b(x,0.51,35+i*1.24,0.13,1.06,1.12,DARK)
	g.b(-6.8,0.27,30.1,0.82,0.54,0.48,"798075")
	g.b(-6.8,0.75,29.9,0.64,0.65,0.45,"526363")
	g.b(-6.8,1.18,29.9,0.37,0.34,0.38,"a59370")
	for x in [-7.06,-6.55]: g.b(x,0.20,30.7,0.26,0.32,0.96,"465658")
	Art.new().bronze_tree(g,Vector3(-15.8,-4.2,-72.4))
	for i in range(32):
		var ang := TAU*i/32
		var q := Vector3(-14.9+cos(ang)*3.0,-4.115,-70.0+sin(ang)*3.0)
		g.box(q,Vector3(0.33,0.10,0.41),Color("ac9568"),false,0,Basis(Vector3.UP,-ang))
	# Bronze travels outward each visit, as bands and stepped holdfasts along the floor.
	for branch in range(4+p.visit*3):
		var start := Vector3(float((branch*19)%67)-32.0,-4.10,-39.6+float(branch%4)*2.19)
		for joint in range(6+p.visit*3):
			var at := start+Vector3(joint*0.58,0,joint*0.38+0.45*sin(joint*.78+branch))
			g.box(at,Vector3(0.78,0.17,0.48),Color("7b8861" if joint%3 else "b29561"))
			if joint%4==0:
				g.box(at+Vector3(0.17,0.15,0),Vector3(0.22,0.34,0.20),Color("81ab82"))
	for i in range(p.visit*5):
		var x: float = -8.4+float((i*17)%16)
		g.b(x,0.08,29.0+float((i*7)%7)*0.22,0.26,0.11,0.22,"a78a5a")
func _arrivals(g: Kit) -> void:
	# A sunken enamel sign replaces the station nameplate lost with the roof cutaway.
	g.b(-1.23,0.036,29.6,8.2,0.052,2.38,"a78d59")
	g.b(-1.23,0.067,29.6,7.97,0.038,2.17,"294c50")
	var sign := g.letter(Vector3(-1.23,0.104,29.32),"青 铜 诡 面 站",0.61,"eadcb8")
	sign.rotation.x=-PI/2
	var sub := g.letter(Vector3(-1.23,0.107,30.21),"03    /    BRONZE MASK STATION",0.24,"86bba5")
	sub.rotation.x=-PI/2
	# A waiting bench and obsolete timetable are useful urban scale references.
	for z in [29.7,34.0,38.3]:
		g.b(-10.24,0.39,z,1.50,0.53,3.0,"43575a",true)
		for rail in range(5):
			g.b(-10.80+rail*0.28,0.705,z,0.21,0.10,2.90,"a69172")
		g.b(-10.98,1.0,z,0.16,0.65,3.02,"54706b",true)
		for side in [-1,1]:
			g.b(-10.23,0.92,z+side*1.49,1.33,0.11,0.12,"c39c61")
	for z in [29.3,30.6,31.9]:
		g.b(10.9,1.26,z,1.20,2.52,1.08,"607b76",true)
		g.b(10.25,1.54,z,0.10,1.03,0.77,"37555a")
		g.b(10.23,0.64,z,0.11,0.29,0.68,"b89461")
		for n in range(3): g.b(10.17,1.22+n*0.29,z,0.05,0.06,0.49,"b0c6a6",false,Kit.BEACON)
	for x in [-8.3,8.3]:
		g.b(x,0.15,38.5,1.30,0.30,1.30,"526666",true)
		g.b(x,1.04,38.5,0.91,1.50,0.91,"8a9c91",true)
		g.b(x,1.86,38.5,1.02,0.19,1.02,"c0a487")
		g.b(x,2.05,38.5,0.85,0.19,0.85,"f5c98b",false,Kit.FIXTURE)
	for x in [-8.4,7.7]:
		for n in range(8):
			var t := float(n)
			g.b(x+t*0.26,0.058,27.7,0.18,0.046,0.47,"b19a6e" if n%2 else "47595b")
