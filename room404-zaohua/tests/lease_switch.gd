extends Node
## Exercise change_scene_to_file itself. This driver stays outside the switched scene.
var count:=0
var errors:=0

func check(valid:bool,what:String)->void:
	count+=1
	if not valid:
		errors+=1
		push_error("Lease switch: "+what)

func _ready()->void:
	call_deferred("_test")

func _test()->void:
	var tree:=get_tree()
	var original:Dictionary=RuleNotebook.checkpoint.duplicate(true)
	RuleNotebook.save_path=""
	var base:int=AudioManager.speech.library.files.size()
	var launch:String=ProjectSettings.get_setting("application/run/main_scene")
	var stage=load(launch).instantiate()
	tree.root.add_child(stage)
	tree.current_scene=stage
	await tree.process_frame
	var voices:int=stage.story.sheet.voices.size()
	var bus_count:=AudioServer.bus_count
	var transferred:int=AudioManager.speech.library.files.size()
	check(voices>=270 and transferred==base+voices,"added cues")
	var n:int=0
	for i:int in 3:
		check(stage.story.s.mode=="menu","carbon menu")
		check(AudioManager.speech.library.files.size()==transferred,"reinstalled library")
		var old:WeakRef=weakref(stage)
		# Compatibility is checked by loading the retained scene directly. The
		# player-facing entry cannot start the old lease or close the window.
		stage.command("classic")
		await tree.process_frame
		check(tree.current_scene==stage and stage.is_inside_tree() and not stage.story.s.page,"retired action was dispatched")
		stage.command("quit")
		await tree.process_frame
		check(tree.current_scene==stage and stage.story.s.mode=="menu","retired quit was dispatched")
		check(tree.change_scene_to_file("res://scenes/MainMenu.tscn")==OK,"load retained lease for compatibility")
		await tree.scene_changed
		await tree.process_frame
		stage=tree.current_scene
		check(old.get_ref()==null,"released carbon scene")
		check(stage.scene_file_path=="res://scenes/MainMenu.tscn" and GlobalState.s.panel=="menu","classic menu")
		check(AudioManager.speech.library.files.size()==base,"unmounted carbon cues")
		check(RuleNotebook.checkpoint==original,"classic profile unchanged")
		old=weakref(stage)
		stage.command("story_menu")
		await tree.scene_changed
		await tree.process_frame
		await tree.process_frame
		stage=tree.current_scene
		check(stage.scene_file_path==launch and "story" in stage,"returned to official scene")
		check(old.get_ref()==null,"released old scene")
		check(AudioServer.bus_count==bus_count,"mixer buses")
		check(RuleNotebook.checkpoint==original,"switch preserves old profile")
		if i>0:check(tree.get_node_count()==n,"no orphaned recurring nodes")
		n=tree.get_node_count()
	tree.current_scene=self
	await preload("res://tests/scene_teardown.gd").release(stage)
	check(AudioManager.speech.library.files.size()==base,"removed temporary cue map")
	print("LEASE SWITCH ",count," failures=",errors)
	tree.quit(1 if errors else 0)
