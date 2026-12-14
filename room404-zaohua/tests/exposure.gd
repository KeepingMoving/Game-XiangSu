extends Node
## Rebuild the contact sheet from the checked-in 3D sets. No editor photos or user saves.
## --path . --resolution 800x480 res://tests/exposure.tscn -- <existing review folder> [publish]
const Apartment:=preload("res://scripts/apartment/room_builder.gd")
const Lens:=preload("res://scripts/ui/peephole.gd")
const OUTPUT:="res://room404/assets/album/"
var room:=Apartment.new()
var cam:=Camera3D.new()
var args:PackedStringArray
var folder:String
var index:=0
var alternate:=0
var errors:=0

func capture(source:Viewport)->void:
	for i:int in 3:await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var photo:=source.get_texture().get_image()
	if photo.is_empty():
		errors+=1
		return
	photo.convert(Image.FORMAT_RGB8)
	photo.resize(440,264,Image.INTERPOLATE_LANCZOS)
	if photo.save_png(folder.path_join("extra%02d.png"%alternate if alternate else "evidence%02d.png"%index))!=OK: errors+=1
	var file:="visitor%02d.webp"%alternate if alternate else "case%02d.webp"%index
	if "publish" in args:
		if photo.save_webp(OUTPUT+file,true,.91)!=OK: errors+=1
	if not alternate:index+=1

func set_photo(at:Vector3,to:Vector3,angle:float,state:Dictionary={})->void:
	var s:Dictionary={"night":4,"circuits":{"light":true,"tv":true,"altar":true},"meter":1864,"low":false,
		"bricks":["brick1","brick2","brick3"],"panel":"play","mood":"cozy","ghosts":{},
		"notice":"NTC_FAKE_01","notice_text":"今晚停电检修。","anomaly":"","broken":[]}
	s.merge(state,true)
	cam.position=at
	cam.fov=angle
	cam.look_at(to)
	for k:int in 18:room.present(s,.08)
	await capture(get_viewport())

func cast_photo(id:int,at:Vector3,to:Vector3,angle:float)->void:
	var lens:=Lens.new()
	add_child(lens)
	lens.setup(id,true,false)
	lens._stage.size=Vector2i(800,480)
	lens.update_frame(.25,false,0.)
	lens._cam.position=at
	lens._cam.look_at(to)
	lens._cam.fov=angle
	await capture(lens._stage)
	lens.queue_free()
	await get_tree().process_frame

func _ready()->void:
	args=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		get_tree().quit(2)
		return
	folder=args[0]
	if "publish" in args:DirAccess.make_dir_recursive_absolute(OUTPUT)
	add_child(room)
	add_child(cam)
	cam.current=true
	cam.near=.02
	await get_tree().process_frame
	await set_photo(Vector3(-1.46,.76,.91),Vector3(-.94,.24,-.06),38.)
	await set_photo(Vector3(.46,1.43,-1.02),Vector3(.24,1.58,-3.28),50.,{"ghosts":{"tv":"real"},"mood":"eerie"})
	await set_photo(Vector3(-.54,1.04,-1.92),Vector3(.18,1.09,-2.95),36.,{"ghosts":{"tv":"real"}})
	await set_photo(Vector3(1.91,1.54,-2.26),Vector3(3.17,1.38,-3.23),53.)
	await set_photo(Vector3(2.62,1.24,-2.48),Vector3(3.23,1.44,-3.30),47.,{"altar_level":2,"mood":"eerie"})
	await set_photo(Vector3(2.17,1.42,-.68),Vector3(3.79,1.31,-.43),43.,{"ghosts":{"mirror":"real"}})
	await set_photo(Vector3(2.47,1.33,-.16),Vector3(3.73,1.39,-.36),39.,{"ghosts":{"mirror":"fake"},"mood":"eerie"})
	await set_photo(Vector3(-1.22,.91,.12),Vector3(-1.96,.18,-.45),40.,{"ghosts":{"bed":"real"}})
	await set_photo(Vector3(-.87,.77,-.58),Vector3(-1.98,.47,-.4),50.,{"ghosts":{"bed":"fake"}})
	await set_photo(Vector3(-1.10,.135,-.89),Vector3(-2.13,.23,-.43),37.,{"ghosts":{"bed":"real"},"mood":"eerie"})
	await set_photo(Vector3(-.36,1.08,2.24),Vector3(.04,.063,3.26),46.,{"trash":"ads"})
	await set_photo(Vector3(-1.65,.21,.56),Vector3(-.90,.27,-.065),42.,{"anomaly":"stool","mood":"eerie"})
	await cast_photo(4,Vector3(-.23,1.61,1.36),Vector3(-.18,1.45,0),48.)
	await set_photo(Vector3(2.86,1.6,2.57),Vector3(3.85,1.47,2.31),47.,{"mood":"overload"})
	await cast_photo(5,Vector3(.56,1.56,1.28),Vector3(0,1.56,0),43.)
	await cast_photo(2,Vector3(-.36,1.31,1.25),Vector3(-.06,1.42,0),44.)
	await cast_photo(6,Vector3(.41,1.42,1.39),Vector3(0,1.78,0),60.)
	await set_photo(Vector3(-.29,1.74,.86),Vector3(.048,1.95,3.18),53.,{"panel":"intro","intro_shot":"landlady","intro_t":.45})
	for id:int in [1,3,7,8]:
		alternate=id
		await cast_photo(id,Vector3(.358,1.82 if id==3 else 1.573,1.504),Vector3(.0,1.799 if id==3 else 1.316,.14),52.)
	print("CONTACT SHEET • ",index," + 4 variants / errors=",errors)
	get_tree().quit(0 if errors==0 and index==18 else 1)
