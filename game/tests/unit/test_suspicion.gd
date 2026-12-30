extends TestCase


func test_calm_when_right_colour_walking() -> void:
	eq(Suspicion.conspicuousness(Dye.YELLOW, Dye.YELLOW, false, false, false), 0.0)
	check(Suspicion.conspicuousness(Dye.BLUE, Dye.YELLOW, false, false, false) > 0.0)
	eq(Suspicion.conspicuousness(Dye.ORANGE, Dye.RED, true, false, false), 0.0, "messengers run")
	eq(Suspicion.conspicuousness(Dye.PURPLE, Dye.RED, false, false, false, true), 0.0, "judges enter")
	check(Suspicion.conspicuousness(Dye.RED, Dye.RED, false, false, false, true) > 1.0, "sealed room")


func test_levels_climb_and_cool() -> void:
	var s := Suspicion.new()
	s.observe(1.0, 0.5)
	eq(s.level, Suspicion.Level.NOTICED)
	for i in 60:
		s.observe(0.0, 0.2)
	eq(s.level, Suspicion.Level.CALM)


func test_unseen_change_breaks_match() -> void:
	var s := Suspicion.new()
	s.raise(Dye.BLUE)
	check(s.matches(Dye.BLUE))
	check(not s.matches(Dye.YELLOW), "different coat walks past")


func test_seen_change_updates_description_then_washes() -> void:
	var s := Suspicion.new()
	s.raise(Dye.BLUE)
	s.witnessed_change(Dye.RED, 1)
	check(s.matches(Dye.RED) and not s.matches(Dye.BLUE), "witness reports the new colour")
	s.witnessed_change(Dye.BLUE, 1)
	check(s.witnessed_change(Dye.YELLOW, 1), "third seen change")
	eq(s.level, Suspicion.Level.WASHED)
	check(s.matches(Dye.GREEN), "colour is ignored")
	s.entered_quarter(1)
	eq(s.level, Suspicion.Level.WASHED)
	s.entered_quarter(2)
	eq(s.level, Suspicion.Level.CALM, "leaving clears it")


func test_forty_people_spread_slower_than_a_run() -> void:
	var net := RumourNet.new()
	for i in 40:
		net.add(i + 1, Vector3(i * 3.0, 0, 0))
	net.shout(Vector3.ZERO, Dye.BLUE, 5.0)
	check(net.count_knowing(Dye.BLUE) < 4, "shout is local")
	var t := 0.0
	while net.knows(40) != Dye.BLUE and t < 120.0:
		net.tick(0.05)
		t += 0.05
	eq(net.knows(40), Dye.BLUE, "reaches the last of forty")
	var speed := 117.0 / t
	check(speed > 1.6 and speed < 5.0, "front speed %.2f m/s is between walk and run" % speed)


func test_newer_news_wins() -> void:
	var net := RumourNet.new()
	net.add(1, Vector3.ZERO)
	net.add(2, Vector3(2, 0, 0))
	net.tell(2, Dye.RED)
	net.tick(5.0)
	net.tell(1, Dye.BLUE)
	for i in 60:
		net.tick(0.1)
	eq(net.knows(2), Dye.BLUE)
	eq(net.knows(1), Dye.BLUE)
