extends Control

## Tiny hand-drawn illustrations for the 17 instant photographs.
const PALETTE := {
	"r": "bf3828", "a": "fa7043", "m": "691f24", "x": "17181e", "c": "464448",
	"b": "25557b", "B": "53bfce", "g": "417650", "G": "82e593",
	"f": "e1ac74", "w": "fff3cb", "y": "ffc956", "n": "915839", "h": "c19c68",
	"p": "e1469b", "P": "ffadca"
}
const PIXELS := [
	["    aaaaaaaa   ","   arrrrrrarr  ","  arrrrrrarrm  "," arrrrrrarrmm  "," rrrrrrrrrmmm  "," mmrrrrrrrmmm  "," rm      rmrm  "," rm      rmrm  "," rm  mm  rmrm  "," rm      rm    ","mm  rr   mm    "],
	["      aaa      ","    arrarrm    ","   arrarrrrm   ","   ararrrrrm   ","   ararrrrrm   ","   arrrrrrrm   ","   arrrrrrrm   ","   rrrrrrrrm   ","  mmmmmmmmmmm  ","  ccccccccccc  ","  xxxxxxxxxxx  "],
	["   c      c    ","    c    c     "," xxxxxxxxxxxxx "," xBBBBBBBBBBcx "," xBwwwxwwBBByx "," xBwxxwxwBBByx "," xBwwxwwwBBBcx "," xBwwwwBwBBBox "," xBwwwBwBBBBcx "," xxxxxxxxxxxxx ","  xx       xx  "],
	["     gggyg     ","    ggggygg    ","    yyrrryy    ","    rxrarxr    ","    rrxxxrr    ","  yygrxxxrgyy  ","  yygxxxxxgyy  ","  ggxxxxxgxgg  ","  gggxxxxxggg  ","  nngyxyxygnn  ","    gggxggg    "],
	["        h    h ","       h    h  ","    wwyywwwy   "," wwwyywwwyywww "," wyywwyyywwyyw ","  rrrrrrrrrrr  ","  rwwrrwwrrrm  ","  ryyrryyrrrm  ","   rrwwrrmrm   ","   rrrrrrmmm   ","    wwffffw    "],
	["      w    w   ","      ww www   ","    wwwwww     ","     w         ","    www        ","      www      ","       ww      ","  w            "," mrawwwwwwwyyy "," xrhhhhhhhhhnn ","               "],
	["      ny       ","    hfhhnhh    ","   hnyhhnnnh   ","  hnhnhhnnhnn  ","  nnfhnhnhnnn  ","  nhnnyhnyhhn  ","  hfnnhnhnhnn  ","   nnfnnnhnn   ","    nnnnnhn    ","      nnn      ","               "],
	["  GGGGGGGGGGG  ","  GxxxGGGxxxG  ","  GxGxGxGxGxG  ","  GxxxGxGxxxG  ","  GGGGGxxGGGG  ","  GxGxxGGxGxG  ","  GGxxxGxxGGG  ","  GxxxGGxGxxG  ","  GxGxGxGGGxG  ","  GxxxGxxGxGG  ","  GGGGGGGGGGG  "],
	["    xxxxxxx    ","   xxxxxxxxx   ","  xxxwwwwwxxx  ","  xxwxwwwxwxx  ","  xxwxwwwxwxx  ","  xxwwwwwwwxx  ","  xxrwrwrwrxx  ","  xxwrrrrrwxx  ","   xxwwwwwxx   ","   xxxxxxxxx   ","   xxx   xxx   "],
	["    yyyyyyyyyy ","    yrrryrrryy ","    yyyyyyyyyy "," bbbbbbbbbbbyy "," bwwwwwwwwbbyy "," bbbbbbbbbbbyy "," bwwbwwbwwbb   "," bbbbbbbbbbb   "," bwwwwwwwbbb   "," bbbbbbbbbbb   ","               "],
	["    xxxpppxxx  ","   xxxpppxxxp  ","  xxxpppxxxpp  ","  pppxxxpppxx  ","  pppxxxpppxx  ","  pppxxxpppxx  ","  xxxpppxxxpp  ","  xxxpppxxxpp  ","  xxxpppxxxpp  ","   xxpppxxxp   ","               "],
	["   xxxxxxxxx   ","   xcxxxxxcx   ","   xrrrrrrrx   ","   xyyyyyyyx   ","   xyrryrryx   ","   xyyyyyyyx   ","   xyrwwwwyx   ","   xyrrrrryx   ","   xyyyyyyyx   ","   xxxcccxxx   ","   xxxxxxxxx   "],
	["       yy      ","      yyy      ","     yyy       ","    yyy        ","   yyyyyyyyy   ","  yyyyyyyyy    ","        yy     ","       yy      ","      yy       ","     yy        ","    y          "],
	["  PPPPPPPPPPP  ","  PpppppppppP  ","  PpwwpwwpwpP  ","  PppwpwwpppP  ","  PpwwpwwpwpP  ","  PpppppppppP  ","  PwwwwwwwwwP  ","  PpppppppppP  ","  PwwwppppppP  ","  PpppppppppP  ","  PPPPPPPPPPP  "],
	["  wwwwwwwwwww  ","  wxxxxxxxxxw  ","  wxhxhxxxhxw  ","  wxxxhxhxxxw  ","  wxxhxhhxhxw  ","  wxhhxhxhhxw  ","  wxhhxhxhhxw  ","  wxhhhhhhhxw  ","  wxxxxxxxxxw  ","  wwwwwwwwwww  ","               "],
	["     ffhhh     ","    fhhnnhn    ","    hhnnnhn    ","     hnnnh     ","      nnn      ","     fhhnh     ","    fhhnnhn    ","   ffhhnnnnn   ","  hhhnnnnnnnn  ","  aaarrrrrrrr  ","  rrrmmmmmmmm  "],
	["     ppppp     ","   pppxxxxx    ","  ppxxwxxpxp   ","  pffffffffp   ","  pxfxffxfxp   ","  pfffaafffp   ","  pfrrffrrfp   ","   ffxrrxff    ","  rrpffffpppr  "," rprrrpprrprrr "," rrrrprrrrrprr "],
	["     xxxxx     ","   xxxxxxxxx   ","  xxxxxxxxxxx  ","  xxxwwwwwxxx  ","  xxwxxxxxwxx  ","  xxwxxxxxwxx  "," xxwwwwwwwwwxx "," xxwwwwxwwwwxx "," xxwwwxxxwwwxx "," xxwwwwxwwwwxx "," xxwwwwwwwwwxx "]
]

var index := 17


func _draw() -> void:
	draw_set_transform(Vector2.ZERO,0,size/Vector2(29,16))
	draw_rect(Rect2(0,0,29,16),Color("ab9775"))
	draw_rect(Rect2(0,7,29,9),Color("5b775f"))
	draw_rect(Rect2(0,11,29,5),Color("786655"))
	draw_rect(Rect2(0,10,29,1),Color("4f493c"))
	draw_rect(Rect2(0,7,29,.5),Color("3c5343"))
	for x in 29:
		for y in 16:
			var v := (x*3+y*31+x*y*111)%13
			if v<4:
				draw_rect(Rect2(x,y,1,1),Color("382a201b" if v<2 else "ffe7bb25"))
	draw_rect(Rect2(7,13,16,1),Color("24151164"))
	draw_rect(Rect2(9,14,12,.5),Color("24151144"))
	var pixel := minf(size.x/29.0,size.y/16.0)
	draw_set_transform(Vector2((size.x-29.0*pixel)*.5,0),0,Vector2.ONE*pixel)
	var sprite: Array = PIXELS[index]
	for y in sprite.size():
		for x in sprite[y].length():
			var key: String = sprite[y][x]
			if key!=" ":
				draw_rect(Rect2(7+x,2+y,1.03,1.03),Color(PALETTE.get(key,"45464b")))
	if index==17:
		draw_set_transform(Vector2.ZERO,0,size/Vector2(29,16))
		draw_rect(Rect2(0,0,29,16),Color("17151680"))
