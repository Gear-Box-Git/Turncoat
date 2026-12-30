extends MissionTest
## What goes wrong, for every job: the washing one counted on is cut, a warden
## catches Ilo half-way, the game is left and taken up again at every stage.


func test_cut_first_wash() -> void:
	await without_the_sheet("first_wash")

func test_cut_before_noon() -> void:
	await without_the_sheet("before_noon")

func test_cut_swinging_crane() -> void:
	await without_the_sheet("swinging_crane")

func test_cut_high_wind() -> void:
	await without_the_sheet("high_wind")

func test_cut_under_glass() -> void:
	await without_the_sheet("under_glass")

func test_cut_hidden_book() -> void:
	await without_the_sheet("hidden_book")

func test_cut_running_orange() -> void:
	await without_the_sheet("running_orange")

func test_cut_letter_writer() -> void:
	await without_the_sheet("letter_writer")

func test_cut_purple_room() -> void:
	await without_the_sheet("purple_room")

func test_cut_everyones_colours() -> void:
	await without_the_sheet("everyones_colours")

func test_caught_first_wash() -> void:
	await caught_midway("first_wash", 0, "front")

func test_caught_before_noon() -> void:
	await caught_midway("before_noon", 1, "over")

func test_caught_swinging_crane() -> void:
	await caught_midway("swinging_crane", 2, "loft")

func test_caught_high_wind() -> void:
	await caught_midway("high_wind", 0, "gangplank")

func test_caught_under_glass() -> void:
	await caught_midway("under_glass", 1, "ribs")

func test_caught_hidden_book() -> void:
	await caught_midway("hidden_book", 2, "ridge")

func test_caught_running_orange() -> void:
	await caught_midway("running_orange", 0, "messenger")

func test_caught_letter_writer() -> void:
	await caught_midway("letter_writer", 1, "skylight")

func test_caught_purple_room() -> void:
	await caught_midway("purple_room", 2, "loud")

func test_caught_everyones_colours() -> void:
	await caught_midway("everyones_colours", 0, "crowd")

func test_resume_first_wash() -> void:
	await resumed("first_wash", 1, "hatch")

func test_resume_before_noon() -> void:
	await resumed("before_noon", 2, "cut")

func test_resume_swinging_crane() -> void:
	await resumed("swinging_crane", 0, "dockhand")

func test_resume_high_wind() -> void:
	await resumed("high_wind", 1, "masts")

func test_resume_under_glass() -> void:
	await resumed("under_glass", 2, "back")

func test_resume_hidden_book() -> void:
	await resumed("hidden_book", 0, "lane")

func test_resume_running_orange() -> void:
	await resumed("running_orange", 1, "banners")

func test_resume_letter_writer() -> void:
	await resumed("letter_writer", 2, "order")

func test_resume_purple_room() -> void:
	await resumed("purple_room", 0, "purple")

func test_resume_everyones_colours() -> void:
	await resumed("everyones_colours", 1, "roofs")


func test_late_for_noon() -> void:
	var p := await begin("before_noon", 0, "over")
	var swap: Dictionary = p.def.stages.filter(func(s: Dictionary) -> bool: return s.has("clock"))[0]
	swap.clock.seconds = 1.0
	await until(p, func() -> bool: return p.runner.late, 90.0)
	check(p.runner.late, "the bell rang")
	eq(p.runner.goal_thing(), "copy", "the crier has it now")
	await finish(p, 400.0)
	swap.clock.seconds = 240.0
	await end(p)


## The dye runs out in the Purple Room: five seconds of grace, then all eyes.
func test_purple_runs_out() -> void:
	var p := await begin("purple_room", 0, "")
	p.runner.enter(p.runner.stage_index("seal"))
	p.player.warp(p.city.marker("purple_room"))
	p.player.coat.set_dry(Dye.PURPLE)
	p.player.coat.dye_left = 2.0
	await seconds(1.5)
	check(p.crowd.player_sealed, "in the sealed room")
	near(Game.suspicion.notice, 0.0, 0.05, "purple belongs")
	await until(p, func() -> bool: return p.player.coat.dye == Dye.NONE, 20.0)
	eq(p.player.coat.dye, Dye.NONE, "ran out")
	await seconds(0.05)
	near(p.crowd.sealed_grace(), 5.0, 0.2, "grace")
	var said: Array[String] = []
	var hear := func(_n: Node3D, text: String, kind: String, _s: float) -> void:
		if kind == "danger":
			said.append(text)
	Events.callout.connect(hear)
	await seconds(4.5)
	check(Game.suspicion.notice < 0.1, "not noticed yet")
	eq(said, ["Four", "Three", "Two", "One"] as Array[String], "counted down")
	Events.callout.disconnect(hear)
	await seconds(3.0)
	check(Game.suspicion.notice > 0.3 or Game.suspicion.level >= Suspicion.Level.WANTED, "noticed after the grace")
	await end(p)
