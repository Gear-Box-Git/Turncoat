extends MissionTest
## Saves of 0.2.0-alpha.1, one from the last part of each job. The jobs have more
## parts now, and other ones: whoever comes back finds an earlier part, not nothing.

const DIR := "res://tests/sim/old_saves/"


func test_jobs_left_in_the_alpha_can_be_taken_up() -> void:
	for id: String in MissionDef.IDS:
		var f := FileAccess.open(Save.dir + "save.json", FileAccess.WRITE)
		f.store_string(FileAccess.get_file_as_string(DIR + "alpha_1_%s.json" % id))
		f.close()
		Save.data = Save.FRESH.duplicate(true)
		Save.load_game()
		var c: Dictionary = Save.data.checkpoint.duplicate(true)
		eq(c.get("job", ""), id, "the save is read")
		var p := await begin(id, int(c.day), "", {"resume": c})
		await seconds(1.0)
		var s := p.runner.stage()
		check(not s.is_empty() and not p.runner.finished, "%s: at some part of it" % id)
		check(p.runner.target().is_finite(), "%s: somewhere to go" % id)
		check(p.player.global_position.distance_to((c.at as Transform3D).origin) < 2.0, "%s: where it was left" % id)
		var need: String = p.runner.thing(str(s.get("thing", ""))).data.get("needs", {}).get("carry", "") if p.runner.thing(str(s.get("thing", ""))) != null else ""
		check(need == "" or p.player.carrying == need or p.runner.things.values().any(func(t: MissionThing) -> bool: return t.data.get("carry", "") == need and not t.done), "%s: what is asked for can be had" % id)
		await end(p)
