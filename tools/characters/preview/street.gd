extends Node3D
## People at their business in the real city, a few steps from Ilo.
##   godot --fixed-fps 60 --path game -s <late.gd> -- <this> out.png [weather]
## Top: the gameplay camera. Bottom: closer. Columns: a seller calling, someone
## folding, a talking circle, a warden shading the eyes, a seen change (a gasp,
## then a pointing arm), and the catch at three moments.

const UP := Vector3.UP
var play: Play
var near_cam := Camera3D.new()
var rows: Array = [[], []]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args().slice(1)
	RenderingServer.render_loop_enabled = false # drawn only for the shots; needs --fixed-fps
	get_window().disable_3d = true
	play = Play.new()
	play.process_mode = Node.PROCESS_MODE_PAUSABLE
	play.cfg = {"job": "first_wash", "day": 0, "route": "hatch", "bot": false, "quiet": true, "dye": "yellow"}
	Game.start_dye = Dye.YELLOW
	add_child(play)
	near_cam.fov = 34.0
	add_child(near_cam)
	while not play.ready_to_play:
		await get_tree().process_frame
	play.hud.visible = false
	play.coach.process_mode = Node.PROCESS_MODE_DISABLED
	if a.size() > 1:
		play.city.weather.change(a[1], 0.0)
	play.player.set_control(false)
	play.crowd.immune_until = INF
	await _ticks(600)
	for g: StringName in [&"call", &"fold", &"talk"]:
		var n := _find(g)
		for t in 60: # they come and go
			if n:
				break
			await _ticks(30)
			n = _find(g)
		if n == null:
			print("nobody does ", g)
		else:
			await _visit(n)
			await _ticks(80)
			for t in 600: # till the sheet is held wide
				if g != &"fold" or n.gesture != g or absf(n.look.clip_t - 0.7) < 0.1:
					break
				await _ticks(1)
				if t == 599: print("DBG at stuck ", n.look.clip, n.look.clip_t, n.look.clip_speed, n.look.visible, n.look.actor, n.distance_to_player(), n.look.bake.length[n.look.clip])
			await _shoot(String(g), n)
	var w := play.crowd.wardens[0]
	for t in 1800: # till one stops and looks
		await get_tree().physics_frame
		w = null
		for x in play.crowd.wardens:
			if x.gesture == &"shade_eyes" and x.state == Warden.State.PATROL and not x.walking() and not x.on_roof and x._seek_t > 1.5:
				w = x
		if w:
			break
	if w:
		await _visit(w)
		await _ticks(35)
		await _shoot("shade", w)
	# Somebody sees the coat change.
	var witness := _find(&"talk")
	for t in 20: # till one who isn't busy has Ilo in view
		for n in play.crowd.people:
			if n is Townsfolk and n.gesture == &"talk" and not n.busy and not n.walking() and _front(n) != Vector3.INF:
				witness = n
				await _visit(n)
				await _ticks(20)
				if n in play.crowd.sight.witnesses():
					break
		if witness in play.crowd.sight.witnesses():
			break
		await _ticks(60)
	play.crowd.immune_until = 0.0
	play.player.coat.touch(Dye.RED)
	await _ticks(34)
	await _shoot("gasp", witness)
	await _ticks(100)
	await _shoot("point", witness)
	# And the end of it.
	w = play.crowd.nearest_warden(play.player.global_position)
	Game.suspicion.raise(play.player.coat.dye)
	play.crowd.net.tell(w.id, play.player.coat.dye)
	for i in 300:
		w.place(play.player.global_position + play.player.facing * 0.8)
		w.yaw = atan2(play.player.facing.x, play.player.facing.z)
		w.sees = true
		play.crowd.hunt.sighting()
		await get_tree().physics_frame
		if play.crowd.hunt.catching():
			break
	print("catching: ", play.crowd.hunt.catching())
	for wait: int in [22, 32, 40]:
		await _ticks(wait)
		await _shoot("caught", w)
	var size: Vector2i = (rows[0][0] as Image).get_size()
	var sheet := Image.create(size.x * (rows[0] as Array).size(), size.y * 2, false, Image.FORMAT_RGB8)
	for r in 2:
		for i in (rows[r] as Array).size():
			sheet.blit_rect(rows[r][i], Rect2i(Vector2i.ZERO, size), Vector2i(size.x * i, size.y * r))
	sheet.save_png(a[0])
	get_tree().quit()


func _find(g: StringName) -> Npc:
	var best: Npc = null
	for n: Npc in play.crowd.people:
		if n.gesture == g and not n.walking() and n is Townsfolk and _front(n) != Vector3.INF \
				and (best == null or n.position.distance_to(play.player.global_position) < best.position.distance_to(play.player.global_position)):
			best = n
	return best


## A free place to stand a few steps before someone.
func _front(n: Npc) -> Vector3:
	var chest := n.position + UP * 1.2
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		var d := (-n.global_basis.z).rotated(UP, turn)
		var hit := play.crowd.ray(chest, chest + d * 5.5, 1)
		if hit.is_empty():
			return n.position + d * 2.4
	return Vector3.INF


func _visit(n: Npc) -> void:
	var at := _front(n)
	if at == Vector3.INF:
		at = n.position - n.global_basis.z * 2.0
	var to := (n.position - at) * Vector3(1, 0, 1)
	play.player.warp(Transform3D(Basis.looking_at(to), at + UP * 0.05))
	play.rig.yaw = atan2(-to.x, -to.z) + 0.35
	play.rig.snap()
	await _ticks(2)


func _shoot(what: String, who: Npc) -> void:
	print("%s at %s: %s %s" % [what, who.position.snappedf(0.1), who.gesture, who.look.actor.current() if who.look.actor else ""])
	get_tree().paused = true
	for r in 2:
		var cam := play.rig.camera
		if r == 1:
			cam = near_cam
			var at := who.position + UP * 1.15
			var from := play.player.global_position + UP * 1.6
			var d := (from - at) * Vector3(1, 0, 1)
			d = d.normalized().rotated(UP, -0.7 if what == "call" else 0.9)
			near_cam.look_at_from_position(at + d * 3.4 + UP * 0.4, at)
		cam.make_current()
		get_window().disable_3d = false
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		RenderingServer.render_loop_enabled = false
		get_window().disable_3d = true
		img.convert(Image.FORMAT_RGB8)
		rows[r].append(img)
	play.rig.camera.make_current()
	get_tree().paused = false


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
