extends Control
## 32 × 32 inventory plates. Pouch colours and the gold diamond follow Garden.LotBag.
const Paper = preload("press_inks.gd")
const DYES := {
	"k":"3e3627", "r":"b3261e", "d":"7e201b", "s":"dd3623", "a":"f65430",
	"p":"ff9160", "g":"ffc944", "y":"fff194", "b":"ac571c", "w":"fffae1",
	"o":"e39e45", "t":"ae6834", "u":"744632", "n":"53352b", "l":"ffd480",
	"i":"d8ece2", "c":"9ab3af", "e":"6d848a", "m":"485663", "z":"263539",
	"f":"ffdeac", "h":"f9b574", "v":"da7b48", "j":"ac472e"
}
const PLATES := {
	"starter":[
		"...............kkk..............",
		"..............kgrgk.............",
		"...........kkkgygk.kkk..........",
		".........kkpssrgrkkappk.........",
		".........kpasssrdaasrdk.........",
		".........kasssrdrsrddk..........",
		"..........kssrdrsrdkk...........",
		".........kyyyyygggggk...........",
		".........kggggggbgbbk...........",
		"........kappasrargygrk..........",
		".......kpaasrrsrgkyggbk.........",
		"......kppassssssdkgkdddk........",
		".....kpassssssssrdkbkrrdk.......",
		".....kapssssgssssrdkgrrdk.......",
		"....kpaaassgygssssrdkgrddk......",
		"....kpasssgyyygssssrdkbddk......",
		"....kasssgyygyygsssrdrbddk......",
		"...kpsssgyygrgyygsssrdrdddk.....",
		"...kassgyygsssgyygssrdrdddk.....",
		"...kasssgggsrggggsssrdrdddk.....",
		"...kassssgggggggssssrrddddk.....",
		"...ksssssrgggggssssrrrddddk.....",
		"....ksssssrbgbssssrrrrdddk......",
		"....krsssssrbrsssrrrrrdddk......",
		"....kdrrsssssssrrrrrdddddk......",
		".....kddrrrrrrrrrrddddddk.......",
		"......kkddddddddddddddkk........",
		"........kkkkkkkkkkkkkk.........."
	],
	"shovel":[
		".....................zzzz.......",
		"....................zooolz......",
		"...................zoztuolz.....",
		"..................zoz.zutolz....",
		"..................ztz..zutolz...",
		"..................ztz...zutoz...",
		"..................ztuz...zutz...",
		"..................zotuz..ztz....",
		".................zolotuzztz.....",
		"................zolotuzzzz......",
		"...............zolotuz..........",
		"..............zolotuz...........",
		".............zolotuz............",
		"............zolotuz.............",
		".......zz..ziietuz..............",
		"......ziizziccemz...............",
		".....ziieziicemz................",
		"....ziicciccemz.................",
		"...ziicciicemeez................",
		"..ziicciicemcceez...............",
		"..ziccicemccicceez..............",
		"..zicccemcciceezmz..............",
		"..zecccccicceezmz...............",
		"..zmccctccceezmz................",
		"...zeccuccceemz.................",
		"...zzecctceemz..................",
		"....zzeeeezz....................",
		"......zzzz......................"
	],
	"ice_pop":[
		"...............kkkk.............",
		".............kkwwwfkk...........",
		"...........kkwwwfffffkk.........",
		".........kkwwwfffffffffkk.......",
		"........kwwwfffffffffffhvk......",
		"........kwwffffffwwffhhhvk......",
		"........kffffffffffhhvvjvk......",
		"........kwffffffhhvvvjrrvk......",
		"........kwwfffhhvvvjrrjjvk......",
		"........kfffhhvvvjrrjjvvhk......",
		"........kahhvvvjrrjjvvhffk......",
		"........khavvjrrjjvvhfffhk......",
		"........kfhajrjjvvhfffhhvk......",
		"........kwfhajvvhfffhhvvjk......",
		"........kwffvahfffhhvvjjrk......",
		"........kffffhhfhhvvjjrrrk......",
		"........khfffhhhvvjjrrrddk......",
		"........kvhhhvvvjjrrrdddk.......",
		".........kjvvvjjrrrdddkk........",
		"..........kkjjrrrdddkk..........",
		"............kkddddkk............",
		".............kookk..............",
		".............klotk..............",
		".............klotk..............",
		".............klotk..............",
		".............klotk..............",
		".............kook...............",
		"..............kk................"
	]
}
var kind := "":
	set(value):
		kind = value
		queue_redraw()
var selected := false:
	set(value):
		selected = value
		queue_redraw()

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE

func _draw() -> void:
	if selected:
		draw_rect(Rect2(Vector2.ZERO, size), Paper.GOLD)
		var unit := clampf(floorf(size.x / 22.0), 2, 4)
		for point: Vector2 in [Vector2.ZERO, Vector2(size.x,0), Vector2(0,size.y), size]:
			var inward := (size * 0.5 - point).sign()
			draw_rect(Rect2(point, inward * Vector2(4,1) * unit).abs(), Paper.RED)
			draw_rect(Rect2(point, inward * Vector2(1,4) * unit).abs(), Paper.RED)
		for k in 3:
			draw_rect(Rect2(size.x*0.5 - (k+0.5)*unit, size.y-(3-k)*unit, (2*k+1)*unit,unit),Paper.RED)
	if not PLATES.has(kind):
		return
	var plate: Array = PLATES[kind]
	var pitch := minf(size.x, size.y) / 38.0
	var origin := (size - Vector2(32, 29) * pitch) * 0.5
	draw_rect(Rect2(origin + Vector2(5,26)*pitch, Vector2(22,2)*pitch), Color("33291924"))
	draw_rect(Rect2(origin + Vector2(9,27)*pitch, Vector2(13,2)*pitch), Color("33291924"))
	for y: int in plate.size():
		for x: int in plate[y].length():
			var key: String = plate[y][x]
			if key != ".":
				var start := origin + Vector2(x,y)*pitch
				var end := start + Vector2.ONE*pitch
				draw_rect(Rect2(start.round(), end.round()-start.round()), Color(DYES[key]))
