extends TestCase
## The cast, the clips and the public calls of CharacterVisual.

const CAST: Array[String] = ["ilo", "oda", "mordant", "warden", "judge", "folk_a", "folk_b", "folk_c", "folk_d", "folk_e", "folk_f"]
const LOOPS := "idle walk jog sprint fall hang shimmy_l shimmy_r climb_up climb_down slide banner_slide swing balance_walk balance_idle carry_walk carry_idle crouch_perch talk_a talk_b whisper stare warden_run buried sit sweep haggle sleep_stand idle_hip idle_crossed idle_brow call_wares browse fold_wash shade_eyes look_up look_about eat"
const ONCE := "roll_quick soar idle_look turn_180 jump_start land land_hard roll vault step_up wallrun_up mantle awning_bounce bow cut interact caught point_shout throw_water collar point_after gasp nod don"


func _made(who: String, cheap := false) -> CharacterVisual:
	var v := CharacterVisual.create(who, cheap)
	add_child(v)
	return v


func test_cast_loads_within_budget() -> void:
	var bones := -1
	for who in CAST:
		var v := _made(who)
		if bones < 0:
			bones = v.skeleton.get_bone_count()
		eq(v.skeleton.get_bone_count(), bones, who + " shares the skeleton")
		var tris := {}
		for m in v._meshes:
			var n := 0
			for i in m.mesh.get_surface_count():
				n += (m.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			tris[String(m.name)] = n
		var top: int = 36500 if who == "ilo" else {"folk": 8900, "ward": 12300}.get(who.left(4), 25000)
		check(tris.LOD0 <= top, "%s LOD0 has %d triangles" % [who, tris.LOD0])
		check(tris.LOD1 < tris.LOD0 / 2, who + " LOD1 is lighter")
		check(tris.LOD2 < 1500, "%s LOD2 has %d triangles" % [who, tris.LOD2])
		v.free()


func test_every_clip_exists_and_loops_as_meant() -> void:
	var v := _made("ilo")
	for n in LOOPS.split(" "):
		check(v.player.has_animation(n), "missing " + n)
		check(v.player.get_animation(n).loop_mode == Animation.LOOP_LINEAR, n + " loops")
	for n in ONCE.split(" "):
		check(v.player.has_animation(n), "missing " + n)
		check(v.player.get_animation(n).loop_mode == Animation.LOOP_NONE, n + " plays once")
	for n: StringName in v.player.get_animation_list():
		var a := v.player.get_animation(n)
		for t in a.get_track_count():
			check(a.track_get_key_count(t) > 0, "%s leaves %s without keys" % [n, a.track_get_path(t)])
	near(v.clip_speed(&"walk"), 1.6, 0.05, "walk")
	near(v.clip_speed(&"jog"), 4.6, 0.1, "jog")
	near(v.clip_speed(&"sprint"), 7.4, 0.15, "sprint")


func test_loops_close() -> void:
	var v := _made("ilo")
	for n in LOOPS.split(" "):
		var a := v.player.get_animation(n)
		var worst := 0.0
		var step := 0.0
		for t in a.get_track_count():
			if a.track_get_type(t) != Animation.TYPE_ROTATION_3D:
				continue
			var dt := 1.0 / 30.0
			var end := a.rotation_track_interpolate(t, a.length - dt)
			var first := a.rotation_track_interpolate(t, 0.0)
			worst = maxf(worst, rad_to_deg(end.angle_to(first)))
			for k in int(a.length / dt) - 1:
				step = maxf(step, rad_to_deg(a.rotation_track_interpolate(t, k * dt).angle_to(a.rotation_track_interpolate(t, (k + 1) * dt))))
		check(worst < step * 1.2 + 1.5, "%s jumps %.1f deg at the seam, %.1f elsewhere" % [n, worst, step])


func test_planted_feet_hold_still() -> void:
	var v := _made("ilo", true)
	v.set_process(false)
	for n: StringName in [&"walk", &"jog", &"sprint", &"carry_walk", &"warden_run"]:
		var speed := v.clip_speed(n)
		v.play(n, 0.0)
		var L := v.clip_length(n)
		var steps := roundi(L * 30.0) ## the keys; between them a fast swing may graze lower
		for foot in ["LeftToeBase", "RightToeBase"]:
			var b := v.skeleton.find_bone(foot)
			var at := PackedVector3Array()
			var low := 9.0
			for i in steps + 1:
				v.player.seek(fmod(L * i / steps, L), true)
				at.append(v.skeleton.get_bone_global_pose(b).origin)
				low = minf(low, at[i].y)
			var slip := 0.0
			var count := 0
			for i in steps:
				if maxf(at[i].y, at[i + 1].y) < low + 0.008:
					# In the world the body moves on by speed * dt towards -Z.
					slip += absf((at[i + 1].z - at[i].z) / (L / steps) - speed)
					count += 1
			check(count >= 1, "%s %s touches down" % [n, foot])
			check(slip / maxi(count, 1) < maxf(speed * 0.12, 0.2), "%s %s slides at %.2f m/s of %.1f" % [n, foot, slip / maxi(count, 1), speed])


func test_nobody_sinks_into_the_floor() -> void:
	var v := _made("ilo", true)
	v.set_process(false)
	for n: StringName in [&"idle", &"walk", &"jog", &"sprint", &"land", &"land_hard", &"roll", &"slide", &"bow", &"sit", &"crouch_perch", &"caught", &"haggle"]:
		v.play(n, 0.0)
		for i in 24:
			v.player.seek(v.clip_length(n) * i / 24.0, true)
			for b in ["LeftFoot", "RightFoot", "LeftToeBase", "RightToeBase", "Head", "LeftHand", "RightHand", "LeftLeg", "RightLeg"]:
				var y := v.skeleton.get_bone_global_pose(v.skeleton.find_bone(b)).origin.y
				check(y > -0.005, "%s %s at %.3f m, frame %d" % [n, b, y, i])


func test_calls() -> void:
	var v := _made("ilo")
	v.play(&"walk", 0.0)
	v.player.seek(v.clip_length(&"walk") * 0.5, true)
	v.locomotion(4.6)
	eq(v.current(), &"jog", "picks the jog")
	near(v.player.current_animation_position / v.clip_length(&"jog"), 0.5, 0.02, "keeps step")
	v.locomotion(0.0)
	eq(v.current(), &"idle", "stands")
	v.set_dye(1, 2, 0.4)
	v.set_wet(0.7)
	near(v._meshes[0].get_instance_shader_parameter(&"soak"), 0.4, 0.001, "soak")
	eq(v._meshes[0].get_instance_shader_parameter(&"pattern_to"), 2, "pattern")
	v.hand_ik(Vector3(-0.2, 1.4, -0.4), null)
	eq(v._hand_want, [1.0, 0.0] as Array[float], "one hand")
	v.clear_ik()
	eq(v._hand_want, [0.0, 0.0] as Array[float], "let go")
	v.look_at_point(Vector3(0, 1, -5))
	v.look_at_point(null)
	v.settle()
	check(v.clip_path(&"mantle", 9.0).y > 0.5, "mantle climbs")
	eq(v.clip_path(&"idle", 0.2), Vector3.ZERO, "idle stays")
	var c := _made("folk_a", true)
	c.hand_ik(Vector3.ZERO, Vector3.ZERO)
	c.look_at_point(Vector3.ONE)
	c.settle()
	c.play(&"talk_a")
	await get_tree().process_frame
	check(c.player.current_animation == "talk_a", "cheap figures play")


## Where a joint is after every modifier, a few frames on.
func _final(v: CharacterVisual, bone: String) -> Transform3D:
	var out := {}
	var note := func() -> void: out.at = v.skeleton.global_transform * v.skeleton.get_bone_global_pose(v.skeleton.find_bone(bone))
	for i in 30:
		await get_tree().physics_frame
		await get_tree().process_frame
	v.skeleton.skeleton_updated.connect(note)
	for i in 3:
		await get_tree().process_frame
	v.skeleton.skeleton_updated.disconnect(note)
	return out.at


func test_hands_turn_to_what_they_hold() -> void:
	var v := _made("ilo")
	v.play(&"hang", 0.0)
	var lip := Vector3(0.2, 1.8, -0.34)
	for side in 2:
		var at := lip * Vector3(1.0 if side == 1 else -1.0, 1, 1)
		var w := v.hand_pose(side, at, Vector3.UP, Vector3.FORWARD, 0.11, 0.015)
		v.hand_ik(w if side == 0 else null, w if side == 1 else null, Vector3(62, 6, 4))
		var name_: String = ["Left", "Right"][side]
		var got := await _final(v, name_ + "Hand")
		near(got.origin.distance_to(w.origin), 0.0, 0.004, name_ + " wrist")
		near(rad_to_deg(got.basis.get_rotation_quaternion().angle_to(w.basis.get_rotation_quaternion())), 0.0, 2.0, name_ + " attitude")
		var tip := await _final(v, name_ + "Middle3")
		check(tip.origin.z < at.z - 0.02 and absf(tip.origin.y - at.y) < 0.04, "%s fingers lie over the lip: %s" % [name_, tip.origin - at])
	v.clear_ik()


func test_a_basket_is_held_to_the_chest() -> void:
	for who: String in ["folk_a", "folk_b"]:
		var v := _made(who)
		for clip: StringName in [&"carry_idle", &"carry_walk"]:
			v.play(clip, 0.0)
			var hand := await _final(v, "RightHand")
			var chest := await _final(v, "Spine2")
			var ahead := chest.origin.z - hand.origin.z
			check(ahead > 0.12 and ahead < 0.27, "%s %s: the hands are %.2f m ahead of the chest" % [who, clip, ahead])


func test_feet_stand_on_a_wall() -> void:
	var v := _made("ilo")
	v.play(&"hang", 0.0)
	var at := Vector3(0.12, 0.35, -0.40)
	v.foot_pin(null, v.foot_pose(1, at, Vector3(0, 0.8, -0.6), Vector3(0, -0.6, -0.8)))
	var toes := await _final(v, "RightToeBase")
	near((toes * Vector3(0, -0.027, 0)).distance_to(at), 0.0, 0.006, "the ball of the foot is on the wall")
	v.foot_pin(null, null)
	await _final(v, "RightFoot")
	near(v._foot_hold[1], 0.0, 0.001, "and lets go")


func test_warden_helmet_comes_off() -> void:
	var v := _made("warden")
	var h := v.find_child("Helmet", true, false) as Node3D
	check(h is MeshInstance3D and (h as MeshInstance3D).skin == null, "a loose rigid mesh")
	await get_tree().process_frame
	near(h.global_position.y, 1.75, 0.12, "sits on the head")
	near((h as MeshInstance3D).mesh.get_aabb().get_center().length(), 0.0, 0.05, "turns about its own middle")


func test_small_enough_for_git() -> void:
	var total := 0
	for f in DirAccess.get_files_at("res://assets/characters"):
		if not f.ends_with(".import"):
			total += FileAccess.get_file_as_bytes("res://assets/characters/" + f).size()
	check(total > 0 and total < 60_000_000, "%d bytes" % total)


func test_falling_cloth_knows_its_side() -> void:
	# drape.gdshaderinc reads the bearing round the hips from COLOR.a.
	for who in CAST:
		var v := _made(who)
		var hips := v.skeleton.get_bone_global_rest(v.skeleton.find_bone("Hips")).origin
		for m in v._meshes:
			if m.name == &"LOD2":
				continue
			var fall := 0
			for i in m.mesh.get_surface_count():
				if m.mesh.surface_get_material(i).resource_name != "cloth":
					continue
				var a := m.mesh.surface_get_arrays(i)
				var pts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var cols: PackedColorArray = a[Mesh.ARRAY_COLOR]
				for k in pts.size():
					if cols[k].a > 0.95:
						continue
					fall += 1
					var turn := (cols[k].a / 0.9 - 0.5) * TAU
					var off := pts[k] - hips
					if absf(angle_difference(turn, atan2(off.x, -off.z))) > 0.03:
						check(false, "%s %s cloth point %d faces the wrong way" % [who, m.name, k])
						break
			if v.info.chains:
				check(fall > 100, "%s %s has %d points of falling cloth" % [who, m.name, fall])
		v.free()


## The ends of a judge's stole go with the robe under them, or they sink in at a stride.
func test_the_stole_lies_on_the_robe() -> void:
	var v := _made("judge")
	for m: MeshInstance3D in v._meshes:
		var ends := 0
		for s in m.mesh.get_surface_count():
			for c: Color in m.mesh.surface_get_arrays(s)[Mesh.ARRAY_COLOR]:
				ends += int(c.g8 == 151 and c.a < 0.95)
		check(ends >= 20, "%s: only %d points of the stole follow the robe" % [m.name, ends])


func test_no_twins_in_the_street() -> void:
	# The crowd takes the models in turn, so people of one model stand close together.
	for who: String in ["folk_a", "folk_b", "folk_c", "folk_d", "folk_e", "folk_f"]:
		var seen := {}
		var last := {}
		for n in 14:
			var v := _made(who, true)
			v.vary(n)
			var m := v._meshes[0]
			var look := {"height": snappedf(v._model.scale.y, 0.01)}
			for k: StringName in [&"look_skin", &"look_hair", &"look_cloth"]:
				look[k] = m.get_instance_shader_parameter(k)
			var id := str(look)
			check(not seen.has(id), "%s %d looks like %s" % [who, n, seen.get(id)])
			seen[id] = n
			var same := 0
			for k: Variant in last:
				same += int(last[k] == look[k])
			check(same <= 1, "%s %d shares %d of 4 with the one before" % [who, n, same])
			last = look
			# What is not worn is folded away in the shader, not a surface of its own.
			eq(m.mesh.get_surface_count(), 4 if m.name == &"LOD0" else m.mesh.get_surface_count(), who + " draws")
			v.free()


func test_legs_reach_the_cloth_shader() -> void:
	for cheap: bool in [false, true]:
		var v := _made("ilo", cheap)
		v.play(&"sprint", 0.0)
		for i in 4:
			await get_tree().process_frame
		var m := v._meshes[0]
		var hip: Variant = m.get_instance_shader_parameter(&"leg_hip_l")
		var knee: Variant = m.get_instance_shader_parameter(&"leg_knee_l")
		check(hip is Vector3 and knee is Vector3, "the shader is told where the legs are")
		if hip is Vector3 and knee is Vector3:
			near((hip as Vector3).distance_to(knee), 0.42, 0.08, "a thigh long")


func test_a_flat_hand_lands_from_above() -> void:
	# On its way to a wall top the hand used to come up through the stone.
	var v := _made("ilo")
	v.play(&"idle", 0.0)
	await _final(v, "LeftHand")
	var top := 1.2
	var w := v.hand_pose(0, Vector3(-0.25, top, -0.35), Vector3.FORWARD, Vector3.DOWN, 0.06, 0.024)
	v.hand_rate = 6.0
	v.hand_ik(w, null, Vector3(-12, -9, -7), Vector3.UP)
	var seen := {"worst": 9.0, "n": 0}
	v.skeleton.skeleton_updated.connect(func() -> void:
		var share := v._hand[0].influence
		if share < 0.05 or share > 0.95:
			return
		seen.n += 1
		for b: String in ["LeftHand", "LeftIndex1", "LeftMiddle3", "LeftRing3"]:
			var at := v.skeleton.global_transform * v.skeleton.get_bone_global_pose(v.skeleton.find_bone(b)).origin
			if at.z < -0.2: # over the wall
				seen.worst = minf(seen.worst, at.y - top))
	for i in 20:
		await get_tree().process_frame
	check(seen.n > 3 and seen.worst < 9.0, "watched it land, %d frames" % seen.n)
	check(seen.worst > 0.0, "a joint %.0f mm below the top" % (seen.worst * -1000.0))


func test_people_have_something_to_do() -> void:
	var v := _made("folk_a", true)
	for word: StringName in v.Acting.WAYS:
		for anim: StringName in v.Acting.WAYS[word]:
			check(v.player.has_animation(anim), "%s needs %s" % [word, anim])
	v.set_process(false)
	v.act(&"talk")
	var seen := {}
	for i in 60 * 6:
		v.player.advance(0.2)
		v._go_on(0.2)
		seen[v.current()] = true
	check(seen.size() >= 4, "a long talk has %d gestures" % seen.size())
	v.act(&"gasp")
	for i in 20:
		v.player.advance(0.2)
		v._go_on(0.2)
	eq(v.current(), &"idle", "stands again after a gasp")


func test_eyes_then_head() -> void:
	var v := _made("folk_b", true)
	v.set_process(false)
	var head := v.skeleton.find_bone("Head")
	v.play(&"idle", 0.0)
	v.look_towards(v.to_global(Vector3(-3.0, 1.6, -3.0)))
	var turned := func() -> float:
		var f := -v.skeleton.get_bone_global_pose(head).basis.z
		return atan2(-f.x, -f.z)
	var before: float = turned.call()
	for i in 6:
		v.player.advance(1.0 / 60.0)
		v._act.apply(1.0 / 60.0, true, 4.0)
	check(v._act.eyes.x > 0.3, "the eyes are there at once")
	check(absf(turned.call() - before) < 0.05, "the head waits")
	for i in 60:
		v.player.advance(1.0 / 60.0)
		v._act.apply(1.0 / 60.0, true, 4.0)
	check(turned.call() > 0.55, "then it turns")


func test_moods_move_the_face() -> void:
	var v := _made("mordant")
	var brow := v.skeleton.find_bone("LeftBrow")
	check(brow >= 0, "a brow to move")
	v.mood(&"angry")
	for i in 60:
		v._act.apply(1.0 / 60.0, false, 4.0)
	check(v.skeleton.get_bone_pose_position(brow).y < v.skeleton.get_bone_rest(brow).origin.y - 0.002, "angry brows are low")


## Both lengths of coat are about, and one person never wears both.
func test_townspeople_wear_different_cuts() -> void:
	for who in CAST:
		if not who.begins_with("folk"):
			continue
		var v := _made(who)
		var long := 0
		var sleeves := 0
		for n in 40:
			v.vary(n)
			var bits := int((v._meshes[0].get_instance_shader_parameter(&"look_skin") as Vector4).w)
			check((bits >> 8 & 1) + (bits >> 9 & 1) == 1, "%s %d wears one cut" % [who, n])
			check((bits >> 5 & 1) == (bits >> 8 & 1), "the bib goes with its apron")
			long += bits >> 8 & 1
			sleeves += bits >> 10 & 1
		check(long > 12 and long < 28, "%s: %d of 40 in the first cut" % [who, long])
		check(sleeves > 6 and sleeves < 20, "%s: %d of 40 in shirt sleeves" % [who, sleeves])
		v.free()


func test_a_timed_move_shows() -> void:
	var v := PlayerVisual.new()
	var air := {"state": &"air", "anim": &"fall"}
	eq(v._marked(air, 0.1), &"fall", "nothing special")
	v.on_timed(&"swing")
	eq(v._marked(air, 0.1), &"soar", "a flight")
	eq(v._marked({"state": &"hang", "anim": &"hang"}, 0.1), &"hang", "a catch comes first")
	eq(v._marked(air, 0.5), &"fall", "not for long")
	v.on_timed(&"landing")
	eq(v._marked({"state": &"roll", "anim": &"roll"}, 0.1), &"roll_quick", "a tighter roll")
	v.free()
