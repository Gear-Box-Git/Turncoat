extends MissionTest
## One job by somebody slow and crooked. tests/grey/clumsy_run.gd plays them all.


func test_a_clumsy_player_finishes_the_first_job() -> void:
	seed(1)
	var p := await begin("first_wash", 0, "", {"seed": 1})
	var c := ClumsyPlayer.make(p, "hatch", &"new", 1)
	p.bot = c
	p.player.driver = c
	await finish(p, 300.0)
	check(c.fell.size() <= 1, "falls: %s" % [c.fell])
	check(c.stuck.is_empty(), "stuck: %s" % [c.stuck])
	await end(p)
