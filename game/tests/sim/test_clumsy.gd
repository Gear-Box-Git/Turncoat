extends MissionTest
## One job by somebody slow and crooked. tests/grey/clumsy_run.gd plays them all.


func test_a_clumsy_player_finishes_the_first_job() -> void:
	seed(1)
	var p := await begin("first_wash", 0, "", {"seed": 1})
	var c := ClumsyPlayer.make(p, "hatch", &"new", 1)
	p.bot = c
	p.player.driver = c
	await finish(p, 600.0)
	check(c.fell.size() <= 1, "falls: %s" % [c.fell])
	check(c.stuck.is_empty(), "stuck: %s" % [c.stuck])
	await end(p)


## Somebody who knows only the marker finds the first roof and gets the next job.
func test_a_newcomer_finds_the_first_view() -> void:
	seed(1)
	var p := await begin("first_wash", 0, "", {"seed": 1})
	var c := FirstTimer.begin(p, &"careful", 1)
	p.bot = c
	p.player.driver = c
	for i in 60 * 90:
		if p.runner.index > 0:
			break
		await get_tree().physics_frame
	check(p.runner.index > 0, "still looking after 90 s, at %s" % p.player.global_position)
	await end(p)
