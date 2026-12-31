extends TestCase
## What the jobs put in the city lies on something, or flat on a wall, and is not
## stuck in anything. Looks are what the words say: a goose basket has a goose in it.

const LEVEL := 0.03 ## metres off what it stands on
const HANGS := {"lantern": "on its post", "brick": "in its wall", "sack": "on a barrel"}


func test_nothing_hangs_in_the_air_or_is_stuck_in_a_wall() -> void:
	var seen := {}
	for def: Dictionary in MissionDef.all():
		var c := City.build({"backdrop": false, "job": def.id}) # every job builds a little of its own
		add_child(c)
		for i in 2: await get_tree().physics_frame
		var space := c.get_world_3d().direct_space_state
		for d: Dictionary in def.things:
			if d.has("on") or str(d.get("look", "")) == "" or d.id == "manifest": # that one rides on the crane's crate
				continue
			var t := MissionThing.make(d)
			c.add_child(t)
			t.global_position = d.at if d.at is Vector3 else c.marker(str(d.at)).origin
			t.settle()
			var who := "%s: %s %s at %s" % [def.id, d.id, d.look, t.global_position]
			if not seen.has(who):
				seen[who] = true
				_stands(space, t, who)
			t.free()
		c.queue_free()
		await get_tree().process_frame
	check(seen.size() > 60, "looked at %d things" % seen.size())


func _stands(space: PhysicsDirectSpaceState3D, t: MissionThing, who: String) -> void:
	var d := t.data
	if d.get("hangs", false):
		check(HANGS.has(d.look), who + " has no reason to hang")
		return
	if d.has("pin"):
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(t.global_position + t.global_basis.z * 0.3, t.global_position - t.global_basis.z * 0.2, 1))
		check(not hit.is_empty() and t.global_position.distance_to(hit.position) <= float(d.pin) + LEVEL, who + " is not on a wall")
		return
	var under := MissionThing.floor_under(space, t.global_position)
	check(not under.is_empty() and absf(under.position.y - t.global_position.y) < LEVEL + 0.06, who + " hangs in the air")
	if d.look in ["letter", "alarm_bell"] or under.is_empty() or under.normal.y < 0.97:
		return
	# the middle of it, a little off the floor
	var box := CityKit.mesh(StringName(d.look)).get_aabb()
	var s := BoxShape3D.new()
	s.size = box.size * float(d.get("scale", 1.0)) * Vector3(0.6, 0.6, 0.6)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = s
	q.collision_mask = 1
	q.transform = t.look.global_transform.orthonormalized().translated(Vector3.UP * (s.size.y * 0.5 + 0.06))
	check(space.intersect_shape(q, 1).is_empty(), who + " is stuck in something")


func test_things_look_like_what_they_are_called() -> void:
	var words := {"goose": "goose", "seedlings": "seedlings", "ledger": "ledger", "notice": "notice", "snuffer": "snuffer", "bell": "bell", "wax": "wax", "bread": "bread", "crumbs": "crumbs", "pen": "pen", "seed label": "label"}
	for def: Dictionary in MissionDef.all():
		for d: Dictionary in def.things:
			if d.has("on") or not d.has("look") or d.id in ["home", "copy"]:
				continue
			for w: String in words:
				if (" " + str(d.get("text", "")).to_lower()).contains(" " + w) or str(d.get("carry", "")) == w:
					check(str(d.look).contains(words[w]), "%s: '%s' looks like %s" % [def.id, d.text, d.look])


func test_a_muffled_bell_stays_muffled_until_the_job_starts_again() -> void:
	var t := MissionThing.make({"id": "bell", "at": Vector3.ZERO, "look": "alarm_bell", "after": "alarm_bell_muffled", "text": "Muffle the bell", "stays": true})
	add_child(t)
	check(t.look.visible and not t._then.visible, "a bell")
	t.finish(false)
	check(not t.look.visible and t._then.visible, "with a sock in it")
	t.renew()
	check(t.look.visible and not t._then.visible, "a bell again")
	t.free()


func test_the_view_never_ends_up_in_somebody() -> void:
	var feet := Vector3(3, 0, 4)
	eq(CharacterVisual.sheer(feet + Vector3(0, 1.5, 1.2), feet), 0.0, "solid from a step away")
	eq(CharacterVisual.sheer(feet + Vector3(0, 1.6, 0.4), feet), 1.0, "left out from behind the ear")
	eq(CharacterVisual.sheer(feet + Vector3(0, 4.0, 0), feet), 0.0, "solid from above")
