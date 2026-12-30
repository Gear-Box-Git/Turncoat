extends Node3D
## Hands and feet on the world: the real Player hangs, shimmies, climbs, pulls
## up, swings, slides a banner and vaults. Saves a contact sheet and prints how
## far fingers and soles are from what they should touch, measured from the
## final pose (after every modifier), in millimetres.
##   godot --fixed-fps 60 --path game -s <late.gd> -- <this> out.png [scene,...]    (needs env SHOT)

const F := Vector3.FORWARD
const UP := Vector3.UP

var shots: Array[Image] = []
var cam: Camera3D
var bench: MoveBench
var pose := {}
var solids: Array[Dictionary] = [] ## {x: Transform3D, half: Vector3}
var log_ := {}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args().slice(1)
	var world := Node3D.new()
	add_child(world)
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	(load(OS.get_environment("SHOT")) as GDScript).new()._stage(world, "sun")
	(world.get_child(world.get_child_count() - 1) as Node3D).position.y = -20.0
	cam = Camera3D.new()
	cam.fov = 46.0
	world.add_child(cam)
	RenderingServer.render_loop_enabled = false # frames are drawn only for the shots; needs --fixed-fps
	var only := a[1].split(",") if a.size() > 1 else PackedStringArray(["hang", "shimmy", "climb", "mantle", "swing", "banner", "vault"])
	for s in only:
		bench = MoveBench.new()
		world.add_child(bench)
		solids.clear()
		await call("_" + s)
		bench.queue_free()
		await get_tree().process_frame
		for k: String in log_:
			var v: Array = log_[k]
			v.sort()
			print("%-8s %-6s median %4.0f  worst %4.0f  deepest %4.0f mm  (%d)" % [s, k, v[v.size() / 2], v[-1], v[0], v.size()])
		log_.clear()
	var w := shots[0].get_width()
	var h := shots[0].get_height()
	var cols := 5
	var sheet := Image.create(w * cols, h * ceili(shots.size() / float(cols)), false, Image.FORMAT_RGB8)
	for i in shots.size():
		sheet.blit_rect(shots[i], Rect2i(0, 0, w, h), Vector2i(w * (i % cols), h * (i / cols)))
	sheet.save_png(a[0])
	get_tree().quit()


func _hang() -> void:
	var p := await _on_wall()
	await _watch(20, ["hands", "feet"])
	await _shoot(p, [[Vector3(1.9, 0.5, 0.35), 1.25], [Vector3(1.0, 1.2, 1.4), 1.55], [Vector3(0.75, 0.55, 0.12), 1.85]])


func _shimmy() -> void:
	var p := await _on_wall()
	bench.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void: i.dir = Vector3.RIGHT)
	await bench.ticks(14)
	await _watch(40, ["hands", "feet"])
	await _shoot(p, [[Vector3(1.0, 1.3, 1.7), 1.45]])
	await _watch(8, ["hands", "feet"])
	await _shoot(p, [[Vector3(1.0, 1.3, 1.7), 1.45]])


func _climb() -> void:
	bench.floor_at(0.0, 6.0)
	_box(Vector3(-3, 0, -4), Vector3(6, 7, 4))
	var c := ClimbSurface.make("trellis", Vector2(1.6, 6.8), Vector3(0, 0, 0.05), Vector3.BACK)
	bench.add_child(c)
	for m: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
		solids.append({"x": m.global_transform, "half": (m.mesh as BoxMesh).size * 0.5})
	for m in c.get_node("Mesh").get_children():
		solids.append({"x": (m as Node3D).global_transform, "half": ((m as MeshInstance3D).mesh as BoxMesh).size * 0.5})
	var p := _spawn(Vector3(0.1, 0.05, 0.8), F)
	bench.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void: i.dir = F)
	await bench.until(func() -> bool: return p.state == &"climb" and p.global_position.y > 1.0)
	await _watch(12, ["hands", "feet"])
	await _shoot(p, [[Vector3(1.7, 0.6, 1.0), 1.0], [Vector3(0.9, 0.8, 1.2), 1.55]])
	await _watch(9, ["hands", "feet"])
	await _shoot(p, [[Vector3(1.7, 0.6, 1.0), 1.0]])


func _mantle() -> void:
	var p := await _on_wall()
	bench.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void: i.dir = F)
	await bench.until(func() -> bool: return p.state == &"mantle")
	for k in 4:
		await _watch(7, ["hands"])
		await _shoot(p, [[Vector3(2.3, 0.9, 0.9), 1.1]])


func _swing() -> void:
	_box(Vector3(-3, -4, 0), Vector3(6, 4, 8))
	var l := SwingLine.make(Vector3(-4, 1.9, -3.2), Vector3(4, 1.9, -3.2))
	bench.add_child(l)
	var p := _spawn(Vector3(0, 0.05, 5), F)
	var c := {"j": false}
	bench.drive(func(i: PlayerIntent, pl: Player, _dt: float) -> void:
		i.dir = F
		i.jump_held = pl.state != &"swing"
		if not c.j and pl.global_position.z < 0.2:
			i.jump = true
			c.j = true)
	await bench.until(func() -> bool: return p.state == &"swing")
	await bench.ticks(10)
	for k in 2:
		for n in 10:
			solids.assign([{"x": Transform3D(Basis.IDENTITY, p.pose_info.get("line_point", Vector3.ZERO)), "half": Vector3(3, 0.006, 0.006)}])
			await _watch(1, ["hands"])
		await _shoot(p, [[Vector3(1.9, 0.3, -1.2 if k == 0 else 1.2), 0.0]])


func _banner() -> void:
	_box(Vector3(-3, -8, 0), Vector3(6, 8, 6))
	var b := Banner.make_banner(Vector3(0, 0, -0.05), Vector3(0, -7, -0.05), F, 1.6, 1, false)
	bench.add_child(b)
	var p := _spawn(Vector3(0, -1.2, -0.42), Vector3.BACK)
	bench.drive(func(_i: PlayerIntent, _p: Player, _dt: float) -> void: pass)
	await get_tree().process_frame
	p.go(&"banner", {"banner": b, "speed": 2.0})
	await bench.ticks(20)
	solids.assign([{"x": Transform3D(Basis.IDENTITY, Vector3(0, -3.5, -0.05)), "half": Vector3(0.8, 3.5, 0.01)}])
	await _watch(10, ["hands", "feet"])
	await _shoot(p, [[Vector3(1.6, 0.6, -1.3), 1.2]])


func _vault() -> void:
	bench.floor_at(0.0, 12.0)
	_box(Vector3(-3, 0, -0.4), Vector3(6, 1.0, 0.4))
	var p := _spawn(Vector3(0, 0.05, 5), F)
	bench.drive(func(i: PlayerIntent, _p: Player, _dt: float) -> void:
		i.dir = F
		i.run = true)
	await bench.until(func() -> bool: return p.state == &"vault")
	for k in 6:
		await _watch(3, ["hands"])
		await _shoot(p, [[Vector3(-2.2, 0.6, -1.0), 0.3]])


## ---- helpers -------------------------------------------------------------

func _on_wall() -> Player:
	_box(Vector3(-4, -5, -4), Vector3(8, 5, 4))
	var p := _spawn(Vector3(0, 0.05, -0.4), Vector3.BACK)
	bench.drive(func(i: PlayerIntent, pl: Player, _dt: float) -> void: i.let_go = pl.state == &"ground")
	await bench.until(func() -> bool: return p.move_name() == &"hang", 60)
	bench.drive(func(_i: PlayerIntent, _p: Player, _dt: float) -> void: pass)
	await bench.ticks(40)
	return p


func _spawn(at: Vector3, facing: Vector3) -> Player:
	var p := bench.spawn(at, facing)
	var v := (p.find_children("*", "PlayerVisual", true, false)[0] as PlayerVisual).body as CharacterVisual
	v.skeleton.skeleton_updated.connect(func() -> void:
		for i in v.skeleton.get_bone_count():
			pose[v.skeleton.get_bone_name(i)] = v.skeleton.global_transform * v.skeleton.get_bone_global_pose(i))
	return p


func _box(from: Vector3, size: Vector3) -> void:
	bench.box(from, size)
	solids.append({"x": Transform3D(Basis.IDENTITY, from + size * 0.5), "half": size * 0.5})


## Distance to the nearest solid, negative inside.
func _gap(q: Vector3) -> float:
	var best := 9.0
	for s in solids:
		var d := (((s.x as Transform3D).affine_inverse() * q).abs() - (s.half as Vector3))
		best = minf(best, d.max(Vector3.ZERO).length() + minf(maxf(d.x, maxf(d.y, d.z)), 0.0))
	return best


func _watch(n: int, what: Array) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame
		var info := bench.player.pose_info
		var u: float = info.progress
		if OS.has_environment("TRACE"):
			var vis := (bench.player.find_children("*", "PlayerVisual", true, false)[0] as PlayerVisual)
			var v := vis.body as CharacterVisual
			var line := "u %.2f sag %.2f w %.2f shoulder-target %.2f" % [u, vis._sag, v._hand[0].influence, (pose["LeftArm"] as Transform3D).origin.distance_to(v._hand_target[0].global_position)]
			for b: String in ["ForeArm", "Hand", "Index1", "Index3", "Ring3"]:
				line += "  %s %.0f" % [b, _gap((pose["Left" + b] as Transform3D).origin) * 1000.0]
			print(line)
		for side: String in ["Left", "Right"]:
			# In timed moves only while the clip has that hand planted.
			var planted := true
			if info.state == &"mantle":
				planted = u < 0.58
			elif info.state == &"vault":
				planted = side == "Left" and u > 0.2 and u < 0.5
			if "hands" in what and planted:
				var near := 9.0
				for b: String in ["Hand", "Index1", "Index2", "Index3", "Middle1", "Middle2", "Middle3", "Ring2", "Ring3"]:
					near = minf(near, _gap((pose[side + b] as Transform3D).origin))
				_note(side[0] + " hand", near * 1000.0 - 9.0) # joints lie 9 mm under the skin
			if "feet" in what:
				var near := 9.0
				for q: Vector3 in _sole(side):
					near = minf(near, _gap(q))
				_note(side[0] + " sole", near * 1000.0)


## Toe tip, ball and heel of a boot.
func _sole(side: String) -> Array[Vector3]:
	var t: Transform3D = pose[side + "ToeBase"]
	var f: Transform3D = pose[side + "Foot"]
	return [t * Vector3(0, -0.027, -0.075), t * Vector3(0, -0.027, 0), f * Vector3(0, -0.092, 0.045)]


func _note(k: String, v: float) -> void:
	if not log_.has(k):
		log_[k] = []
	(log_[k] as Array).append(v)


## Views: [offset from the player's origin, height looked at].
func _shoot(p: Player, views: Array) -> void:
	get_tree().paused = true
	for v: Array in views:
		var to := p.global_position + UP * float(v[1])
		if p.state == &"swing":
			to = (p.pose_info.line_point as Vector3) + (p.global_position - p.pose_info.line_point) * 0.3
		cam.look_at_from_position(to + (v[0] as Vector3), to)
		RenderingServer.render_loop_enabled = true
		for i in 2:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		RenderingServer.render_loop_enabled = false
		img.convert(Image.FORMAT_RGB8)
		shots.append(img)
	get_tree().paused = false
