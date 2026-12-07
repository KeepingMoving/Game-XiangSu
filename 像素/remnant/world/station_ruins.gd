extends RefCounted
## Repeated cast, brick and railway modules are assembled in metres into the station batch.

const Kit := preload("res://remnant/world/voxel_set.gd")
const Cast := preload("res://remnant/world/station_dressing.gd")
const STONE := ["55504b","66605a","494549","62605c","56565a","6e6357"]
const BRONZE := ["76613c","896f43","a0814e","637161","556b59","947147"]
const RUST := ["49494a","745446","5e4c41","756659","9c6b4a","5f5a52"]
var g: Kit
var rng := RandomNumberGenerator.new()

func build(kit: Kit) -> void:
	g = kit
	rng.seed = 731751
	altar(Vector3(-5.88,0,35.55),1.0)
	platform_wreck(Vector3(7.55,0,32.05))
	signboard(Vector3(3.84,2.7,29.9),"B2   站务控制室  →","PLATFORM  /  03",3.65)
	columns(Vector3(-8.45,0,28.2),4.4)
	columns(Vector3(7.95,0,26.2),3.6)
	banner(Vector3(-7.95,4.2,29.15),0.86,2.45)
	banner(Vector3(-4.7,3.75,30.5),0.65,1.75)
	coiled_root(Vector3(-10.8,.10,38.2),Vector3(-8.3,.12,33.4),0.27)
	coiled_root(Vector3(-8.3,.1,33.4),Vector3(-8.4,4.18,28.3),0.30)
	coiled_root(Vector3(-8.34,3.73,28.2),Vector3(-1.05,4.15,27.5),0.20)
	coiled_root(Vector3(-6.4,.28,35.6),Vector3(-3.75,.11,37.9),0.14)
	coiled_root(Vector3(5.2,.04,33.4),Vector3(8.3,1.95,31.9),0.18)
	coiled_root(Vector3(-7.51,.08,36.8),Vector3(-4.12,.10,37.7),.18)
	coiled_root(Vector3(-6.12,.12,35.5),Vector3(-7.66,3.33,35.0),.18)
	coiled_root(Vector3(5.68,.16,32.95),Vector3(3.44,.089,35.55),.13)
	for top in [Vector3(-6.8,3.64,32.74),Vector3(-3.12,2.77,30.67)]:
		banner(top,.66,1.67)
	# Torn hangings stay tethered to the remains of the cable tray across the hall.
	for z in [28.61,28.99]:
		g.b(-.25,4.37,z,16.6,.19,.17,"454b49",false,Kit.UPPER)
	for k in range(21):
		g.b(-8.25+k*.80,4.37,28.8,.075,.12,.51,"806c53",false,Kit.UPPER)
	for p in [Vector3(-7.95,4.2,29.15),Vector3(-4.7,3.75,30.5),Vector3(-6.8,3.64,32.74),Vector3(-3.12,2.77,30.67),Vector3(3.84,3.59,29.9)]:
		g.b(p.x,4.34,(28.8+p.z)*.5,.13,.14,p.z-28.8+.18,"646052",false,Kit.UPPER)
		g.b(p.x,(4.34+p.y)*.5,p.z,.051,4.38-p.y,.065,"a18b61",false,Kit.UPPER)
	rubble(Vector3(6.2,0,33.3),37,2.35,1.0)
	rubble(Vector3(-6.1,0,36.9),35,2.4,.95)
	drain(Vector3(.5,0,31.7),2.2)
	entry_threshold()
	damaged_wall(Vector3(-9.26,0,24.35),5.05,3.7)
	damaged_wall(Vector3(8.55,0,24.30),3.92,2.85)
	# Architectural language continues into functional rooms and both track beds.
	for x in [-33.,-22.,-10.,8.,19.]:
		damaged_wall(Vector3(x,0,23.72),4.45,2.95)
		banner(Vector3(x+.9,2.79,23.21),.63,1.83)
		rubble(Vector3(x+.6,0,22.35),17,2.1,.65)
	for x in [-33.,-25.,-13.,9.,23.,41.]:
		for z in [-10.8,-25.1]:
			rubble(Vector3(x,-4,z),12,2.0,.67)
		drain(Vector3(x,-4,-22.6),2.3)
	rail_bed()
	altar(Vector3(-12.6,-4.2,-70.7),1.28)
	for x in [-12.6,4.8]:
		for z in [-68.,-53.7]:
			columns(Vector3(x,-4.2,z),4.48)
			coiled_root(Vector3(x+1.85,-4.12,z+.64),Vector3(x,-.17,z),.23)
	for x in [-16.,3.7,9.9]:
		damaged_wall(Vector3(x,-4.2,-75.32),4.1,3.5)
		banner(Vector3(x,-.5,-74.83),.94,2.7)
	for p in [Vector3(23,0,4.5),Vector3(35,-4,-13),Vector3(-40,-4,-12)]:
		utility_box(p)
	for z in [8.65,16.65,32.,37.65,-12.,-18.,-49.,-63.,-73.]:
		var x := -11.52 if z>24. else (-19.35 if z < -42 else (-37.45 if z>0 else -46.8))
		var y := 0.0 if z>0 else -4.2
		ducts(Vector3(x,y,z))

func stone(at: Vector3, dimensions: Vector3, seed_i: int) -> void:
	g.box(at,dimensions,Color(STONE[absi(seed_i)%STONE.size()]))

func altar(p: Vector3, s: float) -> void:
	# The face sits behind two landings. The broadest plinth owns the collision.
	g.add_collision(p+Vector3(0,1.22,-.25)*s,Vector3(3.95,2.44,1.66)*s)
	for row in range(5):
		var width := 4.65-float(row)*.29
		var z := 1.32-row*.39
		for block in range(9):
			var x := (block-4)*width/9.0
			var at := p+Vector3(x,.10+row*.19,z)*s
			stone(at,Vector3(width/9.-.018,.195,.58)*s,row*13+block)
			g.box(at+Vector3(0,.078,.24)*s,Vector3(width/9.-.042,.052,.11)*s,Color("857961"))
	for stage in range(4):
		var width := 3.05-stage*.12
		var at := p + Vector3(0,.97+stage*.29,-.23)*s
		g.box(at,Vector3(width,.29,1.55)*s,Color(BRONZE[(stage+3)%6]))
		for i in range(10):
			var x := (float(i)-4.5)*.266
			g.box(at+Vector3(x,.03,.79)*s,Vector3(.22,.11,.11)*s,Color(BRONZE[(i+stage)%6]))
			if i%2==0:
				g.box(at+Vector3(x+.07,-.05,.80)*s,Vector3(.08,.10,.11)*s,Color("ba9460"))
	Cast.new().bronze_mask(g,p+Vector3(0,2.61,-.22)*s,1.31*s)
	for side in [-1.,1.]:
		var base := p+Vector3(side*1.67,0,-.41)*s
		for block in range(10):
			var w := .34 if block%3 else .46
			g.box(base+Vector3(0,.96+block*.26,0)*s,Vector3(w,.26,.48)*s,Color(BRONZE[(block+3)%6]))
			if block%3==1:
				g.box(base+Vector3(0,.94+block*.26,.26)*s,Vector3(w*.48,.094,.06)*s,Color("60a599"))
		g.box(base+Vector3(-side*.19,3.78,0)*s,Vector3(.78,.21,.57)*s,Color("b09559"))
		g.box(base+Vector3(-side*.46,3.98,-.012)*s,Vector3(.22,.49,.38)*s,Color("8c845b"))
		brazier(p+Vector3(side*2.19,0,1.04)*s,s)
	# Stepped ornamental fluting, individually raised rivets and real bronze stippling.
	for k in range(64):
		var x := rng.randf_range(-1.31,1.31)
		var y := rng.randf_range(.93,1.94)
		g.box(p+Vector3(snappedf(x,.075),snappedf(y,.07),.575)*s,Vector3(.081,.068,.055)*s,Color(BRONZE[k%6]))
	for level in range(6):
		for block in range(7):
			var at := p + Vector3((block-3)*.48,3.0+level*.225,-.89)*s
			if level+absi(block-3)>7: continue
			stone(at,Vector3(.467,.218,.56)*s,level*11+block)
	# Hammered eyelids follow two stepped rectangular spirals. Dark undercuts and
	# inset verdigris preserve their shape on the otherwise highly reflective bronze.
	for side in [-1.,1.]:
		var eye := p+Vector3(side*.64,2.78,.735)*s
		g.box(eye,Vector3(.33,.053,.063)*s,Color("3e493a"))
		g.box(eye+Vector3(0,.016,.044)*s,Vector3(.19,.060,.041)*s,Color("9ed8ad"),false,Kit.BEACON)
		for i in range(8):
			var u := i%4
			var v := floori(i/4.0)
			var pos := p+Vector3(side*(.86+u*.082),2.38+.105*v,.21)*s
			g.box(pos,Vector3(.077,.06,.09)*s,Color("41685d" if (i+v)%3 else "bc995f"))
		for row in range(2):
			var top := p+Vector3(side*.49,3.24+.083*row,.167)*s
			g.box(top,Vector3(.72,.04,.073)*s,Color("4e654f"))
	for i in range(9):
		var center := p+Vector3((i-4)*.102,2.11,.33)*s
		g.box(center,Vector3(.070,.037,.06)*s,Color("513d2d"))
	for i in range(12):
		var u := (i-5.5)*.245
		var top := p+Vector3(u,1.68,.591)*s
		g.box(top,Vector3(.18,.043,.062)*s,Color("b89f60"))
		g.box(top+Vector3(.069,-.063,.00)*s,Vector3(.047,.13,.063)*s,Color("487366"))

func brazier(p: Vector3,s: float) -> void:
	for i in range(3):
		var w := .60-.10*i
		g.box(p+Vector3.UP*(.11+i*.16)*s,Vector3(w,.17,w)*s,Color(BRONZE[(i+3)%6]))
	g.box(p+Vector3.UP*.57*s,Vector3(.63,.29,.63)*s,Color("a06f42"))
	g.box(p+Vector3.UP*.73*s,Vector3(.76,.09,.76)*s,Color("cc9758"))
	for i in range(13):
		var x := (i%4-1.5)*.13
		var z := (floori(i/4.)-1.3)*.13
		var h := .20+.14*float((i*7)%4)
		g.box(p+Vector3(x,.76+h*.5,z)*s,Vector3(.185,h,.16)*s,Color(["ffa447","ed7734","ffca6b"][i%3]),false,Kit.BEACON)
		g.box(p+Vector3(x+.031,.86+h,z-.036)*s,Vector3(.111,.16,.10)*s,Color("ffc57c"),false,Kit.BEACON)

func platform_wreck(p: Vector3) -> void:
	var length_m := 8.45
	g.add_collision(p+Vector3(0,1.15,0),Vector3(length_m,2.30,2.05))
	g.box(p+Vector3.UP*.55,Vector3(length_m,.42,2.18),Color("343b3f"))
	g.box(p+Vector3.UP*1.07,Vector3(length_m,.65,2.13),Color("6f6c61"))
	for wheel in [-3.04,-2.48,2.42,3.03]:
		g.box(p+Vector3(wheel,.25,.61),Vector3(.42,.48,.48),Color("282b2e"))
	for section in range(8):
		var x := -3.69+section*1.05
		var door := section in [2,5]
		var top := 2.68-.08*absi(section-4)
		g.box(p+Vector3(x,1.19,1.105),Vector3(.99,.20,.11),Color("843f32"))
		g.box(p+Vector3(x,.90,1.11),Vector3(.93,.12,.1),Color("be986c"))
		g.box(p+Vector3(x-.50,1.83,1.075),Vector3(.16,1.22,.18),Color(RUST[(section+3)%6]))
		g.box(p+Vector3(x,top,1.02),Vector3(1.07,.23,.27),Color("8d8980"))
		g.box(p+Vector3(x,1.43,1.10),Vector3(.94,.13,.16),Color("a09983"))
		g.box(p+Vector3(x,1.90,-.82),Vector3(.95,.99,.17),Color("233a40"))
		if door:
			g.box(p+Vector3(x,1.47,.94),Vector3(.74,1.67,.13),Color("3d4140"))
			g.box(p+Vector3(x,1.99,1.02),Vector3(.53,.65,.08),Color("223039"))
			g.box(p+Vector3(x+.28,1.38,1.09),Vector3(.049,.32,.055),Color("b99971"))
		elif section%3!=0:
			for pane in range(3):
				var py := 1.5+pane*.23
				g.box(p+Vector3(x-.32+pane*.11,py,1.036),Vector3(.27,.24,.05),Color("547682" if pane%2 else "36505c"))
		if not door:
			g.box(p+Vector3(x+.11,1.89,1.114),Vector3(.055,.91,.076),Color("817565"))
			g.box(p+Vector3(x,2.13,1.108),Vector3(.95,.058,.065),Color("666760"))
			if section%2==0:
				for chip in range(5):
					g.box(p+Vector3(x+.34-chip*.055,2.08-chip*.065,1.068),Vector3(.065,.069,.052),Color("a1a798"))
		if section not in [1,6]:
			g.box(p+Vector3(x,top+.09,-.04),Vector3(1.04,.16,2.18),Color(RUST[(section+2)%6]))
			for rib in range(3):
				g.box(p+Vector3(x,top+.18,-.73+rib*.47),Vector3(1.02,.07,.12),Color("766e60"))
		for fleck in range(6):
			g.box(p+Vector3(x+rng.randf_range(-.36,.36),rng.randf_range(.66,1.25),1.15),Vector3(.15,.065,.065),Color(RUST[rng.randi_range(0,5)]))
		for bolt_y in [.75,1.34,top-.02]:
			g.box(p+Vector3(x-.37,bolt_y,1.158),Vector3(.049,.049,.039),Color("aca898"))
		if section%3==0:
			var dent := Basis(Vector3.FORWARD,.09 if section%2 else -.06)
			g.box(p+Vector3(x+.24,1.07,1.173),Vector3(.52,.27,.052),Color("867867"),false,Kit.MATTE,dent)
	for side in [-1.,1.]:
		var end := p+Vector3(side*(length_m*.50-.08),1.55,-.02)
		g.box(end,Vector3(.20,1.52,2.04),Color("55595a"))
		for j in range(5):
			g.box(end+Vector3(side*.11,.43,-.72+j*.35),Vector3(.065,.65,.24),Color("30464c"))
			g.box(end+Vector3(side*.135,-.13,-.72+j*.35),Vector3(.09,.08,.27),Color("b89261"))
	# Ribbed rooftop ventilator and a peeled service cable reveal the rail car silhouette from above.
	for u in [-2.60,2.12]:
		g.box(p+Vector3(u,2.72,-.19),Vector3(1.32,.31,1.06),Color("535c5c"))
		for n in range(7):
			g.box(p+Vector3(u-.51+n*.17,2.904,-.18),Vector3(.084,.067,.79),Color("87938e"))
	for n in range(13):
		var u := -.95+n*.23
		var h := 2.7-absf(u)*.05
		g.box(p+Vector3(u,h+.11,-.54-.08*sin(n*.8)),Vector3(.25,.088,.093),Color("9a764e"))
	g.box(p+Vector3(-2.55,1.38,1.17),Vector3(.83,.31,.055),Color("27393b"))
	g.letter(p+Vector3(-2.55,1.39,1.21),"03 • 旧城",.17,"d4c39e")
	# Two exposed track ends run into the subsided hall.
	for z in [-.69,.69]:
		g.box(p+Vector3(-.3,.055,z),Vector3(10.4,.11,.12),Color("736756"))
	for i in range(12):
		g.box(p+Vector3(-5.25+i*.81,.035,0),Vector3(.28,.078,1.91),Color("4c443f"))

func columns(p: Vector3,h: float) -> void:
	g.add_collision(p+Vector3.UP*(h*.5),Vector3(.88,h,.88))
	for level in range(ceili(h/.28)):
		var wide := 1.12 if level%6==0 else .90
		stone(p+Vector3.UP*(.14+.28*level),Vector3(wide,.276,wide),level+2)
		for s in [-1.,1.]:
			g.box(p+Vector3(s*.32,.135+.28*level,.476),Vector3(.12,.27,.083),Color(BRONZE[(level+2)%6]))
	for k in [0,1,2]:
		g.box(p+Vector3.UP*(h-.14+k*.10),Vector3(1.09+.26*k,.14,1.1+.15*k),Color(BRONZE[(k+3)%6]))

func banner(top: Vector3,w: float,h: float) -> void:
	g.box(top+Vector3(0,.03,0),Vector3(w+.35,.12,.16),Color("97835c"))
	var cell := w/7.0
	for col in range(7):
		var x := (col-3)*cell
		var pieces := ceili(h/.20) - ((col*13+2)%4)
		for j in range(pieces):
			var gold := (j==2 or j==6) and col in [2,3,4] or col==3 and j in [3,4,5,7]
			var tint: String = "b19358" if gold else ["782f27","843e32","6b302c","894538"][(col+j%3)%4]
			g.box(top+Vector3(x,-.13-j*.195,.037*(col%3)),Vector3(cell+.004,.20,.073),Color(tint))

func coiled_root(a: Vector3,b: Vector3,width: float) -> void:
	var steps := maxi(3,ceili(a.distance_to(b)/.235))
	for i in range(steps):
		var t := float(i)/float(steps-1)
		var point := a.lerp(b,t)
		point.x += sin(t*6.1)*.32
		point.z += sin(t*4.8)*.33
		point = point.snapped(Vector3(.12,.10,.12))
		var w := width*(1.34-.38*t)
		g.box(point,Vector3(w*1.28,w*1.12,w*1.26)+Vector3.ONE*.10,Color(BRONZE[(i/3)%6]))
		if i%4==1:
			g.box(point+Vector3(w*.49,w*.38,w*.47),Vector3(.12,.07,.11),Color("57a190"),false,Kit.BEACON)
		if i%9==4:
			var side := 1. if i%2==0 else -1.
			for n in range(4):
				g.box(point+Vector3(side*n*.17,.035*n,n*.125),Vector3(.23-n*.025,.14,.19),Color("887445"))

func damaged_wall(p: Vector3,width: float,h: float) -> void:
	var cols := ceili(width/.48)
	for j in range(ceili(h/.28)):
		for i in range(cols):
			if j>8 and (i*7+j*13)%11<2: continue
			var x := (i-cols*.5+.5)*.48 + .11*(j%2)
			var d := rng.randf_range(.19,.29)
			stone(p+Vector3(x,(j+.5)*.28,-.03+d*.5),Vector3(.466,.272,d),rng.randi_range(0,5))
	for i in range(2):
		var x := (width*.43)*(i*2-1)
		g.box(p+Vector3(x,h*.5,.05),Vector3(.24,h,.39),Color("373d41"))
		for j in range(ceili(h/.61)):
			g.box(p+Vector3(x,.24+.61*j,.26),Vector3(.35,.14,.10),Color("7c7360"))

func rubble(p: Vector3,count: int,w: float,d: float) -> void:
	for i in range(count):
		var at := p + Vector3(rng.randf_range(-w,w),.025,rng.randf_range(-d,d))
		var sx := rng.randf_range(.09,.47)
		var sy := rng.randf_range(.05,.18)
		g.box(at+Vector3.UP*(sy*.5),Vector3(sx,sy,sx*.69),Color(STONE[i%6]),false,Kit.MATTE,Basis(Vector3.UP,rng.randf_range(-.32,.31)))

func drain(p: Vector3,w: float) -> void:
	g.box(p+Vector3.UP*.018,Vector3(w,.035,.40),Color("222d32"))
	for j in range(ceili(w/.16)):
		g.box(p+Vector3(-w*.47+j*.16,.045,0),Vector3(.062,.055,.37),Color("63655d"))
	for s in [-1.,1.]:
		g.box(p+Vector3(0,.044,.205*s),Vector3(w+.08,.05,.057),Color("8b806b"))

func utility_box(p: Vector3) -> void:
	g.box(p+Vector3.UP*.65,Vector3(.86,1.3,.49),Color("4e6464"))
	g.box(p+Vector3(0,.69,.26),Vector3(.71,1.04,.065),Color("434e51"))
	for i in range(5):
		g.box(p+Vector3(0,.92+i*.057,.30),Vector3(.44,.026,.046),Color("879385"))
	g.box(p+Vector3(-.16,.63,.31),Vector3(.16,.13,.04),Color("e49758"),false,Kit.BEACON)

func ducts(p: Vector3) -> void:
	for lane in range(3):
		var at := p+Vector3(.24+lane*.14,1.76+.23*lane,0)
		g.box(at,Vector3(.16,.15,3.35),Color(["776459","5d6b70","7c6e51"][lane]))
		for z in [-1.2,0.,1.2]:
			g.box(at+Vector3(.02,0,z),Vector3(.20,.21,.10),Color("909087"))

func signboard(p: Vector3,title: String,small: String,w: float) -> void:
	g.box(p,Vector3(w+.12,1.0,.19),Color("8f805f"))
	g.box(p+Vector3(0,0,.095),Vector3(w,.88,.075),Color("1d3037"))
	for s in [-1.,1.]:
		g.box(p+Vector3(s*w*.42,.74,-.05),Vector3(.07,.52,.08),Color("846e4e"))
		g.box(p+Vector3(s*w*.43,-.31,.148),Vector3(.052,.05,.032),Color("bca17a"))
	g.letter(p+Vector3(0,.11,.151),title,.38,"e7cc98")
	g.letter(p+Vector3(0,-.24,.151),small,.14,"a9b7ad")

func rail_bed() -> void:
	for x in range(-46,45):
		for n in range(4):
			rubble(Vector3(x,-4.20,-39.9+n*3.24),3,.41,.56)
	for p in [Vector3(-41.,-4.,-21.3),Vector3(13.,-4.,-24.4),Vector3(29.,-4.,-17.2)]:
		coiled_root(p,p+Vector3(4.7,.27,-2.4),.23)

func entry_threshold() -> void:
	# Disused concourse behind the closed arrival shutter, where the camera can see over its cutaway.
	g.b(0,-.28,46.72,42.,.48,10.2,"445157",false,Kit.PAVERS)
	for x in [-17.,17.]:
		g.b(x,-.25,33.0,10.0,.44,18.6,"40484a",false,Kit.PAVERS)
	for x in [-12.,-7.,-.3,6.4,11.8]:
		damaged_wall(Vector3(x,0,42.28),4.7,2.35)
		for n in range(3):
			g.b(x,.29+n*.18,42.65,4.90,.11,.12,"615447")
		rubble(Vector3(x,0,43.5),12,2.,.56)
	for s in [-1.,1.]:
		for n in range(3):
			g.b(s*12.6,.63+.21*n,34.4,.13,.14,15.6,"676754")
		for z in [29.1,34.3,39.5]:
			g.b(s*12.5,.8,z,.49,1.6,.35,"3a4549")
	for p in [Vector3(-1.62,0,34.61),Vector3(1.32,0,37.8),Vector3(-.25,0,31.)]:
		for n in range(4):
			var q: Vector3=p+Vector3(rng.randf_range(-.49,.49),.04,rng.randf_range(-.65,.65))
			var turn := Basis(Vector3.UP,rng.randf_range(-.8,.8))
			g.box(q,Vector3(.23,.025,.33),Color(["877968","a29173","756d65","706458"][n]),false,Kit.MATTE,turn)
			g.box(q+Vector3.UP*.015,Vector3(.16,.015,.033),Color("635b51"),false,Kit.MATTE,turn)
