extends RefCounted

const Rules = preload("res://wu_village/session/village_run.gd")
const Panels = preload("res://wu_village/ui/local_life_panels.gd")


func run(tests: SceneTree) -> void:
	_market(tests)
	_cargo_and_dog(tests)
	_work(tests)
	_debt_snapshot(tests)


func _market(t: SceneTree) -> void:
	var game: RefCounted = Rules.new()
	if game.apply(&"buy_water") != &"water_bought":
		t.check(false, "M2-E01 purchase water at the quoted price")
		return
	t.check(game.cash == 29 and game.drink_seconds == 0.0, "M2-E01 water costs one without a buff")
	t.check(game.apply(&"buy_sausage") == &"sausage_bought" and game.cash == 24
		and game.has_sausage, "M2-E01 sausage costs five and stays in hand")
	t.check(game.apply(&"buy_sausage") == &"already_has_sausage" and game.cash == 24, "M2-E01 max one sausage")
	t.check(game.apply(&"buy_drink") == &"drink_bought" and game.cash == 9 and game.drink_seconds == 15.0,
		"M2-E01 drink price and duration")
	game.advance(4.0)
	t.check(game.drink_seconds == 11.0 and game.apply(&"buy_drink") == &"no_money"
		and game.drink_seconds == 11.0 and game.cash == 9, "M2-E01 failed purchase leaves active drink unchanged")
	game.advance(11.0)
	t.check(game.drink_seconds == 0.0, "M2-E01 drink expires on effective time")
	var refresh: RefCounted = Rules.new()
	refresh.apply(&"buy_drink")
	refresh.advance(7.0)
	refresh.apply(&"buy_drink")
	t.check(refresh.drink_seconds == 15.0 and refresh.cash == 0
		and refresh.apply(&"buy_water") == &"no_money", "M2-E01 second drink refreshes and zero cannot buy")
	var owed: RefCounted = Rules.new()
	t.check(owed.apply(&"take_water") == &"water_taken" and owed.cash == 30 and owed.debt == 1
		and owed.heat == 2 and owed.records == [&"e02"], "M2-E02 exact single ledger entry")
	t.check(owed.apply(&"take_water") == &"water_already_taken" and owed.debt == 1 and owed.heat == 2,
		"M2-E02 repeat is inert")
	t.check(owed.apply(&"pay_water") == &"busy", "M2-E02 shop cannot take payment mid-pursuit")
	owed.ticket = true
	var refused: StringName = owed.apply(&"board")
	var note := Panels.feedback(refused, owed, &"board")
	t.check(refused == &"has_debt" and note.size() == 2 and "水" in str(note[1]) and "甘蔗" not in str(note[1]),
		"M2-E03 water-only station refusal names the correct bill and its remedy")
	owed.apply(&"escaped")
	t.check(owed.apply(&"take_cane") == &"cane_taken" and owed.heat == 3 and owed.debt == 201,
		"M2-E02 second incident adds two stars and independent debt")
	t.check(owed.apply(&"escaped") == &"search_again" and owed.heat == 2 and owed.debt == 201,
		"M2-E02 three stars require the second search")
	owed.apply(&"captured")
	t.check(owed.apply(&"return_cane") == &"cane_returned" and owed.debt == 1
		and owed.records.size() == 2 and owed.last_settlement.get(&"e01", 0) == 200,
		"M2-E03 cane apology leaves the water bill")
	t.check(owed.apply(&"pay_water") == &"water_paid" and owed.debt == 0 and owed.cash == 29
		and owed.last_settlement.get(&"e02", 0) == 1, "M2-E02 itemized settlement")
	t.check(owed.apply(&"take_water") == &"water_already_taken", "M2-E02 cannot take another after repayment")
	var payer: RefCounted = Rules.new()
	payer.apply(&"take_cane")
	payer.apply(&"surrender")
	t.check(payer.apply(&"pay_cane") == &"no_money" and payer.debt == 200 and payer.carrying_cane,
		"M2-E03 cannot pay 200 with only 30")
	payer.cash = 210
	t.check(payer.apply(&"pay_cane") == &"cane_paid" and payer.cash == 10 and payer.debt == 0
		and not payer.carrying_cane, "M2-E03 paying the cane bill also returns the item")


func _cargo_and_dog(t: SceneTree) -> void:
	var game: RefCounted = Rules.new()
	if game.apply(&"accept_cargo") != &"cargo_accepted":
		t.check(false, "M2-T01 begin a cargo job")
		return
	t.check(game.apply(&"deliver_cargo") == &"cargo_incomplete", "M2-T01 early return has no reward")
	t.check(game.apply(&"cargo_a") == &"cargo_marked" and game.apply(&"cargo_a") == &"point_repeat"
		and game.cash == 30, "M2-T01 first box cannot count twice")
	t.check(game.apply(&"cargo_b") == &"cargo_marked" and game.apply(&"deliver_cargo") == &"cargo_delivered"
		and game.apply(&"deliver_cargo") == &"unavailable" and game.cash == 70, "M2-T01 both boxes produce exactly 40")
	t.check(game.apply(&"feed_dog") == &"no_sausage", "M2-T01 no feeding without food")
	game.apply(&"buy_sausage")
	t.check(game.apply(&"feed_dog") == &"dog_fed" and not game.has_sausage and game.cash == 65
		and game.apply(&"feed_dog") == &"dog_already_fed", "M2-T01 one treat and no cash reward")
	game.apply(&"accept_papers")
	game.apply(&"deliver")
	t.check(game.good_deeds.size() == 3 and &"t01" in game.good_deeds and &"t02" in game.good_deeds
		and &"t03" in game.good_deeds, "M2-T01 three independent good deeds")


func _work(t: SceneTree) -> void:
	var game: RefCounted = Rules.new()
	game.cash = 0
	if game.apply(&"accept_work") != &"work_accepted":
		t.check(false, "M2-T02 accept a paid loop with no cash")
		return
	t.check(game.apply(&"finish_work") == &"work_incomplete", "M2-T02 early work report refused")
	t.check(game.apply(&"work_a") == &"work_marked" and game.apply(&"work_a") == &"point_repeat"
		and game.apply(&"cancel_work") == &"work_cancelled" and game.cash == 0,
		"M2-T02 one marker and cancellation do not pay")
	for round_index in range(3):
		t.check(game.apply(&"accept_work") == &"work_accepted", "M2-T02 repeat loop")
		_visit_all(game)
		t.check(game.apply(&"finish_work") == &"work_paid" and game.cash == 20 * (round_index + 1)
			and game.good_deeds.is_empty(), "M2-T02 no duplicate or good deed from routine work")
	t.check(game.apply(&"buy_ticket") == &"bought" and game.apply(&"board") == &"left",
		"M2-T02 zero-wallet player can leave")
	var shopper: RefCounted = Rules.new()
	shopper.apply(&"buy_drink")
	shopper.apply(&"buy_drink")
	shopper.apply(&"accept_papers")
	var delivery: StringName = shopper.apply(&"deliver")
	var delivered_note := Panels.feedback(delivery, shopper, &"deliver")
	var ticket_note := Panels.feedback(shopper.apply(&"buy_ticket"), shopper, &"buy_ticket")
	t.check(shopper.cash == 30 and delivered_note.size() == 2 and "零工" in str(delivered_note[1])
		and ticket_note.size() == 2 and "零工" in str(ticket_note[1]),
		"M2-T02 post-shopping paper route directs a traveler to a real source of more cash")


func _debt_snapshot(t: SceneTree) -> void:
	var game: RefCounted = Rules.new()
	game.apply(&"accept_work")
	game.apply(&"work_b")
	game.apply(&"take_cane")
	if game.apply(&"surrender") != &"surrendered":
		t.check(false, "M2-T03 surrender leaves the debt available for work")
		return
	t.check(game.apply(&"accept_duty") == &"cycle_in_progress", "M2-T03 one village job at a time")
	game.apply(&"cancel_work")
	t.check(game.apply(&"accept_work") == &"work_has_debt" and game.apply(&"accept_duty") == &"duty_accepted",
		"M2-T03 switch from cancelled paid job to restitution")
	t.check(game.apply(&"work_b") == &"work_marked", "M2-T03 cancelled marker does not carry over")
	game.apply(&"take_water")
	game.apply(&"surrender")
	_visit_all(game)
	t.check(game.apply(&"finish_work") == &"duty_completed" and game.debt == 1 and not game.carrying_cane
		and game.cash == 30 and game.good_deeds.is_empty() and game.last_settlement.get(&"e01", 0) == 200
		and not game.last_settlement.has(&"e02"), "M2-T03 new water debt survives old work order")
	var reset: RefCounted = Rules.new()
	t.check(reset.debt == 0 and reset.drink_seconds == 0.0 and not reset.has_sausage
		and reset.good_deeds.is_empty() and reset.apply(&"finish_work") == &"unavailable",
		"M2-T03 new run resets life state")


func _visit_all(game: RefCounted) -> void:
	for id: StringName in [&"work_a", &"work_b", &"work_c"]:
		game.apply(id)
