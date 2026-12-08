extends RefCounted

const START_MINUTE := 16 * 60
const LAST_CALL := 600.0
const STATION_CLOSE := 720.0
const DEADLINE := 900.0
const TICKET_PRICE := 50
const CANE_FINE := 200
const PAPER_REWARD := 30

enum Paper { AVAILABLE, IN_HAND, DELIVERED }

var cash := 30
var debt: int:
	get:
		var total := 0
		for amount: int in _ledger.values():
			total += amount
		return total
var heat := 0
var elapsed := 0.0
var ticket := false
var carrying_cane := false
var paper := Paper.AVAILABLE
var reason: StringName = &""
var records: Array[StringName] = []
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
	if elapsed >= DEADLINE:
		reason = &"late"
		return reason
	var notice: StringName = &"last_call" if prior < LAST_CALL and elapsed >= LAST_CALL else &""
	if heat == 1:
		_warning_time += delta
		if _warning_time >= warning_seconds:
			heat = 0
			return &"clear" if notice == &"" else notice
	return notice


func apply(action: StringName) -> StringName:
	if reason != &"":
		return &"finished"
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
		&"take_cane":
			if _cane_taken:
				return &"unavailable"
			_cane_taken = true
			carrying_cane = true
			_ledger[&"e01"] = CANE_FINE
			heat = 2
			records.append(&"e01")
			return &"cane_taken"
		&"captured":
			if heat < 2:
				return &"unavailable"
			heat = 0
			return &"captured"
		&"escaped":
			if heat < 2:
				return &"unavailable"
			heat = 1
			_warning_time = 0.0
			return &"escaped"
		&"return_cane":
			if not carrying_cane or not _ledger.has(&"e01"):
				return &"unavailable"
			carrying_cane = false
			_ledger.erase(&"e01")
			heat = 0
			return &"cane_returned"
	return &"unavailable"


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
