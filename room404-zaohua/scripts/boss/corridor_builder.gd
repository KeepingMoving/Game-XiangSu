extends "res://scripts/boss/voxel_set.gd"
## The apartment owns its four inner walls. These four outer corridors meet
## the existing slab at 4.25 m. Nothing here replaces the room's Environment.
const LAMPS: Array[Vector3] = [Vector3(-5.7,3.08,5.38),Vector3(.1,3.08,5.38),Vector3(7.8,3.08,2.36)]
const RED_CROSS := Vector3(7.8,0,1.2)
const LEASE := Vector3(7.8,1.5,-3.5)
const NEIGHBORS := [Vector3(-6.2,0,6.8),Vector3(-1.8,0,6.8),Vector3(5.2,0,5.4)]
const FACES = preload("res://room404/world/cast.gd")
var lamps: Array[OmniLight3D] = []
var lights: Array[Node3D] = []
var blockers: Node3D
var bowl: Node3D
var props: Dictionary = {}
var friends: Array[Node3D] = []
var aides: Array[Node3D] = []
var _owner: Node3D
var _cross: Node3D
var _keyboard: Node3D
var _flash: OmniLight3D


func build(parent: Node3D) -> void:
	_owner = parent
	var structure := batch(parent,"Corridor_South")
	for bounds: Rect2 in [Rect2(-8,4.25,17.5,2.55),Rect2(-8,-6.8,17.5,2.55),
			Rect2(-8,-4.25,3.75,8.5),Rect2(4.25,-4.25,5.25,8.5)]:
		var mid := bounds.get_center()
		var dim := bounds.size
		structure.b(mid.x,-.1,mid.y,dim.x,.2,dim.y,TILE,Model.FLOOR_TILE)
		structure.collider("floor",mid.x,-.1,mid.y,dim.x,.2,dim.y)
		structure.b(mid.x,3.52,mid.y,dim.x,.24,dim.y,LIME,Model.PAINT)
		structure.collider("roof",mid.x,3.52,mid.y,dim.x,.24,dim.y)
	structure.b(0,.008,4.12,2.21,.015,.39,TRIM,Model.STEEL)
	structure.b(-4.12,.008,.8,.39,.015,3.,TRIM,Model.STEEL)
	structure.flush()
	_wall("SouthFacade",Vector3(.75,0,6.9),17.95,180)
	_wall("NorthFacade",Vector3(.75,0,-6.9),17.95,0)
	_wall("WestFacade",Vector3(-8.1,0,0),13.6,90)
	_wall("EastFacade",Vector3(9.6,0,0),13.6,-90)
	_hallway()
	_staircase()
	_clothesline()
	_make_barriers()
	_neighbors()
	_lighting()


func _wall(title: String, at: Vector3, span: float, yaw: float) -> void:
	var wall := batch(_owner,title,at,yaw)
	wall.b(0,.6,0,span,1.2,.2,GREEN,Model.PAINT)
	wall.b(0,2.3,0,span,2.2,.2,LIME,Model.PAINT)
	wall.b(0,.085,.105,span,.17,.056,TRIM)
	wall.b(0,1.19,.105,span,.048,.022,LEAF)
	for i in 3:
		wall.b(0,2.82+i*.071,.153,span,.044,.05,TRIM,Model.STEEL)
	for i in range(-int(span*.5)+1,int(span*.5),2):
		wall.b(i,2.88,.19,.076,.24,.04,TILE,Model.STEEL)
	wall.collider("wall",0,1.7,0,span,3.4,.2)
	wall.flush()


func _hallway() -> void:
	for i in 4:
		var x: float = [-6.2,-1.8,2.85,6.9][i]
		var door := batch(_owner,"SteelGate%d"%i,Vector3(x,0,6.78),180.)
		door.b(0,1.16,0,1.43,2.32,.06,TRIM,Model.STEEL)
		door.b(0,1.12,.045,1.27,2.2,.065,STEEL,Model.STEEL)
		for j in 9:
			door.b((j-4)*.136,1.09,.086,.048,2.18,.051,TRIM,Model.STEEL)
		for signum: int in [-1,1]:
			door.b(.671*signum,1.12,.085,.082,2.26,.11,GREEN,Model.STEEL)
		door.b(0,1.18,.12,1.25,.48,.056,LEAF,Model.STEEL)
		door.b(-.52,1.12,.198,.08,.28,.082,GOLD,Model.STEEL)
		door.b(0,2.48,.083,1.34,.305,.081,BLACK)
		var nameplate: String = ["403  ·  小刘","402  ·  王姨","401","楼梯间"][i]
		door.label(nameplate,0,2.49,.14,.175,WARM,true)
		door.flush()
	var board := batch(_owner,"Community",Vector3(.56,1.63,6.77),180)
	board.b(0,0,.026,1.86,1.22,.054,TRIM,Model.WOOD)
	board.b(0,0,.067,1.73,1.12,.042,LEAF)
	board.label("幸福小区   •   公告栏",0,.414,.097,.122,WARM,true)
	for i in 8:
		board.b((i%4-1.5)*.38,.115-floori(i*.25)*.41,.108,.335,.38,.022,PAPER if i%3 else BOARD,0,(i%3-1)*6.)
		for j in 4:
			board.b((i%4-1.5)*.38,.22-floori(i*.25)*.41-j*.06,.124,.22,.014,.016,RED if j==0 else TRIM)
	board.flush()
	for i in 3:
		var location: Vector3 = [Vector3(-7.38,0,4.74),Vector3(3.5,0,6.27),Vector3(-7.36,0,-1.85)][i]
		var key := "boss_cover_"+str(i)
		var prop := batch(_owner,"Cover%d"%i,location)
		match i:
			0:
				for s: int in [-1,1]:
					for j in 16:
						var a := j*.392699
						prop.b(.52*s+.35*cos(a),.36+.35*sin(a),0,.16,.064,.09,BLACK,0,j*22.5+90)
						prop.post(Vector3(.52*s,.36,0),Vector3(.52*s+.326*cos(a),.36+.326*sin(a),0),.012,TILE)
					prop.post(Vector3(.52*s,.36,0),Vector3(.26*s,.85,0),.06,STEEL,Model.STEEL)
				prop.b(.02,.85,0,.64,.065,.05,STEEL)
				prop.b(-.31,.928,0,.265,.069,.19,BLACK)
				prop.b(.29,.94,0,.04,.21,.05,TRIM)
				prop.b(.29,1.04,0,.07,.06,.53,TRIM)
			1:
				for j in 3:
					var x := .387*(j%2*2-1) if j<2 else -.11
					var y := .301 if j<2 else .912
					prop.b(x,y,0,.76,.6,.645,BOARD,Model.WOOD)
					prop.b(x,y,0,.115,.613,.654,WOOD)
					prop.label("易碎",x+.186,y,.331,.094,BLACK)
			2:
				for j in 5:
					prop.disk(0,.084+.165*j,0,.35+.1*sin(.87*j),.165,WOOD,Model.WOOD)
				prop.b(0,.874,0,.685,.1,.66,TRIM)
				prop.b(0,.485,.46,.31,.31,.025,RED,0,45.)
				prop.label("福",0,.485,.483,.22,WARM,true)
		prop.pool(Vector3(0,.017,0),Vector2(1.66,.98),BLACK,.57)
		prop.flush()
		var dims: Vector3 = [Vector3(1.68,.96,.39),Vector3(1.54,1.23,.69),Vector3(.86,.96,.85)][i]
		prop.collider(key,0,dims.y*.5,0,dims.x,dims.y,dims.z).collision_layer = 9
		props[key] = prop.root


func _staircase() -> void:
	var stair := batch(_owner,"Stairwell_East")
	# A short ascending half-flight at the inner edge of the stairwell.
	for i in 9:
		var height := .16*(i+1)
		var z := 2.46-.33*i
		stair.b(5.15,height*.5,z,1.62,height,.33,TILE,Model.FLOOR_TILE)
		stair.b(5.15,height,z+.147,1.62,.03,.04,GOLD,Model.STEEL)
		stair.b(5.95,height+.444,z,.049,.899,.054,STEEL,Model.STEEL)
	stair.b(5.15,.72,-.73,1.62,1.44,.75,TILE,Model.PAINT)
	# A continuous collision ramp under the nine treads avoids catching
	# the player's capsule on each step or requiring repeated jumps.
	var ramp := stair.collider("floor",5.15,.642,1.14,1.62,.184,3.307)
	ramp.rotation.x = atan2(1.44,2.97)
	stair.collider("floor",5.15,.72,-.73,1.62,1.44,.75)
	stair.collider("wall",5.95,1.23,1.14,.074,1.95,2.94)
	stair.post(Vector3(5.95,1.03,2.53),Vector3(5.95,2.38,-.3),.072,WOOD,Model.WOOD)
	for i in 7:
		stair.b(4.39+.26*i,1.932,-.275,.047,1.03,.054,STEEL,Model.STEEL)
	stair.b(5.15,2.46,-.275,1.62,.071,.09,WOOD,Model.WOOD)
	stair.b(5.15,2.07,-.215,.86,.33,.046,RED)
	stair.label("504",5.15,2.07,-.18,.228,WARM,true)
	for i in 4:
		stair.b(9.472,1.98,-2.42+1.82*i,.043,1.52,1.32,STEEL)
		stair.b(9.436,1.98,-2.42+1.82*i,.044,1.41,1.22,BLACK)
		for j in 5:
			stair.b(9.39,1.98,-2.89+1.82*i+j*.24,.043,1.43,.045,TILE,Model.STEEL)
	stair.flush()
	var marker := batch(_owner,"Cross",RED_CROSS)
	for s: int in [-1,1]:
		marker.b(0,.022,0,2.28,.027,.223,ALERT,Model.NEON,0,45.*s)
	marker.pool(Vector3(0,.013,0),Vector2(3.,3.),RED,.42)
	marker.flush(false)
	_cross = marker.root
	_cross.hide()


func _clothesline() -> void:
	var lane := batch(_owner,"Corridor_WestNorth")
	for i in 5:
		var x := -6.47+3.39*i
		lane.b(x,1.96,-6.751,2.1,1.43,.075,STEEL,Model.STEEL)
		lane.b(x,1.96,-6.693,1.95,1.296,.045,BLACK)
		for j in 7:
			lane.b(x+(j-3)*.27,1.96,-6.652,.043,1.3,.04,TILE)
		lane.b(x,1.24,-6.66,2.15,.096,.22,TILE)
		lane.b(x,1.96,-6.65,1.96,.04,.031,STEEL)
		lane.pool(Vector3(x,.02,-5.76),Vector2(3.4,2.5),STEEL,.61)
	lane.b(.46,2.66,-6.26,17.73,.022,.026,BLACK)
	for i in 16:
		var x := -6.75+i*.972
		var tint: String = [PAPER,GREEN,STEEL,RED][i%4]
		lane.b(x,2.19,-6.26,.56,.88,.068,tint,Model.PLAID,(i%3-1)*2.)
		for s: int in [-1,1]:
			lane.b(x+s*.31,2.49,-6.26,.27,.23,.05,tint,Model.PLAID,12.*s)
			lane.b(x+s*.2,2.651,-6.21,.047,.114,.044,BOARD)
	lane.flush()


func _make_barriers() -> void:
	var gates := batch(_owner,"LockedGrates")
	for gap: Vector3 in [Vector3(-6.12,0,4.02),Vector3(6.88,0,-4.21)]:
		var w := 3.85 if gap.x<0 else 5.31
		gates.collider("wall",gap.x,1.43,gap.z,w,2.86,.17)
		for i in 20:
			gates.b(gap.x+w*(i/19.-.5),1.67,gap.z,.074,3.35,.068,TRIM,Model.STEEL)
		gates.b(gap.x,1.52,gap.z,2.,.46,.13,RED)
		gates.label("施工封闭",gap.x,1.52,gap.z+.073,.216,WARM,true)
	gates.flush()
	blockers = gates.root


func _neighbors() -> void:
	for i in 4:
		var loc: Vector3 = [Vector3(-6.65,0,6.44), Vector3(-2.29,0,6.44),Vector3(5.2,0,5.4), Vector3(5.16,1.46,-.77)][i]
		var npc := batch(_owner,["Neighbor_403","Neighbor_Auntie","Neighbor_Patrol","Neighbor_504"][i],loc,180. if i<2 else 0.)
		var tint: String = [STEEL,RED,BLACK,PAPER][i]
		var height := .34 if i==2 else 0.
		for signum: int in [-1,1]:
			npc.b(.132*signum,.36+height*.5,0,.199,.704+height,.225,TRIM)
			npc.b(.132*signum,.067,.045,.22,.13,.343,BLACK)
			npc.post(Vector3(.284*signum,1.261+height,.0),Vector3(.239*signum,.877+height,.248),.164,tint,Model.PLAID)
			npc.b(.239*signum,.877+height,.248,.156,.137,.168,PAPER)
		npc.b(0,1.036+height,0,.5,.75,.31,tint,Model.PLAID)
		if i==2:
			npc.b(0,1.982,.018,.414,.494,.371,BLACK)
			npc.b(.302,1.472,.051,.184,.172,.198,RED)
			npc.b(0,1.45,.304,.881,.243,.033,BOARD)
			npc.label("夜间请勿喧哗",0,1.45,.33,.119,LIME,true)
		else:
			var head := batch(npc.root,"Head",Vector3(0,1.583,0))
			FACES.face(head,"efb58d","653957" if i==1 else TRIM,"elder" if i==3 else ("neighbor" if i==1 else "worker"))
			head.root.scale = Vector3.ONE*.84
			head.flush(false)
			if i==1:
				head.root.get_node("Lids").hide()
			if i==0:
				npc.b(0,.996,.292,.596,.155,.092,BLACK)
				for k in 11:
					npc.b((k-5)*.048,.998,.349,.033,.083,.041,[SAFE,PINK,WARM][k%3],Model.NEON)
		npc.pool(Vector3(0,.012,0),Vector2(.93,.75),BLACK,.62)
		npc.flush()
		target(npc.root,"boss_ally",Vector3(0,.911+height*.5,0),Vector3(.55,1.76+height,.36))
		friends.append(npc.root)
		if i>2:
			continue
		var aura := batch(npc.root,"Signal",Vector3(0,2.08+height,0))
		aura.b(0,0,0,.185,.185,.185,WARM,Model.NEON,0,0,45)
		aura.pool(Vector3.ZERO,Vector2(.88,.88),WARM,.47,true)
		aura.flush(false)
		aides.append(aura.root)
	var meal := batch(_owner,"Dumplings",Vector3(-1.58,0,6.18))
	for x: float in [-.18,.18]:
		for z: float in [-.18,.18]:
			meal.b(x,.21,z,.072,.42,.072,RED)
	meal.b(0,.46,0,.494,.092,.494,RED)
	meal.disk(0,.576,0,.182,.142,PAPER)
	for i in 6:
		meal.b(.141*sin(i),.66,.124*cos(i),.089,.051,.073,WARM,Model.NEON,i*25.)
	meal.label("+ ¥100",0,1.02,0,.166,SAFE,true,180.)
	meal.flush(false)
	bowl = meal.root
	var keys := batch(_owner,"Shortcut")
	keys.b(0,0,0,.762,.056,.264,BLACK)
	for i in 13:
		for j in 4:
			keys.b((i-6)*.055,.043,(j-1.5)*.055,.047,.025,.049,[PINK,SAFE,WARM][(j+i)%3],Model.NEON)
	keys.flush(false)
	_keyboard = keys.root
	_flash = glow(_keyboard,Vector3.UP*.164,PINK,.0,2.77)
	_keyboard.hide()


func roster(team:Array)->void:
	var labels:=["liu","wang","guard","elder"]
	for i:int in friends.size():
		var ally:Node3D=friends[i]
		ally.visible=labels[i] in team
		for child:Node in ally.get_children():
			if child is Area3D:child.collision_layer=8 if ally.visible else 0
	bowl.visible="wang" in team

func _lighting() -> void:
	for position: Vector3 in LAMPS:
		var casing := batch(_owner,"SoundRelay",position)
		casing.b(0,.215,0,.075,.24,.075,TRIM)
		casing.b(0,.066,0,.846,.092,.267,STEEL)
		casing.b(0,.0,0,.78,.055,.215,TILE)
		casing.flush(false)
		var lamp := batch(casing.root,"Lit")
		lamp.b(0,-.02,0,.79,.061,.218,WARM,Model.BULB)
		lamp.pool(Vector3(0,-.055,0),Vector2(2.44,.95),WARM,.36,true)
		lamp.flush(false)
		lamp.root.hide()
		lights.append(lamp.root)
		lamps.append(glow(_owner,position-Vector3.UP*.24,WARM,0.,5.85))
	for point: Vector3 in [Vector3(-5.6,2.4,-5.7),Vector3(5.6,2.4,-5.7),Vector3(-2.6,2.3,6.35),Vector3(7.46,2.51,4.4)]:
		glow(_owner,point,"72B5E8",.77,6.48)


func update(time: float, timers: Array[float], phase: int, cooldowns: Array[float], boss_pos: Vector3) -> void:
	if phase>=2 and is_instance_valid(blockers):
		blockers.queue_free()
		blockers = null
	_cross.visible = phase==3
	var elapsed := 12.-cooldowns[0]
	_keyboard.visible = phase==1 and elapsed<.72
	if _keyboard.visible:
		var t := minf(1.,elapsed/.48)
		_keyboard.position = Vector3(-6.65,1.03,6.12).lerp(boss_pos+Vector3.UP*2.18,t)
		_keyboard.position.y += 2.57*t*(1.-t)
		_keyboard.rotation = Vector3(PI*t*2.75,TAU*t,.174)
		_flash.light_energy = 4.4*maxf(.0,1.-absf(.49-elapsed)*5.)
	for i in friends.size():
		var node := friends[i]
		if node.has_node("Head"):
			var head: Node3D = node.get_node("Head")
			head.rotation.z = .063*sin(time*1.88+i)
			head.rotation.x = -.046*cos(time*2.04-i)
	for i in 3:
		var on := timers[i] > 0.
		lights[i].visible = on
		lamps[i].light_energy = 2.18 if on else 0.
		aides[i].rotation.y = 2.69*time
		aides[i].position.y = 2.08+(.34 if i==2 else 0.)+.114*sin(3.12*time+i)
		aides[i].visible = cooldowns[i]<=0. and (phase==1 if i==0 else (bowl.visible if i==1 else phase==2))
