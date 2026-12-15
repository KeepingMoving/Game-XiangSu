extends Node
## Exercise every ledger record through the real HUD. The sizes are intentional:
## 4:3 tablet, compact phone, wide phone with inset, desktop, and ultrawide.
const HUD:=preload("res://scripts/ui/hud.gd")
const SIZES:=[Vector2(1024,768),Vector2(640,360),Vector2(844,390),Vector2(1920,1080),Vector2(2560,1080)]
var hud:=HUD.new()
var errors:=0
var checks:=0
var s:Dictionary:
	get:return GlobalState.s

func check(ok:bool,context:String)->void:
	checks+=1
	if ok:return
	errors+=1
	if errors<=12:push_error("%s %s %s — "%[hud.size,s.panel,s.ending_id]+context)

func _ready()->void:
	RuleNotebook.save_path=""
	GlobalState.initialize()
	add_child(hud)
	await get_tree().process_frame
	for extent:Vector2 in SIZES:
		DeviceAdapter.select(extent.x<1500.)
		hud.size=extent
		for key:String in EndingDatabase.ENDINGS:
			GlobalState.new_run()
			GlobalState.trigger_ending(key,"03:14")
			_review()
			await get_tree().process_frame
		for idx:int in RuleNotebook.endings.size():
			GlobalState.new_run()
			s.receipt=idx
			s.panel="fail"
			_review()
			await get_tree().process_frame
		for number:int in range(1,7):
			GlobalState.new_run()
			s.end_no=number
			s.panel="fail" if number==5 else "win"
			s.betrayal=number==5
			s.receipt=17
			_review()
			await get_tree().process_frame
	print("CCTV TYPE • ",checks," checks • failures=",errors)
	get_tree().quit(int(errors>0))

func _review()->void:
	hud.capture_frame("play")
	if hud.size.x==844.:s.safe_margins=Vector4(39,9,27,15)
	hud.present(s,0.)
	var file:Control=hud._ending
	check(file!=null,"Missing integration")
	if not file:return
	var frame:Control=file.get_node("%CameraFrame")
	var title:Label=file.get_node("%Title")
	var seal:Control=file.get_node("%SealStamp")
	var narrative:Label=file.get_node("%Epitaph")
	var line:Control=file.get_node("%RecordLine")
	var achievement:Label=file.get_node("%Achievement")
	var actions:Control=file.get_node("%Actions")
	var trial:Button=file.get_node("%retry")
	file.seek(.345)
	check(frame.modulate.a==.0 and title.modulate.a==.0 and trial.disabled and not actions.visible,"Early reveal")
	file.seek(.47)
	check(frame.modulate.a>.0 and frame.modulate.a<1. and not seal.visible and title.modulate.a==0.,"Feed timing")
	file.seek(.76)
	check(is_equal_approx(frame.modulate.a,1.) and title.modulate.a>0. and not seal.visible,"Caption timing")
	file.seek(.90)
	check(seal.visible and is_equal_approx(seal.scale.x,1.6) and trial.disabled,"Stamp release")
	file.seek(1.02)
	check(seal.scale.x>1. and seal.scale.x<1.6 and not actions.visible,"Stamp movement")
	file.seek(1.3)
	check(is_equal_approx(seal.scale.x,1.) and not trial.disabled and actions.visible,"No input after stamp")
	var bounds:=Rect2(Vector2.ZERO,hud.size)
	for n:Control in [title,seal,frame,file.get_node("%NightTag"),file.get_node("%Timestamp"),narrative,line,achievement,actions,trial,file.get_node("%home"),file.get_node("%BreachRule")]:
		check(bounds.grow(1).encloses(n.get_global_rect()),"Overflow "+str(n.name))
		if n is Label:
			check(n.get_line_count()==n.get_visible_line_count(),"Clipped "+str(n.name))
			if n.autowrap_mode==TextServer.AUTOWRAP_OFF:
				var width:float=n.get_theme_font("font").get_string_size(n.text,0,-1,n.get_theme_font_size("font_size")).x
				check(width<=n.size.x+1,"Narrow "+str(n.name))
	check(not title.get_global_rect().intersects(seal.get_global_rect()),"Seal covers title")
	check(frame.get_global_rect().end.x<title.get_global_rect().position.x,"Title overlaps camera")
	check(narrative.get_global_rect().end.y<=line.get_global_rect().position.y,"Overlapping paragraph")
	check(achievement.get_global_rect().end.y<=actions.get_global_rect().position.y,"Footer overprint")
	check(not "押\n金" in narrative.text and not "合\n租" in narrative.text,"Split noun")
	if s.ending_id=="ending_true_checkout":
		check(not "押\n金" in narrative.text and "三百元押金" in narrative.text and narrative.text.contains("\n"),"Do not orphan the last character of 押金")
