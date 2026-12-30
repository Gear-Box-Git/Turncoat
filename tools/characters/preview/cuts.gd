extends Node
## A dozen of each townsperson walking, at street distance: do coats, skirts and
## sleeves differ?
##   godot --fixed-fps 60 --path game -s <late.gd> -- <this> out.png [metres [x]]    (needs env SHOT)

const DYES := [2, 4, 2, 4, 1, 3]


func _ready() -> void:
	var a := OS.get_cmdline_user_args().slice(1)
	var world := Node3D.new()
	add_child(world)
	(load(OS.get_environment("SHOT")) as GDScript).new()._stage(world, "sun")
	for i in 36:
		var v := CharacterVisual.create("folk_" + "abcdef"[i % 6], true)
		world.add_child(v)
		v.vary(i / 6 + (i % 6) * 5)
		v.set_dye(DYES[i % 6], DYES[i % 6])
		v.position = Vector3((i % 12) * 1.0 - 5.5, 0, -(i / 12) * 2.4)
		v.rotation.y = PI + (0.5 if i / 12 == 1 else -0.35) + (PI if i % 5 == 4 else 0.0)
		v.play([&"walk", &"idle_hip", &"walk", &"idle"][i % 4])
		v.player.seek(i * 0.13)
	var cam := Camera3D.new()
	var far := float(a[1]) if a.size() > 1 else 9.0
	cam.fov = rad_to_deg(2.0 * atan((3.2 if a.size() < 3 else 1.5) / far))
	world.add_child(cam)
	cam.look_at_from_position(Vector3(float(a[2]) if a.size() > 2 else 0.0, 2.2, far), Vector3(float(a[2]) if a.size() > 2 else 0.0, 0.95, -1.0))
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
