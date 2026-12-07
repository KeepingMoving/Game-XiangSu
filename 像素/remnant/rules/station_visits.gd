extends RefCounted

const DESCRIPTIONS := {"armored":"披甲","anti_light":"抗辉","fire_resist":"焦壳","sound":"寻声",
	"route":"封径","hoard":"护藏","gate":"守门","patrol":"守备"}
const PERIOD := [120.0,100.0,80.0]
const DARK := [20.0,25.0,30.0]
const HOLD := [25.0,30.0,40.0]
const BOUNTY := [1200,1440,1680]
const JOURNAL := {
	"J_BR_001":"入站 · 铜树所立之处，活物未必活，旧物未必旧。",
	"J_BR_002":"发现人偶 · 假人多了一双脚印，便不必再当它是假人。弱点尚待验证。",
	"J_BR_003":"验证光照 · 灯下慢，不等于灯下死。切莫背身。",
	"J_BR_004":"面具破碎 · 面具先碎，身自倒。",
	"J_BR_005":"傩面犬 · 一声响，三条腿从来不够跑。",
	"J_BR_006":"重甲铜盾 · 前门不好进，绕到背后去。",
	"J_BR_007":"稳定锚 · 这是稳定锚电池，不是手电电池。——阿璃",
	"J_BR_008":"留形 · 程家人不是死不了，只是死得比别人慢。",
	"J_BR_009":"戒备 · 旧地重游，切勿走旧路。里面的东西比你记性好。",
	"J_BR_010":"拒客 · 一回生，二回熟，三回它就认识你了。",
	"J_BR_011":"家书与陶鸟 · 不值钱。别卖。有人等了它一辈子。",
	"J_BR_012":"保管者 · ……所托之物，归来可赎……",
	"J_BR_013":"车站封印 · 这一页，总算可以翻过去了。",
	"J_BR_014":"归器临界 · 若能回家，先回家。别学我。"
}

static func choose(stats: Dictionary, extracted: bool, seed_value: int, old: Array, count: int) -> Array:
	var moving := float(stats.get("move_seconds",0))
	var fighting := float(stats.get("combat_seconds",0))
	var taken := float(stats.get("damage",0))
	var scores := {
		"armored": float(stats.get("shot",0))/15.0 if fighting > 0 else 0.0,
		"anti_light": float(stats.get("light_seconds",0))/30.0,
		"fire_resist": float(stats.get("fire_damage",0))/maxf(1.0,taken)/0.5 if fighting >= 5.0 and taken >= 20 else 0.0,
		"sound": float(stats.get("crouch_seconds",0))/maxf(1.0,moving)/0.65 if moving >= 60 else 0.0,
		"route": float(stats.get("shortcut",0))/3.0,
		"hoard": float(stats.get("outer_loot",0))/3.0,
		"gate": 1.0 if extracted else 0.0
	}
	var choices: Array = scores.keys().filter(func(key): return scores[key] >= 1.0)
	choices.sort_custom(func(a,b):
		if scores[a] != scores[b]: return scores[a] > scores[b]
		return absi(hash(str(a)+str(seed_value))) < absi(hash(str(b)+str(seed_value)))
	)
	if choices.is_empty(): choices.append("patrol")
	for previous in old:
		if not choices.has(previous): choices.append(previous)
	return choices.slice(0, count)
