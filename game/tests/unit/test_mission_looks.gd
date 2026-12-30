extends TestCase
## Whatever a job puts in the city has a shape: a name the kit does not know is
## only an error in the log and nothing to see.


func test_every_look_is_a_kit_piece() -> void:
	var seen := 0
	for d: Dictionary in MissionDef.all():
		for t: Dictionary in d.get("things", []):
			var look: String = t.get("look", "")
			if look in ["", "brick"]: # KitNode makes the brick itself
				continue
			seen += 1
			check(CityKit.mesh(StringName(look)) != null, "%s %s: no piece '%s'" % [d.id, t.id, look])
	check(seen > 5, "%d looks" % seen)
