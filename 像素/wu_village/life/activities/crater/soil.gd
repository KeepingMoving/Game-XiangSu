extends RefCounted
## XZ 为一米格西北角。只允许从暴露面向下挖，原土深度与垫回去的层分别记账。
const AREAS := {
	"crater":Rect2i(50,53,10,10),
	"slope":Rect2i(35,32,6,6),
	"shoal":Rect2i(-45,49,4,4)
}
const BOTTOM := {"slope":10,"shoal":2,"crater":15}
const TOOLS := {"破铁锹":[0,1,0.45],"T06":[1,1,0.8],"猫爪铲":[1,1,0.8],"T07":[1,2,1.2],"A06":[1,3,0.0]}
const LIMIT := 20
var book
var data: Dictionary
var _protected := {}
var reclaimed := ""

func _init(diary) -> void:
	book = diary
	var page: Dictionary = book.state.world.get_or_add("crater",{})
	data = page.get_or_add("soil",{"beds":{},"blocks":[],"gifts":0})
	for key in AREAS:
		data.beds.get_or_add(key,_fresh())

func _fresh() -> Dictionary:
	return {"day":book.state.day,"draws":0,"cut":{}}

func protect(map: Image) -> void:
	if map.is_compressed(): map.decompress()
	var ratio := float(map.get_width())/256.0
	for key in AREAS:
		var bounds: Rect2i = AREAS[key]
		for x in range(bounds.position.x,bounds.end.x):
			for z in range(bounds.position.y,bounds.end.y):
				var roads := map.get_pixel(floori((x+128.5)*ratio),floori((z+128.5)*ratio))
				if roads.r>0.55 or roads.g>0.35: _protected[Vector2i(x,z)] = true

static func cell(pos: Vector3) -> Vector2i:
	return Vector2i(floori(pos.x),floori(pos.z))

static func patch(c: Vector2i) -> String:
	for key in AREAS:
		if AREAS[key].has_point(c): return key
	return ""

func zone(c: Vector2i) -> String:
	if _protected.has(c): return ""
	var key := patch(c)
	# 坑南栈道、三层转运台、检修桥与梯井均为永久结构。只在北面的原土取样。
	if key=="crater" and (c.y>=56 or c.x<=51): return ""
	return key

static func start(key: String) -> int:
	return 5 if key=="crater" else 0

func depth(c: Vector2i) -> int:
	var key := patch(c)
	if key=="": return 0
	var n: int = data.beds[key].cut.get(c,start(key))
	for block: Vector3i in data.blocks:
		if block.x==c.x and block.z==c.y: n-=1
	return n

func loot(layer: int, roll: int) -> String:
	if layer<=4: return "巨型红薯" if roll<50 else ("发光蚯蚓" if roll<85 else "老坛酸菜")
	if layer<=10: return "钢块" if roll<35 else ("猫薄荷" if roll<60 else ("旧磁带" if roll<80 else "零件"))
	return "普通旧电池" if roll<35 else ("迷你陶俑" if roll<65 else "星砂")

func _add(id: String,n: int) -> void:
	book.state.bag[id] = book.state.bag.get(id,0)+n

func dig(origin: Vector2i,tool: String) -> Dictionary:
	var key := zone(origin)
	if key=="" or not TOOLS.has(tool) or depth(origin)>=BOTTOM[key]: return {}
	var bed: Dictionary = data.beds[key]
	var radius: int = TOOLS[tool][0]
	var layers: int = TOOLS[tool][1]
	var deepest := 0
	var count := 0
	var top := depth(origin)
	for x in range(origin.x-radius,origin.x+radius+1):
		for z in range(origin.y-radius,origin.y+radius+1):
			var c := Vector2i(x,z)
			if zone(c)!=key: continue
			var h := depth(c)
			# 整批共用一块截面，不能隔着未挖的土层掏空，更不能打穿更低的坑底。
			for level in range(top,top+layers):
				if h!=level or level>=BOTTOM[key]: continue
				var at := Vector3i(x,-h-1,z)
				if at in data.blocks:
					data.blocks.erase(at)
				else:
					deepest = maxi(deepest,h+1)
					bed.cut[c] = h+1
				count += 1
				h += 1
	if count==0: return {}
	var result := {"deep":deepest,"count":count,"amount":0,"loot":"","gift":false}
	if deepest==0 or tool=="A06": return result
	if key=="slope" and data.gifts<3:
		_add("任务薯",1)
		data.gifts+=1
		result.gift=true
	if bed.draws>=6: return result
	bed.draws+=1
	result.loot = loot(deepest,book.draw(100))
	result.amount = 2 if tool=="猫爪铲" and book.draw(100)<50 else 1
	_add(result.loot,result.amount)
	return result

func _occupied(b: Vector3i,feet: Vector3,bodies: Array,load_only: bool) -> bool:
	for p: Vector3 in [feet]+bodies:
		if absf(p.x-b.x-0.5)>=0.86 or absf(p.z-b.z-0.5)>=0.86: continue
		if load_only and absf(p.y-b.y-1)<0.15: return true
		if not load_only and p.y<b.y+1.04 and p.y+1.82>b.y: return true
	return false

func can_fill(c: Vector2i,feet: Vector3,bodies: Array) -> bool:
	var key := zone(c)
	if key=="": return false
	# 垫块只能接在整柱顶部。北桥下最后一米留空，不能把垫块穿进桥面。
	if key=="crater" and c.y<=54 and depth(c)<=1: return false
	return not _occupied(Vector3i(c.x,-depth(c),c.y),feet,bodies,false)

func fill(c: Vector2i,feet: Vector3,bodies: Array) -> bool:
	reclaimed=""
	if not can_fill(c,feet,bodies): return false
	var block := Vector3i(c.x,-depth(c),c.y)
	if data.blocks.size()>=LIMIT:
		var found := -1
		for i in data.blocks.size():
			var old: Vector3i = data.blocks[i]
			if old+Vector3i.UP==block or old+Vector3i.UP in data.blocks: continue
			if not _occupied(old,feet,bodies,true):
				found=i
				break
		if found<0: return false
		var old: Vector3i=data.blocks[found]
		reclaimed=patch(Vector2i(old.x,old.z))
		data.blocks.remove_at(found)
	data.blocks.append(block)
	return true

## 村日更替时，连覆盖在样区外沿的胶囊也须等到离区。
func refresh(feet: Vector3) -> Array:
	var changed := []
	for key in AREAS:
		if data.beds[key].day==book.state.day: continue
		if Rect2(AREAS[key]).grow(0.4).has_point(Vector2(feet.x,feet.z)): continue
		data.beds[key]=_fresh()
		for block: Vector3i in data.blocks.duplicate():
			if patch(Vector2i(block.x,block.z))==key: data.blocks.erase(block)
		changed.append(key)
	return changed
