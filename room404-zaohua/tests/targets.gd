extends Node
## Walkable viewing positions, shared by both input schemes.
const STATIONS:={
	"thermos":Vector3(-.351,0,1.51),"packet":Vector3(1.11,0,-1.29),"table":Vector3(.217,0,1.72),"desk":Vector3(2.27,0,1.33),
	"offering":Vector3(-.71,0,1.634),"pillow":Vector3(-1.679,0,-1.01),"radio":Vector3(-1.72,0,-1.94),"tv":Vector3(.097,0,-1.76),
	"cabinet":Vector3(.928,0,-1.624),"strip":Vector3(-1.05,0,-1.463),"window":Vector3(-1.856,0,-.214),"bed":Vector3(-1.714,0,-.227),
	"coat":Vector3(-1.57,0,2.864),"wardrobe":Vector3(-1.47,0,2.34),"altar":Vector3(2.25,0,-2.186),"altar_drawer":Vector3(2.286,0,-2.218),
	"mirror":Vector3(2.11,0,-.31),"door":Vector3(.237,0,2.056),"phone":Vector3(1.818,0,2.207),"breaker":Vector3(2.31,0,2.25),
	"bin":Vector3(-1.69,0,2.08),"notice":Vector3(-1.64,0,2.2),"mop":Vector3(2.577,0,2.154),"vent":Vector3(2.27,0,.956),
	"brick1":Vector3(-1.844,0,1.33),"brick2":Vector3(1.63,0,-2.08),"brick3":Vector3(2.01,0,-2.17),
	"T02":Vector3(-1.748,0,2.388),"T03":Vector3(.236,0,-1.759),"T04":Vector3(.17,0,-2.053),"T08":Vector3(0,0,2.123)
}
const Main:=preload("res://scenes/MainMenu.tscn")
var game:Node
var count:=0
var errors:=0

func settle()->void:
	for j:int in 3: await get_tree().physics_frame

func _ready()->void:
	RuleNotebook.save_path=""
	GlobalState.initialize()
	game=Main.instantiate()
	add_child(game)
	await settle()
	for mobile:bool in [false,true]:
		game._settings("mobile",mobile)
		GlobalState.new_run()
		GlobalState.begin_night(4)
		GlobalState.s.offering=true
		PowerGridManager.toggle("light")
		await settle()
		for tag:String in STATIONS:
			await aim(tag,STATIONS[tag])
		await _picture_glass()
		for i:int in 3:
			GlobalState.s.stain=true
			GlobalState.s.dirt=i
			await settle()
			await aim("stain",[Vector3(-1.435,0,.09),Vector3(2.072,0,1.507),Vector3(-.766,0,-1.115)][i])
	print("REAL RAYS · ",count," checks · ",errors," failures")
	get_tree().quit(int(errors>0))

func _picture_glass()->void:
	var player:Node=game.player
	var state:Dictionary=GlobalState.s
	if not PowerGridManager.circuits.tv:PowerGridManager.toggle("tv")
	GlobalState.director.waves.clear()
	GlobalState.director.elapsed=1080.
	state.channel=4
	player.position=Vector3(.136,.018,-.92)
	player.velocity=Vector3.ZERO
	await settle()
	# These are physical sight lines, independent of interaction aim assist.
	for test:Array in [
		["cabinet",Vector3(.15,.35,-3.19),false],
		["bezel",Vector3(.633,1.32,-3.19),false],
		["wall",Vector3(.136,1.86,-3.55),false],
		["CRT",Vector3(.136,1.205,-3.19),true],
		["wall after CRT",Vector3(.136,1.86,-3.55),false]]:
		var delta:Vector3=test[1]-player.camera.global_position
		player.yaw=atan2(-delta.x,-delta.z)
		player.pitch=asin(delta.normalized().y)
		player.look(Vector2.ZERO,1.)
		await settle()
		count+=1
		if (state.snow_exposure>.0)!=test[2]:
			print("MISS screen on ",test[0]," time=",state.snow_exposure," hit=",game.aim)
			errors+=1
	state.channel=1

func aim(tag:String,at:Vector3)->void:
	count+=1
	if not game.room.targets.has(tag):
		print("UNAVAILABLE ",tag)
		errors+=1
		return
	var spot:Vector3=game.room.targets[tag]
	var player:Node=game.player
	player.position=at+Vector3.UP*.018
	player.velocity=Vector3.ZERO
	await settle()
	var diff:Vector3=spot-player.camera.global_position
	player.yaw=atan2(-diff.x,-diff.z)
	player.pitch=asin(diff.normalized().y)
	player.look(Vector2.ZERO,1.)
	await settle()
	var hit:Dictionary=game.aim
	var key:="fire" if tag.begins_with("brick") else "use"
	if hit[key]!=tag or (not tag.begins_with("brick") and not tag.begins_with("T") and hit.item!=tag):
		errors+=1
		print("MISS ",tag," ",at," => ",spot," saw ",hit," mobile=",DeviceAdapter.is_mobile)
