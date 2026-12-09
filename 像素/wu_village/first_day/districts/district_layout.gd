extends RefCounted

const VillageMap := preload("res://wu_village/world/village_map.gd")
const CORE := VillageMap.MAX_BOUNDS
const EXTENSION := Rect2(-124, 18, 248, 230)
const WORKS := Rect2(72, 186, 52, 62)
const MARKET_START := 46.0
const FONT := preload("res://wu_village/ui/village_font.tres")
# Entries give the editable local shop model, sign, footprint centre and entrance heading.
const SHOPS := [
	[&"dye", "青布染坊", Vector2(-13,61), 90.0],
	[&"noodle", "两瓢面馆", Vector2(13,59), -90.0],
	[&"forge", "吴记铁铺", Vector2(-13,84), 90.0],
	[&"tea", "三盏茶楼", Vector2(13,82), -90.0],
	[&"dye", "西圩晒布场", Vector2(-84,132), 90.0],
	[&"forge", "田边修具铺", Vector2(81,119), -90.0],
	[&"mill", "南圩风车磨坊", Vector2(11,199), -90.0],
	[&"tea", "梨园歇脚亭", Vector2(-99,201), 90.0],
	[&"mill", "水车老库", Vector2(87,209), 0.0],
]
const ROADS := [
	Rect2(-4,18,8,219), Rect2(-111,69,220,6), Rect2(-107,133,214,5),
	Rect2(-105,196,207,5), Rect2(-100,70,5,159), Rect2(95,58,5,163),
	Rect2(-63,75,3,121), Rect2(50,75,3,121), Rect2(-99,225,102,4),
]


static func at_shop(entry: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(entry[3]))), Vector3(entry[2].x,0,entry[2].y))


static func cottage_centres() -> Array[Vector2]:
	return [Vector2(-83,60), Vector2(-66,62), Vector2(-46,82), Vector2(-33,60),
			Vector2(39,63), Vector2(67,84), Vector2(88,60), Vector2(107,81),
			Vector2(-88,147), Vector2(-71,147), Vector2(-41,123), Vector2(31,146),
			Vector2(68,148), Vector2(108,147), Vector2(-80,210), Vector2(-32,210),
			Vector2(32,185), Vector2(55,210), Vector2(31,229), Vector2(-18,235)]
