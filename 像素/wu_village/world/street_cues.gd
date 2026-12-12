extends RefCounted
## A single guide label, anchored to the real target. It can point off-screen.
const ACTIONS := {"talk":"交谈","door":"扶住","reach":"伸手接","claim":"摸签，领锹",
	"align":"请大爷扶正","left":"摇左边","right":"摇右边","wedge":"插下木楔","reset":"拉复位绳","freight":"看磅单"}
const TITLES := {"talk":"吴大爷","claim":"槐树下的红袋","align":"浅沟","left":"手摇轮","wedge":"白圈"}
const HINTS := {"talk":"走近大爷，按 E 开口","claim":"找老槐树上垂下的红布袋","align":"靠近沟里的钢卷，按 G 请大爷扶正",
	"left":"转到摇轮前，对着左把手按 E","wedge":"走到白圈旁，等钢卷停稳后按 E"}

func objective(s: Dictionary) -> String:
	if s.phase == "completed": return ""
	if not s.fallen or s.phase == "ready": return "talk"
	if s.phase == "active" and s.starter == "": return "claim"
	if s.parked: return "talk"
	if not s.aligned: return "align"
	if s.notch < 3: return "left"
	return "wedge"

func show(world, points: Dictionary, s: Dictionary, active: float, idle: float) -> void:
	var id: String = world.focus.chosen
	var objective_id := objective(s)
	var cue := ""
	var footer := ""
	if id != "":
		var text: String = ACTIONS[id]
		if id == "talk" and s.phase == "ready": text = "找吴大爷交差"
		if id == "talk" and s.phase == "completed": text = "看看收据"
		if id == "wedge" and not world.coil.gate.ready_to_wedge(): text = "等钢卷停稳…"
		cue = ("G" if id == "align" else "E") + "     " + text
		if world.focus.nearby.size() > 1:
			footer = "滚轮切换目标"
	elif active < 9 and not s.fallen:
		footer = "WASD  走动     鼠标  看四周     E  互动     V  看目标     Tab  物资账     Esc  菜单"
	elif s.phase == "completed":
		footer = "晨练结束    ·    Esc  另开一局或退出"
	if id == "" and s.phase in ["active","ready"]: footer = "V  看向目标"
	if idle > 20 and objective_id != "":
		footer = HINTS[objective_id]
		if world.focus.nearby.size() > 1: footer += "    ·    滚轮切换"
	var label := ""
	var target := Vector3.ZERO
	if points.has(objective_id) and id != objective_id:
		target = points[objective_id]
		if idle > 17 or s.phase in ["ready","active"] or (s.phase == "available" and active > 4):
			label = TITLES[objective_id]
			if objective_id == "talk" and not s.fallen and idle < 12:
				label = "帮我扶一下！"
		target.y += 1.03
	world.hud.point(world.player.camera,target,label)
	var lift := 0.75 if id == "talk" else (0.81 if id == "reach" or id == "align" else 0.24)
	world.hud.indicate(world.player.camera, points.get(id,Vector3.ZERO) + Vector3.UP*lift, id != "")
	if world.coil.is_obstructed():
		if id != "reset": cue = "请让开轨道"
		footer = "走到轨道外，钢卷会接着滚动"
	elif world.coil.moving and id in ["left","right"]:
		cue = "钢卷滚动中…"
	world.hud.prompt(cue,footer)
