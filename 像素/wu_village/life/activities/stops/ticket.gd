extends Control
## 只画一张折起来的纸路。动画进度来自工作中的游戏窗口。
const Paper=preload("../../../ui/paper.gd")
var origin: String
var dest: String
var number: int
var fraction:=0.0

func setup(a: String,b: String,n: int) -> void:
	origin=a
	dest=b
	number=n
	mouse_filter=MOUSE_FILTER_IGNORE

func highlight(_i: int) -> void:
	pass

func _words(at: Vector2,text: String,c: Color,sz: int,w:=430.0) -> void:
	draw_string(Paper.FONT,at,text,HORIZONTAL_ALIGNMENT_CENTER,w,sz,c)

func _tile(x: float,y: float,w: float,h: float,c: Color) -> void:
	var area:=Rect2(x,y,w,h).intersection(Rect2(7,7,442,438))
	if area.has_area(): draw_rect(area,c)

func _draw() -> void:
	var t:=smoothstep(0.0,1.0,fraction)
	draw_rect(Rect2(Vector2.ZERO,size),Color("ced0a0"))
	draw_rect(Rect2(Vector2.ZERO,size),Paper.INK,false,3.0)
	_tile(8,8,440,360,Color("9abfa9"))
	draw_circle(Vector2(328,112),44,Color("ffe5a4"))
	for i in 7:
		var e:=fposmod(432+i*76.0-123.0*t,520)-18
		var y:=58+i%3*26.0
		_tile(e,y,37,5,Paper.LIGHT)
		_tile(e+13,y-5,20,5,Paper.LIGHT)
	# 两层随纸车反向挪动的田埂。
	for j in 2:
		for i in 55:
			var y:=212.0+j*47.0+sin(i*0.37+2*t)*23+cos(i*0.23+4*t)*13
			_tile(8+i*8,y,8.1,345-y,Color("728e70") if j==0 else Color("46765b"))
	for j in 7:
		var e:=fposmod(120.0+67*j-331*t,510)-17
		if e<32 or e>427: continue
		var y:=261.0+(j%3)*12
		_tile(e-13,y,35,33,Paper.PAPER)
		_tile(e-19,y-7,47,9,Paper.INK)
		_tile(e-14,y-12,37,5,Paper.INK)
		_tile(e-5,y+15,10,18,Paper.BROWN)
	var road_y:=332.0
	var fold:=sin(t*PI)
	var road:=PackedVector2Array([Vector2(10,road_y),Vector2(153+60*fold,road_y),Vector2(226,road_y-139*fold),Vector2(303-60*fold,road_y),Vector2(446,road_y)])
	draw_polyline(road,Paper.INK,23.0)
	draw_polyline(road,Paper.GOLD,18.0)
	var x:=lerpf(66,380,t)
	var y:=road_y+sin(29*t)*2.3
	var top:=1.0-clampf(absf(x-226)/(77.0-60.0*fold),0,1)
	y-=139*fold*top
	_tile(x-47,y-65,90,54,Paper.INK)
	_tile(x-44,y-62,84,43,Paper.LIGHT)
	_tile(x-47,y-32,94,17,Paper.RED)
	_tile(x-43,y-35,86,4,Paper.GOLD)
	for j in 4:
		_tile(x-39+j*21,y-56,16,18,Color("255653"))
		_tile(x-36+j*21,y-54,10,8,Color("719e85"))
	_tile(x-29,y-72,41,7,Paper.BROWN)
	_tile(x-27,y-78,36,7,Paper.RED)
	_tile(x+42,y-25,5,7,Paper.LIGHT)
	for dx in [-30,30]:
		draw_circle(Vector2(x+dx,y-13),11.4,Paper.INK)
		draw_circle(Vector2(x+dx,y-13),4.8,Paper.PAPER)
	for i in 3: _tile(x-58-i*11,y-26-i*5,7,3,Paper.LIGHT)
	_tile(8,8,440,19,Paper.INK)
	_tile(8,8,maxf(fraction*440,1),19,Paper.RED)
	_words(Vector2(12,399),origin+"   至   "+dest,Paper.INK,22)
	_words(Vector2(12,433),"槐庄   ·   车票  %02d   /   %.1f 秒"%[number,3.0*(1.0-fraction)],Paper.BROWN,16)
