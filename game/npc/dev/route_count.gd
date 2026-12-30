extends Node
## Plays a job with the bot and counts who is in the player's picture while he
## is down in the streets, whenever he can see further than 15 m ahead: close to
## a wall there is nobody to see, however full the street behind him.
##   godot --headless --fixed-fps 60 --path game -s "$PWD/tools/characters/preview/late.gd" -- res://npc/dev/route_count.gd job/day/route ...


func _ready() -> void:
	for a in OS.get_cmdline_user_args().slice(1):
		await _play(a.split("/"))
	get_tree().quit()


func _play(what: PackedStringArray) -> void:
	var p := Play.new()
	p.cfg = {"job": what[0], "day": int(what[1]), "route": what[2], "bot": true, "quiet": true, "fresh": true}
	add_child(p)
	while not p.ready_to_play:
		await get_tree().process_frame
	var seen := {}
	var next := 0.0
	var walls := 0
	while not p.runner.finished and p.bot.gave_up == "" and p.runner.time < 200.0:
		await get_tree().physics_frame
		if p.runner.time < next:
			continue
		next = p.runner.time + 0.5
		var at := p.player.global_position
		if at.y > 1.5:
			continue
		if not _open(p.rig.camera):
			walls += 1
			continue
		var e: int = p.city.streets.nearest_on(at).edge
		var kind := "square" if Vector2(at.x, at.z).length() < 34.0 else "wide street" if e >= 0 and p.city.streets.width[e] >= 4.5 else "lane"
		seen[kind] = seen.get(kind, []) + [_on_screen(p)]
	var out := PackedStringArray()
	for kind: String in seen:
		var n: Array = seen[kind]
		n.sort()
		out.append("%s %d (%d-%d, %d s)" % [kind, n[n.size() / 2], n[n.size() / 10], n[n.size() * 9 / 10], n.size() / 2])
	print("ROUTE %s: %d people; %s; %d s at a wall; caught %d" % ["/".join(what), p.crowd.people.size(), ", ".join(out), walls / 2, p.runner.caught])
	p.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _on_screen(p: Play) -> int:
	var cam := p.rig.camera
	var n := 0
	for who in p.crowd.people:
		var at := who.position + Vector3.UP * 1.3
		if at.distance_to(cam.global_position) < 60.0 and cam.is_position_in_frustum(at) and cam.get_world_3d().direct_space_state.intersect_ray(
				PhysicsRayQueryParameters3D.create(cam.global_position, at, 1)).is_empty():
			n += 1
	return n


func _open(cam: Camera3D) -> bool:
	var way := (-cam.global_basis.z * Vector3(1, 0, 1)).normalized()
	for turn: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:
		var to := cam.global_position + way.rotated(Vector3.UP, turn) * 15.0
		if cam.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, to, 1)).is_empty():
			return true
	return false
