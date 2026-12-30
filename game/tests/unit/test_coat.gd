extends TestCase


func _coat(d := Dye.NONE) -> CoatState:
	var c := CoatState.new()
	if d != Dye.NONE:
		c.touch(d)
	return c


func test_mix_table() -> void:
	eq(Dye.mix(Dye.RED, Dye.BLUE), Dye.PURPLE, "r+b")
	eq(Dye.mix(Dye.BLUE, Dye.RED), Dye.PURPLE, "b+r")
	eq(Dye.mix(Dye.YELLOW, Dye.BLUE), Dye.GREEN, "y+b")
	eq(Dye.mix(Dye.RED, Dye.YELLOW), Dye.ORANGE, "r+y")
	for d in Dye.ALL:
		eq(Dye.mix(Dye.NONE, d), d, "undyed takes anything")
		eq(Dye.mix(Dye.PURPLE, d), d, "mixed is replaced")


func test_wet_window() -> void:
	var c := _coat(Dye.RED)
	c.tick(9.9, CoatState.Pace.RUN)
	check(c.touch(Dye.BLUE), "changes")
	eq(c.dye, Dye.PURPLE, "mixed at 9.9s")
	c = _coat(Dye.RED)
	c.tick(10.0, CoatState.Pace.RUN)
	check(not c.is_wet(), "dry at 10s")
	c.touch(Dye.BLUE)
	eq(c.dye, Dye.BLUE, "replaced at 10s")


func test_mixed_coat_is_replaced_even_wet() -> void:
	var c := _coat(Dye.RED)
	c.touch(Dye.BLUE)
	c.touch(Dye.YELLOW)
	eq(c.dye, Dye.YELLOW, "third dye replaces")


func test_drain_rates() -> void:
	for row in [[CoatState.Pace.WALK, false, 480.0], [CoatState.Pace.RUN, false, 120.0],
			[CoatState.Pace.SPRINT, false, 60.0], [CoatState.Pace.RUN, true, 40.0]]:
		var c := _coat(Dye.RED)
		c.tick(row[2] - 0.5, row[0], row[1])
		eq(c.dye, Dye.RED, "still red just before %s" % str(row))
		c.tick(1.0, row[0], row[1])
		eq(c.dye, Dye.NONE, "undyed after %s" % str(row))


func test_wax_stops_rain() -> void:
	var c := _coat(Dye.RED)
	c.apply_wax()
	for i in 60:
		c.tick(1.0, CoatState.Pace.RUN, true)
	near(c.dye_left, 60.0, 0.01, "wax holds for 60s")
	c.tick(1.0, CoatState.Pace.RUN, true)
	near(c.dye_left, 57.0, 0.01, "then rain bites")


func test_same_sheet_counts_once() -> void:
	var c := CoatState.new()
	check(c.touch(Dye.RED, 7))
	check(not c.touch(Dye.RED, 7))
	eq(c.dye, Dye.RED)


func test_two_cloths_at_once_first_then_mix() -> void:
	var c := CoatState.new()
	c.touch(Dye.RED, 1)
	c.touch(Dye.BLUE, 2)
	c.touch(Dye.RED, 1)
	eq(c.dye, Dye.RED, "leaving and re-entering a mixed coat replaces")
	c = CoatState.new()
	c.touch(Dye.RED, 1)
	c.touch(Dye.BLUE, 2)
	eq(c.dye, Dye.PURPLE, "first counts, second mixes")


func test_douse_and_roundtrip() -> void:
	var c := _coat(Dye.RED)
	var d := c.to_dict()
	c.douse()
	eq(c.dye, Dye.NONE)
	c.from_dict(d)
	eq(c.dye, Dye.RED)
	c.from_dict({"dye": 99, "dye_left": -4})
	check(c.dye <= 6 and c.dye_left >= 0.0, "bad data clamped")
