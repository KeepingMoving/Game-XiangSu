extends RefCounted

const DRINK_SECONDS := 15.0
const GOODS := {
	&"buy_water": {
		"title": "普通矿泉水", "price": 1, "result": &"water_bought",
		"description": "经检验，本品确实普通。购买后立即饮用。",
	},
	&"buy_sausage": {
		"title": "大黄同款火腿肠", "price": 5, "result": &"sausage_bought",
		"description": "吴姨建议拿去狗窝。一次可带一份，喂完记一件善举。",
	},
	&"buy_drink": {
		"title": "村民运动饮料", "price": 15, "result": &"drink_bought",
		"description": "购买时饮用，15 秒内移速可达 10 m/s。再次饮用会重新计时。",
	},
}


static func price(action: StringName) -> int:
	return GOODS[action]["price"]
