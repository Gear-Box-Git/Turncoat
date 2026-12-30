extends TestCase


func test_mockup_line_and_colours() -> void:
	check(Barks.LINES[&"w_ask"].has("{Dye} coat. Seen one?"))
	eq(Barks.fill("{Dye} coat. Seen one?", Dye.BLUE), "Blue coat. Seen one?")
	eq(Barks.fill("A {dye} coat.", Dye.NONE), "A plain coat.")


func test_every_line_fills_and_fits() -> void:
	var n := 0
	for q in range(-1, 4):
		for s: StringName in Barks.LINES:
			check(not Barks.all(s, q, Dye.RED).is_empty())
			for d in Dye.ALL:
				for l: String in Barks.all(s, q, d):
					var line := Barks.fill(l, d)
					n += 1
					if line.contains("{") or line.length() > 72:
						check(false, "bad line: " + line)
	check(n > 500)


func test_quarters_sound_different_and_do_not_repeat() -> void:
	for a in 4:
		check(Barks.LOCAL[a][&"chat"].size() >= 5)
		for b in a:
			for l: String in Barks.LOCAL[a][&"chat"]:
				check(not Barks.LOCAL[b][&"chat"].has(l), l)
	var last := ""
	for i in 30:
		var l := Barks.pick(&"chat", Quarter.YELLOW)
		check(l != last, "said twice running: " + l)
		last = l


func test_rumour_dies_out() -> void:
	var net := RumourNet.new()
	for i in 5:
		net.add(i + 1, Vector3(i * 2.0, 0, 0))
	net.tell(1, Dye.BLUE)
	for i in 100:
		net.tick(0.5)
	eq(net.count_knowing(Dye.BLUE), 5)
	for i in 100:
		net.tick(0.5)
	eq(net.count_knowing(Dye.BLUE), 0, "old news isn't told again")
