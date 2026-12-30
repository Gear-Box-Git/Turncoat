extends SceneTree
## Turns the raw clip files into game/assets/characters/anims.res.

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var lib := AnimationLibrary.new()
	var names: Array = JSON.parse_string(FileAccess.get_file_as_string(a[0] + "/list.json"))
	for n: String in names:
		lib.add_animation(n, _clip(a[0] + "/" + n))
	var err := ResourceSaver.save(lib, a[1], ResourceSaver.FLAG_COMPRESS)
	print("saved ", a[1], " ", names.size(), " clips, error ", err)
	quit(err)


func _clip(path: String) -> Animation:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path + ".json"))
	var q := FileAccess.get_file_as_bytes(path + ".bin").to_float32_array()
	var an := Animation.new()
	an.length = maxf(d.length, 0.05)
	an.loop_mode = Animation.LOOP_LINEAR if d.loop else Animation.LOOP_NONE
	an.step = 1.0 / 30.0
	var n := int(d.frames) + (1 if d.loop else 0)
	var t := an.add_track(Animation.TYPE_POSITION_3D)
	an.track_set_path(t, "Skeleton3D:Hips")
	for i in n:
		var p: Array = d.hips[i]
		an.position_track_insert_key(t, minf(i / 30.0, an.length), Vector3(p[0], p[1], p[2]))
	var k := 0
	for b: String in d.bones:
		t = an.add_track(Animation.TYPE_ROTATION_3D)
		an.track_set_path(t, "Skeleton3D:" + b)
		for i in n:
			an.rotation_track_insert_key(t, minf(i / 30.0, an.length), Quaternion(q[k], q[k + 1], q[k + 2], q[k + 3]).normalized())
			k += 4
	an.optimize(0.002, 0.004, 4)
	an.set_meta("speed", float(d.speed))
	an.set_meta("source", String(d.source))
	if d.has("phase_right"):
		an.set_meta("phase_right", float(d.phase_right))
	if not (d.path as Array).is_empty():
		var pts := PackedVector3Array()
		for p: Array in d.path:
			pts.append(Vector3(p[0], p[1], p[2]))
		an.set_meta("path", pts)
	return an
