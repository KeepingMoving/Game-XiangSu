extends Control
## Pixel portraits on a 20 x 20 painted enamel badge. The face comes from the
## displayed name. Neither impostor status nor an undiscovered clue enters this file.
const OUT:=Color("251b20")
const BLACK:=Color("302328")
const SKIN:=Color("edb787")
const LIGHT:=Color("ffda9d")
const SHADE:=Color("bd7050")
const MILK:=Color("fff2c9")
const RED:=Color("a32d23")
const BLUE:=Color("395671")
const GOLD:=Color("f6c357")
const JADE:=Color("7ec0a5")
var guest:=""
var accent:=JADE

func portray(who:String)->void:
	if guest==who:return
	guest=who
	accent=Color("f0b184") if "房东" in guest or "大妈" in guest else (Color("ffd58a") if "关" in guest or "大爷" in guest or "楼道" in guest else JADE)
	queue_redraw()

func _b(x:int,y:int,w:int,h:int,c:Color)->void:
	draw_rect(Rect2(x,y,w,h),c)

func _draw()->void:
	var scale_by:=Vector2.ONE*size.x/20.
	draw_set_transform(Vector2.ZERO,0,scale_by)
	_b(1,0,18,20,Color("a38a5a"))
	_b(0,1,20,18,Color("a38a5a"))
	_b(2,1,16,18,OUT)
	_b(1,2,18,16,OUT)
	_b(2,2,16,16,Color("314f49"))
	_b(3,2,14,1,accent.darkened(.37))
	_b(2,3,1,12,Color("44665a"))
	_b(16,9,2,8,Color("243e40"))
	if guest.is_empty() or guest in ["物业","楼道广播","404 室友群","街道办"]:
		_b(5,4,10,12,MILK)
		_b(6,5,8,2,RED)
		for i:int in 3:_b(6,8+2*i,7-i,1,Color("876e4e"))
		_b(11,12,3,3,RED)
		_b(12,13,1,1,MILK)
		return
	var boss:bool="大妈" in guest or "房东" in guest
	var curls:bool=boss or "阿姨" in guest
	var specs:bool=guest=="我" or "小刘" in guest or "周" in guest
	var aged:bool="大爷" in guest
	var worker:bool="小张" in guest or "师傅" in guest or "老李" in guest or "夜巡" in guest
	var guard:bool="夜巡" in guest
	var long_hair:bool="卡顿" in guest
	var under:bool="老哥" in guest or "床底" in guest
	var saint:bool="关" in guest
	var hair:=Color("b9aa9c") if aged else (Color("66354a") if curls else BLACK)
	var flesh:=Color("e05a3e") if saint else (MILK if long_hair or under else SKIN)
	var coat:=RED if curls else (GOLD if "小张" in guest else BLUE)
	if aged or under or long_hair:coat=MILK
	if "周" in guest:coat=Color("66845d")
	if saint:coat=Color("387257")
	if guard:coat=OUT
	_b(4,16,12,2,coat)
	_b(6,15,8,1,coat)
	_b(8,14,4,2,SHADE)
	_b(9,16,2,1,coat.lightened(.38))
	if curls:
		for i:int in [6,13]:_b(i,16,1,1,GOLD)
	_b(5,5,10,9,flesh)
	_b(6,13,8,2,flesh)
	_b(14,8,1,6,SHADE)
	_b(4,10,1,2,SHADE)
	_b(15,10,1,2,SHADE)
	_b(5,4,10,3,hair)
	_b(7,3,6,2,hair)
	_b(4,6,2,4,hair)
	_b(14,6,2,4,hair)
	if not aged:_b(6,6,3,2,hair)
	if curls:
		for i:int in [3,14]:
			_b(i,5,3,3,hair)
			_b(i+1,9,2,3,hair)
			_b(i+1,5,1,2,Color("a7616e"))
			_b(i+1,12,1,1,GOLD)
		_b(7,4,3,1,Color("955068"))
		_b(11,5,2,1,Color("824154"))
		if boss:
			_b(4,4,3,3,RED)
			_b(5,5,1,1,GOLD)
	if worker or saint:
		_b(5,4,10,3,coat)
		_b(7,3,6,2,coat)
		_b(6,6,11,1,coat.darkened(.25))
		_b(9,4,2,2,RED if guard else MILK)
	if aged:
		_b(7,4,6,3,flesh)
		_b(8,6,4,1,SHADE)
		_b(6,12,8,2,hair)
	if guard:
		_b(5,7,10,7,BLACK)
		_b(6,14,8,1,BLACK)
		_b(14,16,2,2,RED)
		return
	for k:int in [6,11]:
		_b(k,9,3,2,MILK)
		_b(k+1,9,2,2,OUT)
		_b(k,8,3,1,hair if not aged else Color("80604d"))
		_b(k,11,2,1,Color("ce6d51"))
		if specs:
			_b(k-1,8,5,1,OUT)
			_b(k-1,11,5,1,OUT)
			_b(k-1,9,1,2,OUT)
			_b(k+3,9,1,2,OUT)
		if boss:_b(k+(0 if k==6 else 2),7,2,1,hair)
	_b(10,11,1,1,SHADE)
	_b(9,13,3,1,RED if curls else OUT)
	if long_hair:
		_b(3,3,14,5,Color("101620"))
		_b(4,4,7,1,Color("374450"))
		_b(5,12,11,4,flesh)
		_b(4,6,4,11,BLACK)
		_b(12,6,4,11,BLACK)
		_b(6,6,4,6,BLACK)
		_b(5,7,1,8,Color("513b46"))
		_b(10,10,2,1,BLACK)
		_b(9,13,2,1,RED)
		_b(8,14,1,3,Color("222235"))
	if under:
		_b(11,13,5,1,MILK)
		_b(16,13,1,1,RED)
	if saint:
		_b(6,12,8,3,OUT)
		_b(7,15,6,2,OUT)
		_b(9,17,3,1,OUT)
