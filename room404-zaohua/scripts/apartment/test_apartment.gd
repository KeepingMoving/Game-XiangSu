extends SceneTree
## Run headless for regression; optionally pass -- <existing capture folder>
## on a graphical build to save the same checks as visual checkpoints.
const Room := preload("res://scripts/apartment/room_builder.gd")
var room: Room
var cam: Camera3D
var ok: bool = true
var files: String
var s: Dictionary = {"night":4,"circuits":{"light":true,"tv":true,"altar":false},"meter":10227,"low":false,
	"bricks":["brick1","brick2","brick3"],"panel":"menu","mood":"cozy","ghosts":{"tv":"real"},
	"notice":"NTC_FAKE_01","notice_text":"【物业通知】请大家在交房时打开电闸！","anomaly":"", "broken":[]}


func _initialize() -> void:
	call_deferred("run")


func check(condition: bool, detail: String) -> void:
	if not condition:
		printerr("FAILED ",detail)
		ok=false


func ray(a: Vector3, b: Vector3, mask: int) -> String:
	var hit: Dictionary = room.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,mask))
	return hit.collider.get_meta("tag","untagged") if hit else ""


func shot(tag: String, at: Vector3, target: Vector3, box: bool = false) -> void:
	room.present(s,.5)
	await physics_frame
	if files.is_empty() or DisplayServer.get_name()=="headless":
		return
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL if box else Camera3D.PROJECTION_PERSPECTIVE
	cam.size = 12.1
	cam.position = at
	cam.look_at(target)
	for i: int in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(files.path_join(tag+".png"))==OK,"capture "+tag)


func run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size()>0:
		files = args[0]
	room = Room.new()
	root.add_child(room)
	cam = Camera3D.new()
	root.add_child(cam)
	cam.fov = 70
	cam.current = true
	await shot("menu",Vector3(11,13,11),Vector3(0,1,0),true)
	check(room._parts.visitor.visible and not room._parts.south.visible,"cutaway for menu")
	s.panel = "intro"
	s.intro_shot = "landlady"
	s.intro_t = .6
	await shot("lease",Vector3(.052,1.61,.3),Vector3(0,1.67,3.2))
	check(room._parts.boss.visible,"intro actor presentation")
	s.intro_shot = "breaker"
	await shot("lesson",Vector3(2.4,1.6,2.31),Vector3(3.8,1.51,2.3))
	check(room._parts.lesson.visible and room._lights.bulb.light_energy==0. and s.circuits.light,"isolated lesson")
	s.intro_shot = "ads"
	await shot("ads",Vector3(.16,1.46,1.03),Vector3(0,.35,3.24))
	check(room._parts.flyer.visible and not s.has("trash"),"demo papers only")
	s.intro_t = .87
	await shot("burst",Vector3(.16,1.46,1.03),Vector3(0,.35,3.24))
	check(room._parts.paper0.visible and not room._parts.flyer.visible,"cleanup burst")
	s.panel = "play"
	s.ghosts = {}
	await shot("cozy",Vector3(0,1.6,2.2),Vector3(0,1.35,-2))
	check(room._lights.size()==4 and room._lights.altar.light_energy==0.,"four lamps, altar off")
	check(room._parts.mirror.visible and not room._parts.boss.visible,"normal layout")
	check(not room.targets.has("T02") and not room.targets.has("brick1"),"daylight suppresses clues")
	check(ray(Vector3(0,1.6,2.2),Vector3(0,1.56,6),1)=="door","door sealed")
	check(ray(Vector3(2,1.48,2.34),Vector3(4.2,1.55,2.32),4)=="breaker","separate breaker layer")
	check(ray(Vector3(0,1.3,0),Vector3(.2,1.22,-3.55),8)=="tv","tv ray")
	check(ray(Vector3(-3.,1.4,1.33),Vector3(-5.,1.4,1.33),1)=="wall","west intact")
	check(ray(Vector3(0,1.6,2.2),Vector3(0,1.56,6),4)=="door","door usage")
	await shot("door",Vector3(1,1.58,1.0),Vector3(-.9,1.4,3.9))
	await shot("meter",Vector3(2.4,1.6,2.31),Vector3(3.8,1.51,2.3))
	s.ghosts = {"tv":"real","mirror":"fake","bed":"fake"}
	s.trash = "qr"
	s.altar_level = 1
	s.anomaly = "stool"
	s.mood = "eerie"
	await shot("eerie",Vector3(-.1,1.63,1.44),Vector3(.15,1.33,-3.44))
	await shot("mirror",Vector3(2,1.6,-.1),Vector3(3.9,1.3,-.4))
	await shot("bed",Vector3(-1.35,1.54,-.58),Vector3(-2.24,.43,-.4))
	check(room._parts.fifth.visible and room._parts.demon.visible and room._parts.bill.visible,"concurrent evidence")
	check(room._parts.vip.visible and room._parts.vip.get_node("Billboard").visible,"VIP revealed")
	check(room._parts.frugal.visible and not room._parts.general.visible,"red eyes form")
	s.mood = "blackout"
	s.circuits.light = false
	s.circuits.altar = true
	s.ghosts = {}
	s.anomaly = "white"
	await shot("blackout",Vector3(0,1.6,2.2),Vector3(0,1.35,-2))
	await shot("close",Vector3(.83,1.60,-1.55),Vector3(2.06,.97,-3.91))
	await shot("notice",Vector3(-1.76,1.61,1.6),Vector3(-1.94,1.69,3.84))
	check(room._parts.fake.visible and not room._parts.real.visible,"fake stamp")
	s.notice = "NTC_REAL_02"
	s.notice_text = "【消防拉闸演练】今晚04:00实行零负荷检测！就寝前必须将墙上三路电闸【全部拉下彻底断电】！"
	await shot("seal",Vector3(-1.76,1.61,1.6),Vector3(-1.94,1.69,3.84))
	check(room._parts.real.visible and not room._parts.fake.visible,"genuine stamp")
	check(room._notice.text.contains("断电"),"nested notice text")
	check(room._parts.white.visible and not room._rods[0].visible,"four white sticks")
	check(room._lights.bulb.light_energy==0. and room._lights.tv.light_energy>0.,"independent circuits")
	await shot("wardrobe",Vector3(-1.,1.56,2.3),Vector3(-3.3,1.41,2.38))
	for tag: String in ["T02","T03","T04","T08","brick1","brick2","brick3"]:
		check(room.targets.has(tag),"available "+tag)
		var pos: Vector3 = room.targets[tag]
		var from: Vector3 = Vector3(.0,1.6,1.9)
		if tag=="T02":
			from = Vector3(-1.,1.55,2.4)
		if tag=="brick1":
			check(room.targets[tag].z>0.,"the first cache is at the foot of the bed")
			from = Vector3(-2.1,1.55,1.38)
		if tag in ["brick2","brick3"]:
			from = Vector3(1.6,1.55,-1.21)
		var mask: int = (1|4) if tag.begins_with("T") else (1|8)
		var found: String = ray(from,pos+(pos-from).normalized()*.06,mask)
		check(found==tag,tag+" occluded by "+found)
	s.mood = "overload"
	s.circuits.light = true
	s.ghosts = {"mirror":"real","bed":"real"}
	s.trash = "pink"
	s.altar_level = 2
	s.anomaly = "wire"
	await shot("overload",Vector3(0,1.6,2.2),Vector3(0,1.35,-2))
	check(room._parts.missing.visible and room._parts.mosaic.visible,"wire and corrupted altar")
	s.mood = "gold"
	s.circuits.tv = false
	s.altar_level = 0
	s.incense = 3
	s.trash = "ads"
	await shot("gold",Vector3(.43,1.61,-.29),Vector3(2.97,1.32,-3.22))
	check(room._parts.gold.visible and is_equal_approx(room._lights.altar.light_energy,5.),"gold")
	s.ghosts = {}
	s.broken = ["mirror","stool","table","brick1","brick2","brick3"]
	s.mood = "blackout"
	s.circuits.light = false
	s.circuits.altar = false
	await shot("dark",Vector3(.0,1.64,1.9),Vector3(0,1.4,-2.3))
	for tag: String in s.broken:
		check(not room.targets.has(tag),"remove target "+tag)
	check(room._lights.tv.light_energy==0. and room._lights.altar.light_energy==0. and room._lights.bulb.light_energy==0.,"blackout")
	s.night = 7
	s.broken = []
	s.trash = ""
	s.anomaly = ""
	s.phase = 1
	s.panel = "boss"
	await shot("boss",Vector3(.0,1.62,0),Vector3(0,1.6,3.9))
	check(ray(Vector3(0,1.6,2.2),Vector3(0,1.56,6),1)=="","door breach")
	check(ray(Vector3(-2.,1.4,1.33),Vector3(-5.,1.4,1.33),1)=="wall","west still intact in phase one")
	s.phase = 2
	s.circuits.light = true
	s.mood = "cozy"
	s.low = true
	await shot("west",Vector3(.0,1.62,1.),Vector3(-4,1.6,.8))
	check(ray(Vector3(-2.,1.4,1.33),Vector3(-5.,1.4,1.33),1)=="","west breach")
	s.phase = 3
	s.panel = "win"
	s.mood = "morning"
	await shot("win",Vector3(11,13,11),Vector3(0,1,0),true)
	check(room._parts.tenant.visible and room._parts.cash.visible,"win family portrait")
	s.panel = "play"
	s.night = 1
	s.phase = 0
	s.mood = "cozy"
	s.circuits = {"light":true,"tv":false,"altar":true}
	await shot("restart",Vector3(.1,1.61,2.1),Vector3(0,1.3,-2.4))
	check(ray(Vector3(-3.,1.4,1.33),Vector3(-5.,1.4,1.33),1)=="wall","west reset")
	check(ray(Vector3(0,1.6,2.2),Vector3(0,1.56,6),1)=="door","south reset")
	print("Room404 apartment end. Success = ", ok)
	quit(0 if ok else 1)
