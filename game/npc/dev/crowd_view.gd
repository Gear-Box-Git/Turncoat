extends Node
## The real city with its people, from fixed places: draw calls with and without
## them, and a picture of each.
##   godot --path game --fixed-fps 60 -s "$PWD/tools/characters/preview/late.gd" -- res://npc/dev/crowd_view.gd out [people] [seconds] [job] [only this view]
## Writes out_<view>.png.

const VIEWS := {"market": [Vector3(47, 2.3, 46), Vector3(62, 1.0, 44)], "square": [Vector3(26, 2.4, 32), Vector3(6, 1.0, 16)],
	"street": [Vector3(8, 2.3, 52), Vector3(8, 1.0, 30)]}


func _ready() -> void:
	var a := OS.get_cmdline_user_args().slice(1)
	RenderingServer.render_loop_enabled = false # drawn only for the shots; needs --fixed-fps
	get_window().disable_3d = true
	var play := Play.new()
	play.cfg = {"job": a[3] if a.size() > 3 else "first_wash", "day": 0, "quiet": true, "crowd": int(a[1]) if a.size() > 1 else 80, "fresh": true}
	add_child(play)
	while not play.ready_to_play:
		await get_tree().process_frame
	play.hud.visible = false
	play.coach.process_mode = Node.PROCESS_MODE_DISABLED
	play.player.set_control(false)
	play.rig.set_process(false)
	play.rig.set_physics_process(false)
	play.rig.camera.top_level = true
	for v: String in VIEWS:
		if a.size() > 4 and a[4] != v:
			continue
		var from: Vector3 = VIEWS[v][0]
		play.player.warp(Transform3D(Basis(), Vector3(from.x, 0.1, from.z)))
		play.rig.camera.look_at_from_position(from, VIEWS[v][1])
		for i in int(float(a[2]) * 60.0 if a.size() > 2 else 240.0):
			await get_tree().physics_frame
		play.rig.camera.look_at_from_position(from, VIEWS[v][1])
		get_window().disable_3d = false
		RenderingServer.render_loop_enabled = true
		var draws := {}
		for show: bool in [false, true]:
			play.crowd.visible = show
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			draws[show] = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [a[0], v])
		RenderingServer.render_loop_enabled = false
		get_window().disable_3d = true
		var near := play.crowd.people.filter(func(n: Npc) -> bool: return n.global_position.distance_to(from) < 45.0).size()
		print("%s: city %d draws, with people %d; %d people, %d within 45 m; crowd step %.2f ms" % [v, draws[false], draws[true], play.crowd.people.size(), near, play.crowd.cost_ms])
	get_tree().quit()
