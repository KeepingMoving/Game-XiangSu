extends Control
## Hand-pixeled village emblems. Draw once in a local grid; labels stay native controls.
const Ink = preload("press_inks.gd")
const COLORS := {
	"k":"173737", "a":"284c67", "b":"416585", "c":"7797a5", "w":"fff2cf",
	"m":"e4c999", "p":"f3ae70", "h":"d98754", "t":"92452c", "o":"e68b39",
	"g":"ffce69", "y":"ffe5a0", "r":"ae3826", "s":"dc5732", "l":"90bba5",
	"v":"387367", "f":"26564f", "n":"bd7042", "j":"fff9e6"
}
const ICONS := {
	"sun":[
		"........g........",
		"...g....g....g...",
		"....g.......g....",
		".......yyy.......",
		".g...yyyyyyy...g.",
		"..g.yyyyyyyyg.g..",
		"....gyyyyyggg....",
		"...ggggggggggg...",
		"gg.ggggggggggg.gg",
		"...ooooooooooo...",
		".....ooooooo.....",
		".lllllllllllllll.",
		"...vvvv...vvvv...",
		".......lll.......",
	],
	"elder":[
		".........kkk.........",
		".....kkkkaaakkkk.....",
		"...kkbbbbbbbbbbakk...",
		"..kbbccccbbbbbbaaak..",
		"..kbbcbbbbbbaaaaaak..",
		"..kaaaaaaaaaaaaaaak..",
		"..kkkkkkkkkkkkkkkkk..",
		"..kaabbbaaaaaaaaaak..",
		"..kmwkkkkkkkkkkkwmk..",
		"..kmwphhhhhhhhhpwmk..",
		"..kwpwwwwpppwwwwpwk..",
		".kkpwpppppppppppppkk.",
		".khpppwkkpppkkwppphk.",
		".khpppwkkphpkkwppphk.",
		".kkphhppphhhppphhpkk.",
		"..khpppwwwwwwwppphk..",
		"...khpwwktttkwwphk...",
		"...kkmmpppppppmmkk...",
		".kkbakhnwwwwwnhkabkk.",
		"kabbbaakmwwwmkaabbbak",
		"kaaaaaabkmmmkbaaaaaak",
		"kaaaaaaabkkkbaaaaaaak",
	],
	"pouch":[
		"....s..s..s....",
		"...rgsrsrsgs...",
		"....rsssssr....",
		".....ggggg.....",
		"....yyyyyyy....",
		"...rsssssrsr...",
		"..rsrsssssrsr..",
		".rsssssgssrssr.",
		".rssssgygsrrsr.",
		".rsssgyyygrgsr.",
		".rrsssgygsryrr.",
		".rrrsssgssgsrr.",
		"..rrrssssssrr..",
		"...rrrrrrrrr...",
	],
	"cat":[
		"..kk.......kk..",
		"..kok.....kok..",
		"..koogggggook..",
		".koognonongook.",
		".kooonononoook.",
		"koooooooooooook",
		"koookoooookoook",
		"koookoojookoook",
		"koojjjjtjjjjook",
		".kojjjjjjjjjok.",
		"..kkjjjjjjjkk..",
		"....kkkkkkk....",
	],
	"paw":[
		"...rr..rr...",
		"...rr..rr...",
		"rr........rr",
		"rr...rr...rr",
		"....rrrr....",
		"...rrrrrr...",
		"..rrrrrrrr..",
		"..rrr..rrr..",
	],
}
var kind: String


func _draw() -> void:
	if kind == "fields":
		_fields()
		return
	if kind == "caret":
		var unit := floorf(minf(size.x / 5, size.y / 8))
		draw_set_transform(((size - Vector2(5,8)*unit)/2).round(),0,Vector2.ONE*unit)
		for col in 4:
			draw_rect(Rect2(col,col,1,8-col*2), Ink.RED)
		draw_rect(Rect2(4,3,1,2),Ink.RED)
		return
	if kind == "roofs":
		_roofs()
		return
	var art: Array = ICONS[kind]
	var step := floorf(minf(size.x / float(art[0].length()), size.y / art.size()))
	var origin := ((size - Vector2(art[0].length(), art.size()) * step) * 0.5).round()
	for y: int in art.size():
		for x: int in art[y].length():
			var letter: String = art[y][x]
			if letter != ".":
				draw_rect(Rect2(origin + Vector2(x,y)*step, Vector2.ONE*step), Color(COLORS[letter]))


func _roofs() -> void:
	# Silhouette along the header baseline. 224 × 96 reference canvas.
	draw_set_transform(Vector2.ZERO, 0, size / Vector2(224,96))
	draw_circle(Vector2(147,38), 29, Color("ffcf73"))
	for cloud: Vector2 in [Vector2(61,23), Vector2(163,31)]:
		draw_rect(Rect2(cloud,Vector2(43,3)), Color("ffeab5"))
		draw_rect(Rect2(cloud+Vector2(13,-4),Vector2(18,4)), Color("ffeab5"))
	for branch: Vector2 in [Vector2(30,43), Vector2(169,55), Vector2(194,42)]:
		draw_rect(Rect2(branch+Vector2(12,14),Vector2(5,34)),Color("326759"))
		draw_rect(Rect2(branch+Vector2(6,-7),Vector2(16,42)),Color("478473"))
		draw_rect(Rect2(branch,Vector2(28,30)),Color("478473"))
		draw_rect(Rect2(branch+Vector2(4,4),Vector2(18,5)),Color("80ad87"))
	_house(Vector2(102,40), Color("ab5639"), Color("38736a"))
	_house(Vector2(41,54), Color("c37345"), Color("2b5b58"))
	_house(Vector2(135,61), Color("d18d54"), Color("244b4c"))
	draw_rect(Rect2(0,89,224,7), Color("133632"))


func _house(pos: Vector2, brick: Color, tile: Color) -> void:
	draw_rect(Rect2(pos+Vector2(6,16),Vector2(64,36)), brick)
	draw_rect(Rect2(pos+Vector2(6,17),Vector2(64,5)), Color("7c482e"))
	for i: int in 5:
		draw_rect(Rect2(pos+Vector2(16-i*4,i*4),Vector2(44+i*8,4)),tile)
	for x: int in [14,50]:
		draw_rect(Rect2(pos+Vector2(x,25),Vector2(12,13)), Color("ffdf93"))
		draw_rect(Rect2(pos+Vector2(x+5,25),Vector2(2,13)), tile)
	draw_rect(Rect2(pos+Vector2(31,25),Vector2(14,25)), Color("4b3d31"))
	draw_rect(Rect2(pos+Vector2(-2,16),Vector2(81,3)), Color("173338"))
	draw_rect(Rect2(pos+Vector2(14,-2),Vector2(48,4)), Color("80ad87"))
	draw_rect(Rect2(pos+Vector2(2,20),Vector2(7,12)), Color("de4834"))


# 42 x 22 双版小画。山脊留白，梯田分行刻出。
func _fields() -> void:
	var scale_px := minf(size.x / 42, size.y / 22)
	draw_set_transform(((size - Vector2(42,22)*scale_px)/2).round(),0,Vector2.ONE*scale_px)
	var widths := [5,9,11,13,13,13,13,13,11,9,5]
	for y in widths.size():
		draw_rect(Rect2(25.5-widths[y]*0.5,y,widths[y],1), Ink.RED)
	for ray in [Rect2(2,7,12,1),Rect2(7,5,4,1),Rect2(14,3,3,1),Rect2(34,5,6,1),
			Rect2(35,7,4,1),Rect2(5,9,11,1)]:
		draw_rect(ray,Ink.RED)
	var skyline := [14,13,12,11,10,9,9,10,11,12,13,12,11,10,10,9,8,9,10,11,12]
	for col in skyline.size():
		var y: int = skyline[col]
		draw_rect(Rect2(col*2,y-1,2,23-y),Ink.PAPER)
		draw_rect(Rect2(col*2,y,2,22-y),Ink.INK)
	# 刻线沿田埂错落，边缘收窄。
	for band in 3:
		for col in 21:
			var y := 14 + 3*band + floori(absf(col-6.0)*0.48)
			if col >= 10: y = 13 + band*3 + floori(absf(col-16.0)*0.52)
			if y < 22:
				draw_rect(Rect2(col*2,y,2,1),Ink.PAPER)
