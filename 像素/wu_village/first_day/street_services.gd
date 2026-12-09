extends RefCounted

const Profile = preload("res://wu_village/profile/village_profile.gd")

var _profile: Profile
var _counter: Vector3
var _dye: Vector3
var _tea: Vector3
var _printed := false
var _cups := 0


func _init(profile: Profile, districts: Node3D) -> void:
	_profile = profile
	_counter = districts.get_node("TicketCounter").global_position
	_dye = districts.get_node("DyeCounter").global_position
	_tea = districts.get_node("TeaCounter").global_position


func hint(at: Vector3) -> String:
	if at.distance_squared_to(_counter) < 5.3:
		return "查看通票" if _profile.market_pass else "买商街通票"
	if _profile.market_pass:
		if at.distance_squared_to(_dye) < 5.3:
			return "看青花票" if _printed else "拓印青花票"
		if at.distance_squared_to(_tea) < 5.3:
			return "坐下听茶"
	return ""


func visit(at: Vector3) -> String:
	if at.distance_squared_to(_counter) < 5.3:
		if _profile.market_pass:
			return "你的通票盖过章了，进南边门楼就行。堤上的工地还封着。"
		if _profile.buy_market_pass():
			return "票婶收下一枚村券，给你盖了通行章。“下回也认这个章。”"
		return "商街通票要一枚村券。帮豆角正路牌、替大爷耕田，或到北河收起第一竿，都能挣一枚。"
	if _profile.market_pass and at.distance_squared_to(_dye) < 5.3:
		if _printed:
			return "票背晾干了，三盏小茶杯围着一只猫爪。这一张归你。"
		_printed = true
		return "你把票背压在青花板上。揭纸时，花瓣里多了一枚刚踩上去的猫爪印。"
	if _profile.market_pass and at.distance_squared_to(_tea) < 5.3:
		var tales := ["老板把三盏茶倒成两盏，说第三盏寄给昨天。你尝了一口，有股炒米香。",
				"隔壁染坊托你带句话：门票背面留白，正好拓一朵青花。", "壶盖响了两声。老板给你续水，朝封堤的白牌努努嘴：“买票也别往那儿走。”"]
		var tale: String = tales[_cups % tales.size()]
		_cups += 1
		return tale
	return ""


func notes() -> String:
	var ticket := "商店街通票已盖章" if _profile.market_pass else "南路门楼外 · 一枚村券换商店街通票"
	var print_note := "；票背已拓青花" if _printed else ""
	return "村券 %d 枚  ·  %s%s" % [_profile.vouchers, ticket, print_note]
