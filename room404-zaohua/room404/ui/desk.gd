extends Control

## Props around the evidence desk. One cached drawing for the entire still life.
const SHADOW := Color("190d07a9")
const BRASS := Color("ce9c52")
const HIGHLIGHT := Color("ffe0a3")


func _draw() -> void:
	_lamp()
	_ink()
	_abacus()
	_key()


func _slab(box: Rect2, tint: Color, depth := 9) -> void:
	draw_rect(Rect2(box.position+Vector2(4,depth+5),box.size),SHADOW)
	draw_rect(Rect2(box.position+Vector2(1,depth),box.size),tint.darkened(.54))
	draw_rect(box,tint)
	draw_line(box.position,box.position+Vector2(box.size.x,0),tint.lightened(.29),3)
	draw_line(box.position,box.position+Vector2(0,box.size.y),tint.lightened(.13),3)


func _disc(radius: float, squash: float, center: Vector2, color: Color) -> void:
	var contour := PackedVector2Array()
	for j in 28:
		var v := Vector2.from_angle(TAU*j/28)
		contour.append((center+v*Vector2(radius,radius*squash)).snapped(Vector2(5,5)))
	draw_colored_polygon(contour,color)


func _lamp() -> void:
	draw_set_transform(Vector2(123,185),-.24)
	draw_polyline(PackedVector2Array([Vector2(0,-39),Vector2(-53,-62),Vector2(-124,-67),Vector2(-193,-55)]),Color("201a16"),13)
	_disc(138,.68,Vector2(6,29),SHADOW)
	_disc(128,.65,Vector2(0,23),Color("472610"))
	_disc(124,.65,Vector2(0,11),Color("b47732"))
	_disc(120,.65,Vector2.ZERO,Color("975927"))
	_disc(113,.65,Vector2.ZERO,Color("d7974f"))
	_slab(Rect2(-48,-50,70,54),Color("945121"),13)
	_slab(Rect2(-41,-57,56,49),Color("763919"))
	_slab(Rect2(-22,25,52,30),Color("573d1f"))
	_slab(Rect2(-17,29,42,20),Color("433020"),4)
	_slab(Rect2(-11,32,30,11),HIGHLIGHT,3)
	_slab(Rect2(-30,-159,29,123),Color("603c24"))
	_slab(Rect2(-30,-160,174,32),Color("62482a"))
	draw_set_transform(Vector2(269,57),-.49)
	var radii := [69,93,124,148]
	for i in radii.size():
		var r: int = radii[i]
		_slab(Rect2(-r,-111+i*35,r*2,42),[Color("412a1b"),Color("583d29"),Color("855731"),Color("b67636")][i])
	_disc(148,.35,Vector2(0,38),Color("734123"))
	_disc(141,.35,Vector2(0,38),BRASS)
	_disc(126,.32,Vector2(0,36),Color("ffcf77"))
	_disc(77,.42,Vector2(0,31),Color("ffebaa"))
	_disc(47,.69,Vector2(0,44),Color("fff6c2"))
	for i in range(1,27):
		draw_circle(Vector2(4,58),i*8,Color("ffc96304"))
	draw_set_transform(Vector2.ZERO)


func _ink() -> void:
	draw_set_transform(Vector2(35,448),-.26)
	_slab(Rect2(-94,-97,206,207),Color("312019"),17)
	_slab(Rect2(-86,-89,190,191),Color("774936"),5)
	_disc(89,1.0,Vector2(9,5),Color("401810"))
	_disc(82,1.0,Vector2(9,5),Color("b72419"))
	_disc(72,1.0,Vector2(12,6),Color("c32c21"))
	draw_set_transform(Vector2(42,497),.72)
	_slab(Rect2(-28,-76,56,84),Color("bc8047"))
	_slab(Rect2(-21,-78,25,83),Color("eeb167"),2)
	_slab(Rect2(-32,-108,66,61),Color("9c5a2d"))
	_slab(Rect2(-26,-111,54,53),Color("dea059"),5)
	_slab(Rect2(-42,-12,84,55),Color("8f4528"),12)
	_slab(Rect2(-38,-9,75,48),Color("b36834"),9)
	draw_rect(Rect2(-33,30,69,14),Color("842215"))
	draw_set_transform(Vector2.ZERO)


func _abacus() -> void:
	draw_set_transform(Vector2(-81,888),-.43)
	_slab(Rect2(-189,-202,381,427),Color("86451c"),16)
	draw_rect(Rect2(-169,-182,340,385),Color("24160e"))
	for column in 6:
		var x := column*55-137
		_slab(Rect2(x-4,-178,9,381),BRASS,2)
		for row: int in [-5,-4,0,1,2,3,4]:
			var y := row*33 + 8
			if row>=0:
				y = row*33+41 - (54 if row==0 and column%2==0 else 0)
			_disc(24,.60,Vector2(x,y+5),Color("211306"))
			_disc(24,.60,Vector2(x,y),Color("704123"))
			draw_rect(Rect2(x-17,y-9,29,5),Color("aa7047"))
	_slab(Rect2(-165,-79,339,27),Color("93542c"))
	for x in [-189,154]:
		for y in [-202,177]:
			_slab(Rect2(x,y,37,44),BRASS)
	draw_set_transform(Vector2.ZERO)


func _key() -> void:
	draw_set_transform(Vector2(285,997),.77)
	draw_arc(Vector2(0,8),41,0,TAU,22,SHADOW,13)
	draw_arc(Vector2.ZERO,41,0,TAU,22,Color("928c75"),11)
	draw_arc(Vector2.ZERO,39,PI,TAU,16,Color("ffe9b8"),5)
	_slab(Rect2(-17,40,33,149),Color("bdb59f"),6)
	_slab(Rect2(-18,101,8,89),Color("e8debc"),4)
	_slab(Rect2(-41,22,82,65),Color("bcb29a"),7)
	_slab(Rect2(-32,28,65,52),Color("e0dbc7"),3)
	draw_rect(Rect2(-14,30,28,14),Color("473625"))
	for y in [118,150,169]:
		_slab(Rect2(15,y,13,12),Color("bfb8a1"),3)
	draw_set_transform(Vector2.ZERO)
