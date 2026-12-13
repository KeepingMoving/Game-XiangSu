extends Node3D
## East fascia of B027. Local -Z points west at this three-dimensional venue.
## The tray is decorative. The live rim belongs to Cast and Supper.
const Part := preload("../../actors/voxel_part.gd")
const RED := "ca3820"
const GOLD := "efb047"
const WOOD := "683628"
@onready var pond_tip: Marker3D = $PondTip


func _ready() -> void:
	_shelf()
	_pennants()
	_fish_rings()
	Part.finish(self)


func _shelf() -> void:
	# Centimetres. Support extends into the existing tiled roof and clears the shop sign.
	var tray := Part.new(self,"ServingShelf")
	for i in 9:
		tray.box(600,447.5,-177-26*i,412,12,25,"b76839" if i%3 else "c77c41")
	tray.box(600,433,-280,426,18,241,WOOD)
	tray.box(600,439,-158,426,11,9,RED)
	tray.box(600,431,-157,426,5,11,GOLD)
	for x in range(403,804,25):
		tray.box(x,442,-156,11,11,15,"94512f")
	for x in [412,788]:
		tray.box(x,379,-306,16,114,12,WOOD)
		tray.box(x,333,-306,20,12,20,RED)
		for i in 10:
			tray.box(x,345+8*i,-300+13*i,11,13,19,"9d5931")
		tray.box(x,421,-238,18,15,171,WOOD)
		tray.box(x,430,-161,24,25,22,RED)
		tray.box(x,430,-148,12,12,5,GOLD)


func _pennants() -> void:
	var flags := Part.new(self,"FeastFlags")
	for x in [409,791]:
		flags.box(x,396,-164,3,62,3,WOOD)
		flags.box(x,382,-164,37,43,36,RED)
		flags.box(x,382,-164,45,31,34,"ef4121")
		flags.box(x,382,-164,30,31,44,"eb5523")
		for y in [359,405]:
			flags.box(x,y,-164,23,6,23,GOLD)
		flags.box(x,342,-164,5,31,5,RED)
		flags.box(x,328,-164,8,4,8,GOLD)
	for i in 9:
		var x := 456+i*36
		var hue := RED if i%2 else "e99a38"
		flags.box(x,415,-158,23,17,4,hue)
		flags.box(x,402,-158,15,9,4,hue)
		flags.box(x,394,-158,7,8,4,hue)


func _fish_rings() -> void:
	# A compact, open ripple target. No collider or text over the original pond.
	var glint := Part.new(pond_tip,"Ripples")
	for side in [-1,1]:
		glint.box(0,4,54*side,42,3,5,"ffe59a")
		glint.box(54*side,4,0,5,3,42,"ffe59a")
		glint.box(0,4,26*side,19,3,4,"e6fff3")
		glint.box(26*side,4,0,4,3,19,"e6fff3")
		for opposite in [-1,1]:
			glint.box(31*side,4,47*opposite,17,3,4,"ffe59a")
			glint.box(47*side,4,31*opposite,4,3,17,"ffe59a")
	glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
