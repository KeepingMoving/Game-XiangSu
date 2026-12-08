extends RefCounted

const Catalog = preload("res://wu_village/market/shop_catalog.gd")
const Errands = preload("res://wu_village/errands/village_errands.gd")
const START_MINUTE := 16 * 60
const LAST_CALL := 600.0
const STATION_CLOSE := 720.0
const DEADLINE := 900.0
const TICKET_PRICE := 50
const CANE_FINE := 200
const PAPER_REWARD := 30
const CARGO_REWARD := 40
const WORK_REWARD := 20

enum Paper { AVAILABLE, IN_HAND, DELIVERED }

var cash := 30
var debt: int:
	get:
		var total := 0
		for amount: int in _ledger.values():
			total += amount
		return total
var heat := 0
var ancestor_waiting := false
var elapsed := 0.0
var ticket := false
var carrying_cane := false
var has_sausage := false
var drink_seconds := 0.0
var paper := Paper.AVAILABLE
var reason: StringName = &""
var records: Array[StringName] = []
var incident_results: Dictionary[StringName, StringName] = {}
var good_deeds: Array[StringName] = []
var last_settlement: Dictionary[StringName, int] = {}
var errands := Errands.new()
var _ledger: Dictionary[StringName, int] = {}
var _cane_taken := false
var _warning_time := 0.0


func minute() -> int:
	return START_MINUTE + floori(elapsed / 6.0)


func advance(delta: float, warning_seconds := 10.0) -> StringName:
	if reason != &"":
		return &""
	var prior := elapsed
	elapsed = minf(elapsed + delta, DEADLINE)
	drink_seconds = maxf(0.0, drink_seconds - (elapsed - prior))
	if elapsed >= DEADLINE:
		reason = &"late"
		return reason
	var notice: StringName = &""
	if prior < STATION_CLOSE and elapsed >= STATION_CLOSE:
		notice = &"station_stopped"
	elif prior < LAST_CALL and elapsed >= LAST_CALL:
		notice = &"last_call"
	if heat == 1:
		_warning_time += delta
		if _warning_time >= warning_seconds:
			heat = 0
			return &"clear" if notice == &"" else notice
	return notice


func apply(action: StringName) -> StringName:
	if reason != &"":
		return &"finished"
	if Catalog.GOODS.has(action):
		return _buy_good(action)
	if Errands.CARGO_POINTS.has(action):
		return &"cargo_marked" if errands.mark_cargo(action) else &"point_repeat"
	if Errands.WORK_POINTS.has(action):
		return &"work_marked" if errands.mark_work(action) else &"point_repeat"
	match action:
		&"accept_papers":
			if paper != Paper.AVAILABLE:
				return &"unavailable"
			paper = Paper.IN_HAND
			return &"accepted"
		&"deliver":
			if paper != Paper.IN_HAND:
				return &"unavailable"
			paper = Paper.DELIVERED
			cash += PAPER_REWARD
			good_deeds.append(&"t01")
			return &"delivered"
		&"buy_ticket":
			if ticket:
				return &"has_ticket"
			if elapsed >= STATION_CLOSE:
				return &"station_closed"
			if cash < TICKET_PRICE:
				return &"no_money"
			cash -= TICKET_PRICE
			ticket = true
			return &"bought"
		&"board":
			return _board()
		&"apply_resident":
			var status := resident_status()
			if status == &"resident_eligible":
				reason = &"resident"
				return reason
			return status
		&"ancestor_apologize", &"ancestor_refuse":
			if not ancestor_waiting or heat < 4:
				return &"unavailable"
			ancestor_waiting = false
			incident_results[&"e10"] = action
			if action == &"ancestor_refuse":
				reason = &"ancestor_refused"
				return reason
			heat = 0
			return &"ancestor_apologized"
		&"take_cane":
			if _cane_taken or heat >= 2:
				return &"unavailable"
			_cane_taken = true
			carrying_cane = true
			_log_debt(&"e01", CANE_FINE)
			return &"cane_taken"
		&"take_water":
			if records.has(&"e02"):
				return &"water_already_taken"
			if heat >= 2:
				return &"busy"
			_log_debt(&"e02", Catalog.price(&"buy_water"))
			return &"water_taken"
		&"captured":
			if heat < 2:
				return &"unavailable"
			heat = 0
			return &"captured"
		&"escaped":
			if heat < 2:
				return &"unavailable"
			heat -= 1
			_warning_time = 0.0
			return &"search_again" if heat >= 2 else &"escaped"
		&"return_cane":
			if not carrying_cane or not has_debt(&"e01"):
				return &"unavailable"
			last_settlement.clear()
			_clear_bill(&"e01")
			heat = 0
			return &"cane_returned"
		&"pay_cane":
			return _pay_bill(&"e01", &"cane_paid")
		&"pay_water":
			return _pay_bill(&"e02", &"water_paid")
		&"surrender":
			if heat < 2:
				return &"unavailable"
			heat = 0
			return &"surrendered"
		&"accept_cargo":
			if heat >= 2:
				return &"busy"
			return &"cargo_accepted" if errands.begin_cargo() else &"unavailable"
		&"deliver_cargo":
			if heat >= 2:
				return &"busy"
			if errands.cargo != Errands.Cargo.ACTIVE:
				return &"unavailable"
			if not errands.finish_cargo():
				return &"cargo_incomplete"
			cash += CARGO_REWARD
			good_deeds.append(&"t02")
			return &"cargo_delivered"
		&"feed_dog":
			if good_deeds.has(&"t03"):
				return &"dog_already_fed"
			if not has_sausage:
				return &"no_sausage"
			has_sausage = false
			good_deeds.append(&"t03")
			return &"dog_fed"
		&"accept_work":
			return _start_cycle(Errands.Cycle.PAID)
		&"accept_duty":
			return _start_cycle(Errands.Cycle.DUTY)
		&"finish_work":
			return _finish_cycle()
		&"cancel_work":
			if errands.cycle == Errands.Cycle.NONE:
				return &"unavailable"
			errands.clear_cycle()
			return &"work_cancelled"
	return &"unavailable"


func add_attention(amount: int) -> void:
	if reason != &"":
		return
	heat = mini(4, heat + amount)
	_warning_time = 0.0


func remember_incident(id: StringName) -> bool:
	if records.has(id) or reason != &"":
		return false
	records.append(id)
	return true


func resident_status() -> StringName:
	for deed: StringName in [&"t01", &"t02", &"t03"]:
		if not good_deeds.has(deed):
			return &"resident_needs_deeds"
	if debt > 0:
		return &"has_debt"
	if heat > 0:
		return &"has_heat"
	return &"resident_eligible"


func has_debt(id: StringName) -> bool:
	return _ledger.has(id)


func _log_debt(id: StringName, amount: int) -> void:
	_ledger[id] = amount
	add_attention(2)
	remember_incident(id)


func _buy_good(action: StringName) -> StringName:
	if heat >= 2:
		return &"busy"
	if action == &"buy_sausage":
		if has_sausage:
			return &"already_has_sausage"
		if good_deeds.has(&"t03"):
			return &"dog_already_fed"
	var price := Catalog.price(action)
	if cash < price:
		return &"no_money"
	cash -= price
	if action == &"buy_sausage":
		has_sausage = true
	elif action == &"buy_drink":
		drink_seconds = Catalog.DRINK_SECONDS
	return Catalog.GOODS[action]["result"]


func _pay_bill(id: StringName, result: StringName) -> StringName:
	if heat >= 2:
		return &"busy"
	if not has_debt(id):
		return &"unavailable"
	var amount: int = _ledger[id]
	if cash < amount:
		return &"no_money"
	cash -= amount
	last_settlement.clear()
	_clear_bill(id)
	return result


func _clear_bill(id: StringName) -> void:
	if not has_debt(id):
		return
	last_settlement[id] = _ledger[id]
	_ledger.erase(id)
	if id == &"e01":
		carrying_cane = false


func _start_cycle(kind: Errands.Cycle) -> StringName:
	if errands.cycle != Errands.Cycle.NONE:
		return &"cycle_in_progress"
	if kind == Errands.Cycle.PAID and debt > 0:
		return &"work_has_debt"
	if heat >= 2:
		return &"busy"
	if kind == Errands.Cycle.DUTY and debt == 0:
		return &"unavailable"
	var accounts: Array[StringName] = []
	accounts.assign(_ledger.keys())
	errands.begin_cycle(kind, accounts)
	return &"work_accepted" if kind == Errands.Cycle.PAID else &"duty_accepted"


func _finish_cycle() -> StringName:
	if errands.cycle == Errands.Cycle.NONE:
		return &"unavailable"
	if heat >= 2:
		return &"busy"
	if not errands.work_ready():
		return &"work_incomplete"
	var kind := errands.cycle
	var accounts := errands.duty_accounts()
	errands.clear_cycle()
	if kind == Errands.Cycle.PAID:
		cash += WORK_REWARD
		return &"work_paid"
	last_settlement.clear()
	for id: StringName in accounts:
		_clear_bill(id)
	heat = 0
	return &"duty_completed"


func _board() -> StringName:
	if elapsed >= STATION_CLOSE:
		return &"station_closed"
	if not ticket:
		return &"no_ticket"
	if debt > 0:
		return &"has_debt"
	if heat > 0:
		return &"has_heat"
	reason = &"left"
	return reason
