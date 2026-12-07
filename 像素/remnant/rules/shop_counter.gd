extends RefCounted

const Items=preload("res://remnant/rules/field_items.gd")
const ARTIFACT_NAMES := {"fire":"火蜥蜴胸针","jade":"阴阳镇魂玉","compass":"引力罗盘"}
const REPAIR_COST := 360
const KIT_COST := 96

static func trade(p: Dictionary, action: String, item_id: String) -> String:
	for index in range(p.stock.size()):
		var item: Dictionary=p.stock[index]
		if item_id!="" and item.id!=item_id: continue
		if action=="appraise":
			if item.known: continue
			Items.appraise(item)
			return "鉴定完成 · %s，估价 %d 元" % [item.label,item.value]
		if not item.known: continue
		match action:
			"exhibit":
				if p.display.size()>=6: return "展柜已满"
				if p.display.any(func(other):return other.kind==item.kind): continue
				p.display.append(item)
			"sell","market":
				if int(item.value)<=0 or item.kind in ["jade","compass"]:
					if item_id!="": return "此物为证据或装备，不能出售"
					continue
				var price:=roundi(int(item.value)*(1.2 if action=="market" else 1.0))
				p.money=int(p.money)+price
				p.stock.remove_at(index)
				return "已售出%s · +%d 元" % [item.label,price]
			"donate":
				if item.kind in ["jade","compass"]: continue
				p.reputation=int(p.reputation)+maxi(1,int(item.relief)*2)
			_: return "未知的处理方式"
		p.stock.remove_at(index)
		return "已陈列 · %s" % item.label if action=="exhibit" else "已向界安署提交 · %s" % item.label
	return "没有符合条件的旧物"

static func repair(p: Dictionary, id: String) -> String:
	if p.broken_artifacts.is_empty(): return "当前没有需要修复的锦囊奇物"
	if id.is_empty(): id=str(p.broken_artifacts[0])
	if not p.broken_artifacts.has(id): return "该奇物尚完好"
	if int(p.money)<REPAIR_COST: return "修复需要 %d 元，可以先出售旧物；无奇物也可走首关两条路线" % REPAIR_COST
	p.money=int(p.money)-REPAIR_COST
	p.broken_artifacts.erase(id)
	return "已修复%s · −%d 元" % [ARTIFACT_NAMES.get(id,id),REPAIR_COST]

static func buy_kit(p: Dictionary) -> String:
	if int(p.kit)>0 or p.relief_kit:return "下一次行动的额外弹药已备好"
	if int(p.money)<KIT_COST:return "额外 12 发左轮弹需要 %d 元" % KIT_COST
	p.money=int(p.money)-KIT_COST
	p.kit=1
	return "已为下一次行动补充左轮弹 12 发"

static func aid(p: Dictionary) -> String:
	if int(p.relief_claim_day)==int(p.day) or int(p.money)>=KIT_COST or int(p.loaded_rounds)+int(p.reserve_rounds)>=12 or int(p.kit)>0:
		return "基础救济供缺少现金和可用弹药时领取"
	p.relief_claim_day=int(p.day)
	p.relief_kit=true
	return "周大炮留下最低整备包：下次行动补给十二发左轮弹和一条绷带"
