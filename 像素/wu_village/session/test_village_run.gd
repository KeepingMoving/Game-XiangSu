extends RefCounted


func run(tests: SceneTree) -> void:
	var rules: Script = load("res://wu_village/session/village_run.gd")
	if rules == null:
		tests.check(false, "R01–R11 village session rules present")
		return
	for attempt in range(5):
		var session = rules.new()
		tests.check(session.cash == 30 and session.debt == 0 and session.heat == 0
			and session.minute() == 960 and not session.ticket and not session.carrying_cane
			and session.records.is_empty(), "R01/R11 initial state on run %d" % attempt)
		tests.check(session.apply(&"board") == &"no_ticket", "R09 boarding needs a ticket")
		tests.check(session.apply(&"buy_ticket") == &"no_money", "R08 insufficient funds")
		tests.check(session.apply(&"deliver") == &"unavailable", "R02 delivery requires assignment")
		tests.check(session.apply(&"accept_papers") == &"accepted"
			and session.apply(&"deliver") == &"delivered" and session.cash == 60
			and session.apply(&"deliver") == &"unavailable" and session.cash == 60, "R02 exact reward")
		tests.check(session.apply(&"buy_ticket") == &"bought" and session.cash == 10
			and session.apply(&"buy_ticket") == &"has_ticket" and session.cash == 10, "R08 single purchase")
		tests.check(session.apply(&"board") == &"left" and session.reason == &"left"
			and session.apply(&"board") == &"finished", "R08 single ending")
		var stop: float = session.elapsed
		session.advance(3.0)
		tests.check(session.elapsed == stop, "R11 finished clock freezes")
	var late = rules.new()
	late.apply(&"accept_papers")
	late.apply(&"deliver")
	late.apply(&"buy_ticket")
	tests.check(late.advance(599.99) == &"" and late.advance(0.02) == &"last_call"
		and late.advance(1.0) == &"", "R10 one 17:40 announcement")
	tests.check(late.advance(120.0) == &"station_stopped" and late.advance(1.0) == &"",
		"R10 one 18:00 stop announcement")
	tests.check(late.apply(&"board") == &"station_closed", "R09 no boarding at 18:00")
	tests.check(late.advance(300.0) == &"late" and late.reason == &"late"
		and late.elapsed == 900.0 and late.advance(1.0) == &"", "R10 hard cutoff once")
	var cane = rules.new()
	cane.apply(&"accept_papers")
	cane.apply(&"deliver")
	cane.apply(&"buy_ticket")
	tests.check(cane.apply(&"take_cane") == &"cane_taken" and cane.debt == 200
		and cane.heat == 2 and cane.carrying_cane and cane.records.size() == 1
		and cane.apply(&"take_cane") == &"unavailable" and cane.debt == 200, "R03 theft exactly once")
	tests.check(cane.apply(&"board") == &"has_debt", "R09 debt blocks boarding")
	tests.check(cane.apply(&"captured") == &"captured" and cane.heat == 0 and cane.debt == 200
		and cane.cash == 10 and cane.ticket and cane.carrying_cane, "R04 capture preserves account")
	tests.check(cane.apply(&"return_cane") == &"cane_returned" and cane.debt == 0
		and cane.heat == 0 and not cane.carrying_cane and cane.records.size() == 1
		and cane.apply(&"take_cane") == &"unavailable", "R07 exact apology and record")
	tests.check(cane.apply(&"board") == &"left", "R07 leave after apology")
	var crossed = rules.new()
	tests.check(crossed.advance(rules.STATION_CLOSE) == &"station_stopped",
		"when both boundaries are crossed only the current closure is announced")
	tests.check(rules.new().advance(rules.DEADLINE) == &"late", "ending wins over both announcements")
	var concurrent = rules.new()
	concurrent.advance(590.0)
	concurrent.apply(&"take_cane")
	concurrent.apply(&"escaped")
	tests.check(concurrent.advance(10.0) == &"last_call" and concurrent.heat == 0
		and concurrent.advance(1.0) == &"", "R10 17:40 announcement survives concurrent warning expiry")
