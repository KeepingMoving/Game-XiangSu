extends RefCounted
## Two-colour neighbourhood print, glass, bindings and enamelware, drawn at
## print size. These are static canvas commands, with no viewport or frame loop.
const GREEN:=Color("22514c")
const LEAF:=Color("537261")
const RUST:=Color("ae4630")
const PAPER:=Color("fae8bf")

static func wood(c:Control)->void:
	for x:int in [280,610,970,1385,1698]:
		c.draw_rect(Rect2(x,0,6,960),Color("321b17af"))
		c.draw_rect(Rect2(x+6,0,3,960),Color("f2bd7266"))
	for radius:int in [114,110,98]:
		c.draw_arc(Vector2(305,168),radius,.71,5.81,55,Color("47261b5b"),4.,true)
	for i:int in 26:
		var pos:=Vector2(45+(i*73)%530,28+(i*137)%900)
		c.draw_line(pos,pos+Vector2(3+i%7,12+i%16),Color("eed09822"),2.,true)

static func mug(c:Control)->void:
	var mid:=Vector2(140,129)
	for j:int in [3,2,1]:
		c.draw_circle(mid+Vector2(12,19),118+j*5,Color("2b120c35"),true,-1,true)
		c.draw_arc(mid+Vector2(118,19),60,-1.87,1.87,27,Color("2b120c38"),35.+j*4,true)
	for i:int in 5:
		var colour:Color=[Color("152c35"),Color("84958a"),Color("ede3c5"),Color("fff7df"),Color("f3e6bb")][i]
		c.draw_arc(mid+Vector2(112,3-i),58.,-1.77,1.77,28,colour,40.-i*7,true)
	c.draw_circle(mid+Vector2(2,8),120,Color("8a7653"),true,-1,true)
	c.draw_circle(mid,123,Color("132e32"),true,-1,true)
	c.draw_circle(mid,117,Color("3c6967"),true,-1,true)
	c.draw_circle(mid,112,Color("fff4d4"),true,-1,true)
	c.draw_arc(mid,119.,2.96,5.08,44,Color("b6c8b8"),3.,true)
	c.draw_arc(mid,108.,2.2,5.22,46,Color("b9b59f"),7.,true)
	for i:int in 12:
		var colour:=Color("c0b99a").lerp(Color("fbefcc"),i/11.)
		c.draw_circle(mid+Vector2(0,3),102.-i*2.6,colour,true,-1,true)
	c.draw_circle(mid+Vector2(3,9),76.,Color("936136"),true,-1,true)
	c.draw_circle(mid+Vector2(2,9),72.,Color("6f4021"),true,-1,true)
	c.draw_circle(mid,63.,Color("754827"),true,-1,true)
	c.draw_arc(mid+Vector2(2,8),73.,.41,2.28,34,Color("e8aa53"),4.,true)
	c.draw_arc(mid+Vector2(3,9),69.,3.48,4.2,16,Color("f5a15494"),2.,true)
	for j:int in [0,1]:
		var from:=mid+Vector2(-41.+j*25.,-18.)
		c.draw_colored_polygon(PackedVector2Array([from,from+Vector2(14,-19),from+Vector2(22,-6),from+Vector2(8,13)]),Color("fff1cd5f"))
	for i:int in 9:
		var pos:=mid+Vector2(70,0).rotated(.64+.074*i)+Vector2(1,8)
		c.draw_circle(pos,1.+i%4,Color("f3c3829d"),true,-1,true)
	for angle:float in [1.91,2.05,4.87,5.83]:
		c.draw_arc(mid,115.,angle,angle+.074,6,Color("703821"),8.,true)
		c.draw_circle(mid+Vector2(109.,0.).rotated(angle),3.,Color("b36231"))

static func glass(c:Control)->void:
	var w:=c.size.x
	var h:=c.size.y
	c.draw_rect(Rect2(Vector2.ZERO,c.size),Color("72b2a629"))
	c.draw_rect(Rect2(Vector2.ZERO,c.size),Color("1b3435b0"),false,7.)
	c.draw_rect(Rect2(Vector2.ZERO,c.size).grow(-4.),Color("f1fff4ac"),false,3.)
	c.draw_polyline(PackedVector2Array([Vector2(0,0),Vector2(0,h),Vector2(w,h)]),Color("5a868789"),6.,true)
	for x:int in [82,168,405]:
		var width:=71. if x==82 else 14.
		c.draw_colored_polygon(PackedVector2Array([Vector2(x,4),Vector2(x+width,4),Vector2(x+width-71,h-4),Vector2(x-71,h-4)]),Color("f4ffff31"))
	c.draw_line(Vector2(12,5),Vector2(176,5),Color("fdffffd3"),4.,true)
	c.draw_line(Vector2(w-3,h*.42),Vector2(w-3,h-15),Color("e8fffbac"),3.,true)

static func frame(c:Control)->void:
	for inset:int in [31,39]:
		c.draw_rect(Rect2(inset,53+inset-31,1110-2*inset,718-(inset-31)*2),Color("8e4434cc"),false,2. if inset==39 else 4.)
	for side:float in [-1.,1.]:
		for end:float in [-1.,1.]:
			var pos:=Vector2(555+516*side,412+351*end)
			c.draw_set_transform(pos,0.,Vector2(-side,-end))
			c.draw_polyline(PackedVector2Array([Vector2(0,47),Vector2(22,47),Vector2(22,22),Vector2(47,22),Vector2(47,0)]),RUST,3.)
			c.draw_rect(Rect2(8,8,8,8),RUST)
	c.draw_set_transform(Vector2.ZERO)
	c.draw_line(Vector2(87,154),Vector2(1022,154),RUST,4.)
	c.draw_line(Vector2(730,177),Vector2(730,500),RUST,3.)
	for x:int in [771,965]:
		var q:=Vector2(x,212)
		c.draw_colored_polygon(PackedVector2Array([q,q+Vector2(15,-9),q+Vector2(30,0),q+Vector2(15,9)]),RUST)

static func hooks(c:Control)->void:
	for i:int in 12:
		var x:=70.+87.*i+(12. if i>=6 else .0)
		var eye:=Vector2(x,26)
		c.draw_circle(eye+Vector2(1,2),16.,Color("fff3cf"),true,-1,true)
		c.draw_circle(eye,15.,Color("784b2e"),true,-1,true)
		c.draw_circle(eye,11.,Color("2f2017"),true,-1,true)
		for j:int in [0,1,2,3]:
			var col:Color=[Color("170d0ab3"),Color("775333"),Color("c1a16b"),Color("f7db9e")][j]
			var q:=eye+Vector2(6.-j*2.,2.-j)
			var trace:=PackedVector2Array([q,q+Vector2(4,-23),q+Vector2(1,-46),q+Vector2(-6,-59),q+Vector2(-15,-62),q+Vector2(-21,-58),q+Vector2(-26,-48)])
			c.draw_polyline(trace,col,19.-j*5.,true)
			c.draw_circle(q,9.5-j*2.5,col,true,-1,true)

static func flourish(c:Control)->void:
	for sign_x:float in [-1.,1.]:
		c.draw_set_transform(Vector2(555.+sign_x*264.,607.),.0,Vector2(sign_x,1.))
		c.draw_line(Vector2(14,0),Vector2(165,0),LEAF,3.,true)
		for sign_y:float in [-1.,1.]:
			for j:int in 4:
				var start:=Vector2(12+j*22,0)
				var end:=start+Vector2(22,sign_y*(16.-2*j))
				c.draw_colored_polygon(PackedVector2Array([start,end+Vector2(-10,0),end,start+Vector2(13,0)]),LEAF)
		c.draw_circle(Vector2.ZERO,8.,RUST,true,-1,true)
		c.draw_circle(Vector2(170,0),4.,RUST,true,-1,true)
	c.draw_set_transform(Vector2.ZERO)

static func neighbourhood(c:Control,n:int)->void:
	# The four-storey building, rooftop tank and crossing lines are shared with
	# the room's geography. The reverse shows only faint ink bleed.
	var sun:=Vector2(444+n*7,87+11.*cos(n*.81))
	c.draw_circle(sun,76,Color("be5236"),true,-1,true)
	for i:int in 8:
		c.draw_rect(Rect2(sun.x-79,sun.y+8+i*9,159,3.+i*.34),PAPER)
	for x:int in range(2,600,48):
		var h:=23.+float(x*37%64)
		var u:=214.-h
		c.draw_rect(Rect2(x,u,47,h+45),Color("8a9170"))
		for j:int in 3:c.draw_rect(Rect2(x+6+j*12,u+10,6,11),PAPER)
	for i:int in 4:
		var base:=Vector2(84+n*12+i*27,33+12*sin(i*1.4+n*.4))
		c.draw_polyline(PackedVector2Array([base+Vector2(-18,-8),base+Vector2(-5,-6),base,base+Vector2(5,-8),base+Vector2(16,-11)]),GREEN,3.,true)
	for x:int in [275,365]:
		c.draw_rect(Rect2(x,60,10,49),GREEN)
	c.draw_rect(Rect2(265,42,119,32),LEAF)
	c.draw_rect(Rect2(265,36,119,9),GREEN)
	c.draw_rect(Rect2(267,55,115,3),PAPER)
	for x:int in range(272,379,15):c.draw_rect(Rect2(x,46,4,25),GREEN)
	c.draw_colored_polygon(PackedVector2Array([Vector2(399,78),Vector2(462,113),Vector2(462,288),Vector2(399,294)]),GREEN)
	c.draw_rect(Rect2(151,81,252,213),Color("e2c795"))
	c.draw_rect(Rect2(146,78,261,11),GREEN)
	c.draw_rect(Rect2(157,91,240,5),RUST)
	c.draw_rect(Rect2(159,102,4,187),GREEN)
	c.draw_rect(Rect2(294,98,27,185),LEAF)
	for level:int in 4:
		var y:=108.+45.*level
		c.draw_rect(Rect2(298,y+3,18,16),PAPER)
		for x:int in [173,230,331]:
			c.draw_rect(Rect2(x,y,47,27),GREEN)
			c.draw_rect(Rect2(x+4,y+3,16,21),PAPER)
			c.draw_rect(Rect2(x+26,y+3,15,21),Color("97a688"))
			if (x+level+n)%5==1:c.draw_rect(Rect2(x+27,y+3,14,19),RUST)
			c.draw_rect(Rect2(x-5,y+20,58,12),LEAF)
			c.draw_rect(Rect2(x-7,y+30,64,4),GREEN)
			for k:int in 6:c.draw_rect(Rect2(x-1+k*9,y+21,4,7),PAPER)
		for x:int in [415,438]:c.draw_rect(Rect2(x,y+9+(x-415)*.44,11,23),PAPER)
	c.draw_rect(Rect2(286,257,47,35),GREEN)
	c.draw_rect(Rect2(284,251,51,6),RUST)
	for x:int in [104,485,543]:
		c.draw_rect(Rect2(x,188,8,106),GREEN)
		for j:int in 7:
			var pos:=Vector2(x+4+29*cos(j*2.4),211+27*sin(j*2.4))
			c.draw_circle(pos,30,LEAF if j%2 else GREEN,true,-1,true)
			c.draw_arc(pos,24.,3.4,4.55,12,Color("d5c28a"),3.,true)
	c.draw_rect(Rect2(2,287,624,15),GREEN)
	for i:int in 6:c.draw_rect(Rect2(21+i*12,305+i*5,572-i*18,2),LEAF)
	c.draw_colored_polygon(PackedVector2Array([Vector2(298,288),Vector2(324,288),Vector2(413,336),Vector2(219,336)]),PAPER)
	for x:int in [54,590]:
		c.draw_rect(Rect2(x,58,8,242),GREEN)
		for y:int in [62,85]:c.draw_rect(Rect2(x-24,y,56,6),GREEN)
	for y:int in [62,85]:
		var wire:=PackedVector2Array()
		for i:int in 33:
			var pos:=float(i)/32.
			wire.append(Vector2(58+536*pos,y+sin(PI*pos)*40.))
		c.draw_polyline(wire,GREEN,2.,true)
