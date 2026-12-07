extends RefCounted

const FINDS := {
	"BR01": ["无名女子的铜簪", "一枚带有磨痕的旧簪", 1, 120, 1, 2, 0.3],
	"BR02": ["缺了一角的陶鸟", "有小小指印的陶玩具", 1, 80, 2, 1, 0.5],
	"BR03": ["刻痕青铜铃", "残留异响的旧铃", 1, 180, 1, 2, 0.8],
	"BR04": ["半封未寄的家书", "夹层里一封未启的信", 3, 60, 1, 1, 0.1],
	"BR05": ["失落祭司的铜像", "空心祭司小像", 3, 850, 2, 3, 3.5],
	"BR06": ["青铜祭祀面具残片", "残损的青铜面片", 3, 650, 2, 2, 2.4],
	"BR07": ["神树残枝", "仍有余温的铜枝", 5, 1500, 3, 2, 3.8],
	"BR08": ["保管者铭片", "留着当票纹的铭片", 3, 0, 1, 1, 0.2],
	"jade": ["阴阳镇魂玉", "系着红绳的裂玉", 3, 680, 1, 1, 0.4],
	"compass": ["引力罗盘", "不停转动的金属盘", 3, 690, 2, 1, 0.9],
	"training": ["旧铺瓷碟", "待清洗的旧货", 0, 85, 2, 1, 0.4]
}
const GRID := Vector2i(6, 5)
const ALIASES := {"curio":"BR01","toy":"BR02","bell":"BR03","pack":"BR04","chest":"BR05",
	"cache":"BR06","sun":"BR07","evidence":"BR08","token":"station_key","backup_exit":"shaft2",
	"backup_power":"backup","death_bag":"corpse","altar_supply":"boss_supply","jade":"artifact_jade","compass":"artifact_compass"}

static func canonical(marker: String) -> String:
	return ALIASES.get(marker, marker)

static func find_item(kind: String, run_id: int) -> Dictionary:
	var def: Array = FINDS[kind]
	return {"id":"%s:%d" % [kind,run_id], "kind":kind, "collection_id":kind, "label":def[1],
		"value":def[3],"relief":def[2],"width":def[4],"height":def[5],"weight":def[6],
		"slots":int(def[4])*int(def[5]),"known":false,"x":-1,"y":-1}

static func appraise(item: Dictionary) -> void:
	item.label = FINDS[item.kind][0]
	item.known = true

static func can_fit(bag: Array, x: int, y: int, width: int, height: int, except_id := "") -> bool:
	if x < 0 or y < 0 or x + width > GRID.x or y + height > GRID.y:
		return false
	var area := Rect2i(x,y,width,height)
	for other: Dictionary in bag:
		if str(other.id) != except_id and area.intersects(Rect2i(other.x,other.y,other.width,other.height)):
			return false
	return true

static func insert(bag: Array, item: Dictionary) -> bool:
	for rotated in [false,true]:
		var w: int = item.height if rotated else item.width
		var h: int = item.width if rotated else item.height
		for y in range(GRID.y-h+1):
			for x in range(GRID.x-w+1):
				if can_fit(bag,x,y,w,h):
					item.merge({"x":x,"y":y,"width":w,"height":h},true)
					bag.append(item)
					return true
	return false

static func rotate(bag: Array, id: String) -> bool:
	for item: Dictionary in bag:
		if str(item.id) == id and can_fit(bag,item.x,item.y,item.height,item.width,id):
			var w: int = item.width
			item.width = item.height
			item.height = w
			return true
	return false
