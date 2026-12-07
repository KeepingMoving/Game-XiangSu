extends RefCounted
## Station floor plates, traversable links and wall collision. All geometry is in metres.

const Kit := preload("res://remnant/world/voxel_set.gd")
const Visit := preload("res://remnant/world/station_profile.gd")
const Details := preload("res://remnant/world/station_details.gd")
const TEAL := "347f78"
const GREY := "62777d"
const COPPER := "967e4e"
const PANEL := "40565c"
const WHITE := "edf0d8"
var g: Kit

func build(kit: Kit, profile: Visit, traits: Array) -> void:
	g = kit
	_upper()
	_connections(profile,traits)
	_lower(profile,traits)
	_sanctum()
	_escape()
	Details.new().dress_architecture(g, profile)

func plate(x0: float,z0: float,x1: float,z1: float,y: float,tint: String) -> void:
	g.b((x0+x1)/2,y-0.22,(z0+z1)/2,x1-x0+0.12,0.44,z1-z0+0.12,tint,true)

func wall(x: float,z: float,w: float,d: float,y: float,h := 3.4,tint := GREY) -> void:
	g.add_collision(Vector3(x,y+h*0.5,z),Vector3(w,h,d))
	var bottom := minf(h,0.72)
	g.b(x,y+bottom*0.5,z,w,bottom,d,tint)
	if h > bottom:
		g.b(x,y+(h+bottom)*0.5,z,w,h-bottom,d,tint,false,Kit.UPPER)
	g.b(x,y+bottom-0.045,z,w+0.025,0.09,d+0.025,"879791")

func horizontal(z: float,x0: float,x1: float,y: float,gaps: Array, h := 3.0) -> void:
	var left := x0
	for gap: Vector2 in gaps:
		if gap.x > left: wall((left+gap.x)*0.5,z,gap.x-left,0.40,y,h)
		left = gap.y
	if left < x1: wall((left+x1)*0.5,z,x1-left,0.40,y,h)

func stamp(at: Vector3, value: String, size: float, ink: String) -> void:
	var text := g.letter(at,value,size,ink)
	text.rotation.x = -PI/2
	text.double_sided = true

func _upper() -> void:
	plate(-12,23.8,12,42,0,"7c8781")
	plate(-38,2,29,24,0,"778382")
	horizontal(42,-12,12,0,[])
	wall(-12,32.9,0.42,18.3,0)
	wall(12,32.9,0.42,18.3,0)
	horizontal(24,-38,29,0,[Vector2(-6.4,6.4)])
	wall(-38,13,0.5,22.1,0)
	wall(29,13,0.5,22.1,0)
	# The arcade and the control room both have a southern and a northern entry.
	for x in [-3.8,4.0]:
		wall(x,13.5,0.5,7.0,0)
		wall(x,3.55,0.5,2.8,0)
	# B3 is enclosed by complete walls and the keyed southern gate.
	wall(-34.0,6.55,0.40,9.1,0)
	wall(-20,6.55,0.40,9.1,0)
	horizontal(11.0,-34.0,-20.0,0,[Vector2(-28.75,-24.65)])
	horizontal(2.13,-34.0,-20.0,0,[])
	# Glazed tile grid, tactile route and inset floor type remain legible from above.
	for z in range(3,25,2):
		g.b(-4.5,0.008,z,66.7,0.016,0.026,"475a5e")
	for x in range(-37,30,2):
		g.b(x,0.008,13,0.026,0.016,21.7,"475a5e")
	for iz in range(9):
		for ix in range(12):
			var shade: String = ["768886","83938e","748583","7e8f88","7b8c86"][(ix*7+iz*11+ix*iz)%5]
			g.b(-11+ix*2,0.009,25+iz*2,1.984,0.019,1.984,shade)
	for z in range(25,42,2):
		g.b(0,0.01,z,23.7,0.02,0.029,"626e6d")
	for x in range(-11,12,2):
		g.b(x,0.009,33,0.028,0.02,17.7,"626e6d")
	route(Vector2(3.28,38),Vector2(3.28,2),0,"c7aa69")
	route(Vector2(-34,20.5),Vector2(25,20.5),0,"c7aa69")
	stamp(Vector3(-13.7,0.055,21.9),"B1   地下商街",0.62,"eed6a5")
	stamp(Vector3(15.2,0.055,22.0),"B2   站务控制室",0.62,"dfdec0")
	stamp(Vector3(-26.5,0.055,12.5),"B3   失物金库",0.33,"c4bf97")
	for x in [-6.8,6.8]:
		g.b(x,1.0,26.5,0.86,2.0,1.0,"466561",true)
		g.b(x,1.95,26.5,0.92,0.12,1.07,"f3c780",false,Kit.FIXTURE)
	for z in [26.5,32.5,38.5]:
		for x in [-11.4,11.4]:
			g.b(x,0.81,z,0.26,0.22,2.1,"fff2be",false,Kit.FIXTURE)

func route(a: Vector2,b: Vector2,y: float,tint: String) -> void:
	var d := b-a
	var transform := Basis(Vector3.UP,atan2(d.x,d.y))
	for i in range(ceili(d.length()/1.18)):
		var at := a+d.normalized()*(float(i)+0.5)*1.18
		g.box(Vector3(at.x,y+0.035,at.y),Vector3(0.16,0.045,0.92),Color(tint),false,0,transform)

func _connections(profile: Visit,traits: Array) -> void:
	var gaps: Array = [Vector2(-36.6,-30.6),Vector2(-15.6,-9.6),Vector2(-2.6,3.4),Vector2(14.8,21.2)]
	horizontal(2.05,-38,29,0,gaps,2.1)
	horizontal(-9.15,-48,46,-4,gaps,2.4)
	for gap: Vector2 in gaps:
		var x := (gap.x+gap.y)*0.5
		var w := gap.y-gap.x
		# Top surface meets the two floor plates at each end, including a small overlap.
		var run := 11.45
		var pitch := -atan2(4.0,run)
		g.box(Vector3(x,-2.10,-3.57),Vector3(w,0.22,sqrt(run*run+16.0)+0.45),Color("75847f"),true,0,Basis(Vector3.RIGHT,pitch))
		for j in range(14):
			var t := float(j)/13.0
			g.b(x,-4.0+4.0*t+0.015,-9.2+11.52*t,w-0.15,0.04,0.12,"bdac81")
		for side in [-1,1]:
			var sx: float = x+side*(w*0.5-0.09)
			g.box(Vector3(sx,-1.37,-3.57),Vector3(0.15,0.14,sqrt(run*run+16.0)),Color("8e8867"),false,0,Basis(Vector3.RIGHT,pitch))
			g.box(Vector3(sx,-1.52,-3.57),Vector3(0.20,1.03,sqrt(run*run+16.0)),Color("425857"),true,0,Basis(Vector3.RIGHT,pitch))
			for j in range(5):
				var t := (float(j)+0.5)/5.0
				g.b(sx,-3.32+t*4,-9.2+t*11.52,0.21,1.12,0.23,"a39772")
	if not profile.open_staff_stairs:
		wall(-33.6,1.94,5.9,0.5,0,2.3,"4b6666")
	else:
		stamp(Vector3(-33.5,0.055,3.25),"C4   备用楼梯",0.32,WHITE)
	var blocked := profile.root_barricade or "route" in traits
	if blocked:
		roots(Vector3(-12.6,0,2.07),5.9)
	for side in [-1,1]:
		g.b(0.4+side*1.48,-1.65,-3.95,0.55,0.92,1.25,"42716c",true)
		g.b(0.4+side*1.48,-1.16,-3.95,0.62,0.12,1.32,"8edeae",false,Kit.BEACON)

func roots(origin: Vector3, width: float) -> void:
	var count := ceili(width/0.6)
	for i in count:
		var x := -width*0.5+(float(i)+0.5)*width/count
		var h := 1.1+0.16*float((i*7)%8)
		g.box(origin+Vector3(x,h*0.50,0),Vector3(width/count+0.12,h,0.68),Color("577462"),true)
		g.box(origin+Vector3(x+0.13,h,0.02),Vector3(0.23,0.25,0.24),Color("ac9b65"))
		if i%2==0: g.box(origin+Vector3(x,h*0.52,0.40),Vector3(0.26,0.20,0.12),Color("8ddb9b"),false,Kit.BEACON)

func _lower(profile: Visit,traits: Array) -> void:
	plate(-48,-28.3,46,-9,-4,"667b7e")
	plate(-48,-41.5,46,-27.9,-4.20,"45545a")
	wall(-48,-25.3,0.45,32.4,-4.2,3.2)
	wall(46,-25.3,0.45,32.4,-4.2,3.2)
	horizontal(-41.5,-48,46,-4.2,[Vector2(-6.5,-0.7)],3.6)
	# Ballast, two tracks and bright visual platform limits.
	for x in range(-47,46):
		g.b(x,-3.975,-27.68,0.91,0.05,0.34,"d4ac56")
		for z in [-30.1,-32.1,-36.7,-38.7]:
			g.b(x,-4.10,z,1.02,0.09,0.11,"a39c86")
		if x%2==0:
			for z in [-31.1,-37.7]:
				g.b(x,-4.15,z,0.38,0.07,3.5,"705846")
	for x in [-38,-27,-12,9,24,40]:
		for z in [-10.3,-23.9]:
			if x==-38 or x==40: continue
			pier(Vector3(x,-4,z),0.95,3.4)
	route(Vector2(-44,-18.5),Vector2(44,-18.5),-4,"caaf74")
	stamp(Vector3(7.5,-3.92,-13.15),"C1    双轨站台",0.70,WHITE)
	stamp(Vector3(-19.5,-3.92,-26.2),"02   黑鸦列车",0.58,WHITE)
	stamp(Vector3(21,-3.92,-26.1),"03   悬空车厢",0.57,WHITE)
	stamp(Vector3(38,-3.90,-17.8),"X1   维修竖井",0.57,"eed78d")
	stamp(Vector3(-41,-3.90,-18),"X2   员工坡道",0.53,"a7d0be")
	train(Vector3(-18.0,-4.2,-32.15),19.2,0.22,"92afa7")
	train(Vector3(21.4,-4.2,-36.1),15.0,0.92,"adac92")
	# A broad maintenance gangway leads up to C3, with an open platform-side door.
	g.box(Vector3(21.4,-3.79,-32.12),Vector3(2.8,0.15,5.18),Color("8c8c72"),true,0,Basis(Vector3.RIGHT,atan2(0.92,5.04)))
	for j in range(8):
		var t := float(j)/7.0
		g.b(21.4,-4.18+t*0.92,-29.7-t*4.9,2.65,0.04,0.10,"cfb57c")
	for side in [-1,1]:
		wall(-43.2+side*3.18,-31.5,0.35,8.2,-4.2,1.7,"78867c")
	if profile.visit >= 2 or "route" in traits:
		roots(Vector3(-43.2,-4.2,-32.5),6.1)
	if "route" in traits:
		# Seal the optional east sidetrack; C1 always retains its main east-west aisle.
		for side in [-1,1]: wall(33.0+side*2.14,-32.6,0.31,6.6,-4.2,1.4,"63756b")
		roots(Vector3(33,-4.2,-33),4.15)
	for id in ["shaft","shaft2"]:
		var x := 39.5 if id=="shaft" else -43.2
		g.b(x,-3.55,-14.55,2.6,0.9,1.2,"526c66",true)
		g.b(x,-3.02,-14.55,2.7,0.18,1.35,"d6b272")
		for s in [-1,1]:
			g.b(x+s*1.65,-2.6,-13.2,0.35,2.8,0.36,"587a72",true)
			g.b(x+s*1.65,-1.12,-13.2,0.42,0.18,0.45,"b5e2b0",false,Kit.BEACON)
		if (id=="shaft" and profile.close_east_shaft) or (id=="shaft2" and not profile.open_staff_stairs):
			roots(Vector3(x,-4,-14.85),3.1)
	for x in [-9.0,1.8]:
		g.b(x,-2.83,-38.65,1.6,2.34,0.40,"4d665d",true)
	if profile.visit==3:
		for x in [-28,-10,7,17]:
			for i in range(4):
				g.b(x+i*0.55,-3.93,-20.3+sin(i+float(x))*0.6,0.66,0.11,0.27,"a89464")
	stamp(Vector3(-3.5,-4.11,-37.8),"D   站长令门",0.42,"b7cc99")

func train(origin: Vector3,length_m: float,deck: float,tint: String) -> void:
	var x := origin.x
	var z := origin.z
	var y := origin.y + deck
	g.b(x,y-0.12,z,length_m,0.24,3.22,"536669",true)
	wall(x,z-1.58,length_m,0.18,y,2.35,tint)
	for dir in [-1,1]:
		var side: float = float(dir)
		wall(x+side*(length_m*0.5-0.10),z,0.19,3.2,y,2.35,tint)
		var wing := length_m*0.5-1.6
		var mid := x+side*(wing*0.5+1.6)
		# Window frames and teal glazing bands follow the cutaway material.
		wall(mid,z+1.55,wing,0.20,y,1.0,tint)
		g.b(mid,y+1.02,z+1.56,wing,0.16,0.24,TEAL,false,Kit.UPPER)
		g.b(mid,y+2.22,z+1.55,wing,0.22,0.21,tint,false,Kit.UPPER)
		for n in range(4):
			g.b(mid-wing*0.43+n*wing*0.27,y+1.63,z+1.55,0.14,1.16,0.18,tint,false,Kit.UPPER)
		g.b(mid,y+0.17,z-1.2,wing-0.65,0.32,0.38,"526a65",true)

func pier(pos: Vector3, width: float, height: float) -> void:
	g.add_collision(pos+Vector3.UP*height*0.5,Vector3(width,height,width))
	g.box(pos+Vector3.UP*0.38,Vector3(width+0.11,0.76,width+0.11),Color("5b7371"))
	g.box(pos+Vector3.UP*(height+0.76)*0.5,Vector3(width,height-0.76,width),Color("8c9991"),false,Kit.UPPER)
	g.box(pos+Vector3.UP*(height*0.60),Vector3(width+0.04,0.28,width+0.04),Color(TEAL),false,Kit.UPPER)

func _sanctum() -> void:
	plate(-6.55,-47,-0.65,-41.25,-4.2,"52655f")
	wall(-6.55,-44.0,0.4,5.45,-4.2,3.8)
	wall(-0.65,-44.0,0.4,5.45,-4.2,3.8)
	plate(-20,-76,13,-46.5,-4.20,"58645b")
	horizontal(-46.65,-20,13,-4.20,[Vector2(-6.55,-0.65)],4.0)
	horizontal(-76.0,-20,13,-4.20,[Vector2(-6.55,-0.65)],4.0)
	wall(-20,-61.3,0.55,29.6,-4.2,4.0)
	wall(13,-61.3,0.55,29.6,-4.2,4.0)
	for x in [-12.6,4.8]:
		for z in [-68.0,-53.7]:
			pier(Vector3(x,-4.20,z),1.45,4.8)
	for i in range(60):
		var angle := TAU*i/60.0
		g.box(Vector3(-3.8+cos(angle)*10.2,-4.145,-61+sin(angle)*10.2),Vector3(0.20,0.09,0.91),Color("aca06b"),false,0,Basis(Vector3.UP,-angle))
	stamp(Vector3(-3.65,-4.12,-48.6),"D1    神树祭坛",0.55,"e1cf9c")

func _escape() -> void:
	plate(-6.55,-87.0,-0.65,-75.8,-4.20,"616c68")
	plate(-6.55,-87.0,40.2,-80.8,-4.20,"606e6a")
	plate(33.9,-81.0,40.2,-67.4,-4.20,"5c6b69")
	plate(11.8,-97.3,18.1,-86.8,-4.2,"59695d")
	wall(-6.55,-81.55,0.4,11.1,-4.20,2.4)
	wall(-0.65,-78.5,0.4,5.0,-4.20,2.4)
	horizontal(-80.82,-0.7,33.9,-4.20,[],2.4)
	horizontal(-86.95,-6.55,40.2,-4.20,[Vector2(12.2,17.7)],2.4)
	for x in [11.8,18.1]:
		wall(x,-92.1,0.42,10.4,-4.20,2.4)
	horizontal(-97.25,11.8,18.1,-4.20,[],2.4)
	wall(40.2,-77.3,0.4,19.7,-4.20,2.4)
	wall(33.9,-74.2,0.4,13.4,-4.20,2.4)
	horizontal(-67.45,33.9,40.2,-4.20,[],2.4)
	route(Vector2(-3.7,-74),Vector2(-3.7,-83.7),-4.2,"78b59f")
	route(Vector2(-3.7,-83.7),Vector2(37,-83.7),-4.2,"78b59f")
	route(Vector2(37,-83.7),Vector2(37,-69.8),-4.2,"78b59f")
	stamp(Vector3(16,-4.12,-83.1),"遗物 ↑      紧急电梯 →",0.53,"c2cca8")
	stamp(Vector3(37,-4.12,-74.0),"X3   电梯",0.50,"e1d398")
