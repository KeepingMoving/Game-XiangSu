extends "res://scripts/story/lettering.gd"
const Alley:=preload("res://room404/assets/story/alley.png")
const Memories:=preload("res://room404/assets/story/epilogue.png")
const B:=preload("res://scripts/story/almanac.gd")

## The active surface sits behind urgent text and the interruption flash.
var options_open:=false
var controls_open:=false

func register_page()->bool:
	if surfaces.root:
		surfaces.register(self)
		if s.mode!="breach":
			if armed:txt("再点一次确认",0.,h-53.,26,Bright,HEAVY,w,1)
			if s.medal_left>0. and s.mode=="room" and s.page and not s.paused:
				txt("◆　"+s.medal,0,top+2.,25,GOLD,HEAVY,w,1)
			if s.mode=="menu" and not s.page and s.toast_left>0.:
				txt(s.toast,w*.47,h-169.,23,GOLD,SONG,w*.48,1)
			return true
	return false
