extends Node
## Shape the real lines using the bundled CJK fonts. Check high pressure answer swaps,
## both visitor states, evidence variations, and touch insets without saving a game.
const HUD:=preload("res://scripts/ui/hud.gd")
const Type:=preload("res://scripts/ui/camera_type.gd")
var hud:=HUD.new()
var checks:=0
var failures:=0
var gs:Node
var s:Dictionary:
	get:return gs.s

func check(ok:bool,context:String)->void:
	checks+=1
	if ok:return
	failures+=1
	if failures<10:push_error(context)

func measure(l:Label,expected:String,max_h:float)->void:
	var px:=l.get_theme_font_size("font_size")
	var f:Font=l.get_theme_font("font")
	var rows:=l.text.split("\n")
	var height:=f.get_height(px)*rows.size()+l.get_theme_constant("line_spacing")*(rows.size()-1)
	check(l.text.replace("\n","")==expected.replace("\n",""),"missing text "+expected)
	check(px>=27 and height<=max_h+1.,"font %d needs %.1f > %.1f for %s"%[px,height,max_h,l.text])
	for row:String in rows:
		var actual:=f.get_string_size(row,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		check(actual<=l.size.x+1.,"%.1f exceeds %.1f: %s"%[actual,l.size.x,row])
		check(row.is_empty() or not row[0] in "，。？！、」", "hanging punctuation in "+expected)

func show()->void:
	gs.sync()
	s.safe_margins=Vector4(52.,9.,66.,13.) if s.mobile else Vector4.ZERO
	hud.present(s,.016)

func _ready()->void:
	gs=GlobalState
	gs.initialize()
	for shot:Array in gs.SHOTS:
		var key:String=shot[0]
		if key.is_empty(): continue
		var actor:String=gs.lines[key][0]
		var clip:AudioStreamWAV=load("res://room404/audio/voices/%s-%s.wav"%[actor,key])
		check(shot[1]>=clip.get_length()+.12,"tape cut short: "+key)
	RuleNotebook.save_path=""
	RuleNotebook.checkpoint={}
	add_child(hud)
	await get_tree().process_frame
	for extent:Vector2 in [Vector2(1920,1080),Vector2(844,390),Vector2(1024,768)]:
		var touch:=extent.x<1500.
		DeviceAdapter.select(touch)
		RuleNotebook.options.mobile=touch
		hud.size=extent
		for id:int in range(1,9):
			for fake:bool in [false,true]:
				for variant:int in [0,1,2]:
					gs.new_run()
					gs.begin_night(5)
					PowerGridManager.toggle("altar")
					PowerGridManager.toggle("tv")
					s.weather=["雨夜","大风","无风无雨"][variant]
					gs.knock({"id":id,"fake":fake,"variant":variant})
					gs.open_door()
					show()
					var panel:RefCounted=hud._interview
					var bounds:=Rect2(Vector2.ZERO,hud._stage.size)
					check(not panel.voice.get_global_rect().intersects(panel.picks[0].get_global_rect()),"voice intersects choices")
					check(bounds.size.x>=1919. and bounds.size.y>=1079.,"inset resolution")
					measure(panel.speaker,s.visitor.name,66.)
					measure(panel.reply,s.visitor.opening,128.)
					var base:Vector2=panel.reply.get_meta("rest_position")
					for i:int in [0,1,2,0]:
						gs.action("ask_"+str(i))
						show()
						measure(panel.reply,s.visitor.replies[i],128.)
						measure(panel._context,"我问  "+s.visitor.questions[i],66.)
						check(panel.reply.get_meta("rest_position")==base,"rapid questions accumulate an offset")
					for page:String in ["respond","questioning"]:
						gs.action(page)
						show()
						for row:Button in panel.picks:
							var px:int=row._body_px
							check(px==panel.picks[0]._body_px and px>=27,"Different option font on "+page+" "+str(extent))
							check(Type.SERIF.get_string_size(row.words,0,-1,px).x<=row.size.x-64.,"Option overflow "+row.words)
							check(not row.exposed and not row._mist and not "禁忌" in row.accessibility_name,"Spoiler on "+page)
					gs.action("monitor")
					show()
					if s.monitor:
						hud._choose("zoom")
						show()
						check(panel.eye.enlarged,"zoom")
						check(not panel.eye._pic.get_global_rect().intersects(panel.voice.get_global_rect()),"ankles hidden by caption")
						hud._choose("zoom")
					await get_tree().process_frame
		gs.new_run()
		for val:Array in gs.lines.values():
			gs.say(val[1],val[0])
			show()
			measure(hud._field._reply,val[1],111.)
		for v:Dictionary in RuleNotebook.visitors:
			var text:="借到了。楼顶五〇四有啥事喊我，睡前只留香炉通电。"
			gs.say(text,v.name)
			show()
			measure(hud._field._name,v.name,64.)
			measure(hud._field._reply,text,111.)
			if touch:
				for key:String in ["use","fire_down","jump"]:
					var b:Control=hud._field.buttons[key]
					check(not hud._field._speaker.get_global_rect().intersects(b.get_global_rect()),"touch caption intercepts "+key)
	print("CAPTION PROOF • ",checks," assertions • failures=",failures)
	get_tree().quit(1 if failures else 0)
