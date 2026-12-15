extends Node
## Launch Story as the actual root. A child can redirect both save paths before
## Story._ready, then watch the very first draw without bypassing its input path.
var stage
var mobile:=false
var output:=""
var count:=0
var failures:=0
var strike_count:=0
var tap:=preload("res://tests/audio/mix_tap.gd").new()

func on_effect(key:String,_scope:String,route:String,_emitter:Node)->void:
	if key=="lamp_wake":
		strike_count+=1
		tap.mark("lamp",{"bus":route})


func check(ok:bool,reason:String)->void:
	count+=1
	if not ok:
		failures+=1
		push_error("Boot: "+reason)

func _ready()->void:
	stage=get_parent()
	var args:=OS.get_cmdline_user_args()
	if args.size()>0:
		output=args[0]
		DirAccess.make_dir_recursive_absolute(output)
	mobile=args.has("mobile")
	var use_touch:=mobile and not args.has("hybrid")
	DeviceAdapter.select(use_touch)
	RuleNotebook.options.sound=0. if args.has("mute") else .82
	RuleNotebook.options.mobile=use_touch
	stage.ledger.path="user://boot_%d.json"%Time.get_ticks_usec()
	RuleNotebook.save_path=stage.ledger.path+".classic"
	_exercise.call_deferred()

func _pointer(down:bool)->void:
	var point:Vector2=stage.ui.hits.gallery.get_center()*stage.ui.u
	if mobile:
		var touch:=InputEventScreenTouch.new()
		touch.index=2
		touch.position=point
		touch.pressed=down
		get_viewport().push_input(touch,true)
	else:
		var button:=InputEventMouseButton.new()
		button.button_index=MOUSE_BUTTON_LEFT
		button.position=point
		button.pressed=down
		get_viewport().push_input(button,true)

func _enter(down:bool)->void:
	var key:=InputEventKey.new()
	key.pressed=down
	key.keycode=KEY_ENTER
	get_viewport().push_input(key,true)

func _shot(label:String)->float:
	var image:=get_viewport().get_texture().get_image()
	if output:check(image.save_png(output+"/"+label+".png")==OK,"write "+label)
	# Compare the center of the sign across renders, independent of resolution.
	var crop:=image.get_region(Rect2i(image.get_size()*3/8,image.get_size()/4))
	crop.resize(1,1,Image.INTERPOLATE_LANCZOS)
	return crop.get_pixel(0,0).get_luminance()

func _exercise()->void:
	var tree:=get_tree()
	reparent(tree.root)
	var args:=OS.get_cmdline_user_args()
	var skip:=args.has("skip") or args.has("key") or (mobile and not args.has("auto"))
	var capture:=args.has("record") and output!=""
	AudioManager.effect_started.connect(on_effect)
	if capture:
		check(AudioServer.get_driver_name()!="Dummy","record on a live output device")
		tap.start(output,["Master","404Output","404World","404Foley","404Device","Room404Background"])
	var original:=get_window().size
	var options:Dictionary=RuleNotebook.options.duplicate(true)
	check(tree.current_scene==stage,"test did not reach the root scene")
	stage.command("gallery")
	check(not stage.story.s.page,"menu accepted a command before its first frame")
	_enter(true)
	_enter(false)
	check(stage.story.s.mode=="menu","early key started a lease")
	await RenderingServer.frame_post_draw
	var dim:=_shot("00-cold")
	var lit:=dim
	for n:int in range(1,151):
		await RenderingServer.frame_post_draw
		if capture:tap.drain()
		if not skip and args.has("rotate"):
			if n==24:get_window().size=Vector2i(390,844)
			if n==48:get_window().size=original
		if n==3 and skip:
			check(stage.ui.hits.has("gallery"),"menu must be laid out for skip")
			if args.has("key"):_enter(true)
			elif stage.ui.hits.has("gallery"):_pointer(true)
		if n==12 and skip:
			if args.has("key"):_enter(false)
			elif stage.ui.hits.has("gallery"):_pointer(false)
		if n in [8,21,36,52,71,86] and not skip:
			lit=maxf(lit,_shot("%02d-lamp"%n))
		if n==20 and skip:check(stage._configured,"skip did not hand over to menu")
		if n>=20 and stage._configured:break
	if not skip:check(lit-dim>.055,"the cold plate never lit up")
	if capture:check(tap.stop()==0,"lost opening audio frames")
	check(strike_count==(0 if skip or args.has("mute") else 1),"exactly one bulb strike on automatic opening")
	check(stage._configured,"menu remained blocked after automatic handoff")
	check(stage.story.s.mode=="menu" and not stage.story.s.page,"input leaked through the boot layer")
	check(stage.story.s.elapsed==0. and stage.story.checkpoint.is_empty(),"lease advanced during launch")
	check(not FileAccess.file_exists(stage.ledger.path) and not FileAccess.file_exists(RuleNotebook.save_path),"launch wrote a save")
	check(options==RuleNotebook.options,"the boot gesture altered settings")
	await RenderingServer.frame_post_draw
	_shot("menu")
	var brand:=""
	for label:Label in stage.find_children("*","Label",true,false):
		if label.is_visible_in_tree() and label.text in ["凶宅","守则","合租守则"]:
			brand+=label.text
	check(brand=="凶宅守则" and brand==ProjectSettings.get_setting("application/config/name"),"visible menu title differs from project name")
	check(stage.ui.hits.has("gallery"),"original menu controls missing")
	check("classic" not in stage.ui.hits and "quit" not in stage.ui.hits,"retired links remained clickable")
	# A deliberate tap on a hybrid screen may now persist its input preference.
	RuleNotebook.save_path=""
	if stage.ui.hits.has("gallery"):
		_pointer(true)
		await tree.process_frame
		_pointer(false)
		await tree.process_frame
		check(stage.story.s.page=="dossier","first deliberate press did not reach the menu")
		if mobile:check(stage.story.s.mobile,"first intentional touch did not enable touch controls")
	await preload("res://tests/scene_teardown.gd").release(stage)
	print("STORY BOOT ",count," failures=",failures)
	tree.quit(1 if failures else 0)
