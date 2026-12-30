extends Node
## Walks and runs a mock player with a camera at its back through all four
## quarters and counts who is on screen, by kind of place; and how fast a wrong
## colour would be noticed.
##   godot --headless --fixed-fps 60 --path game -s "$PWD/tools/characters/preview/late.gd" -- res://npc/dev/street_count.gd [people] [seconds] [speed] [seed]

const TOUR: Array[Vector2] = [Vector2(8, 20), Vector2(42, 46), Vector2(70, 46), Vector2(60, 10), Vector2(50, -46), Vector2(14, -46), Vector2(0, -26),
	Vector2(-20, -46), Vector2(-60, -46), Vector2(-50, -2), Vector2(-50, 40), Vector2(-20, 50), Vector2(0, 60), Vector2(8, 20)]
const STEP := 1.0 / 60.0

var _city: City
var _crowd: Crowd
var _player := MockPlayer.new()
var _cam := Camera3D.new()


func _ready() -> void:
	var a := OS.get_cmdline_user_args().slice(1)
	var people := int(a[0]) if a.size() > 0 else 80
	var seconds := float(a[1]) if a.size() > 1 else 240.0
	_player.speed = float(a[2]) if a.size() > 2 else 4.6
	SoundPool.muted = true
	Settings.values["difficulty"] = 1
	Game.suspicion.reset()
	_city = City.build({"index": 0, "wash": [Dye.YELLOW], "weather": "clear", "wind": 0.3, "backdrop": false})
	add_child(_city)
	await get_tree().physics_frame
	add_child(_player)
	_player.position = Vector3(8, 0, 20)
	_player.coat.set_dry(Dye.PURPLE)
	Game.player = _player
	Game.quarter = Quarter.at(_player.position)
	_cam.fov = 70.0
	add_child(_cam)
	_cam.make_current()
	_film(Vector3.FORWARD, 1.0)
	_crowd = Crowd.new()
	_crowd.auto = false
	add_child(_crowd)
	_crowd.setup(_city.streets, _city.spots(), _city.flows(), int(a[3]) if a.size() > 3 else 5)
	_crowd.auto_throw_out = false
	_crowd.spawner.populate(people, 10)
	await get_tree().physics_frame
	var seen := {}
	var filled := 0.0
	var watched := 0
	var cost := 0.0
	var steps := int(seconds / STEP)
	var from := _player.position
	for i in steps:
		if _player.route.is_empty():
			for p in TOUR:
				for q in _city.streets.points(_city.streets.route(from, Vector3(p.x, 0, p.y)), 0.3):
					_player.route.append(q)
				from = Vector3(p.x, 0, p.y)
		var before := _player.position
		_player.step(STEP)
		_film(_player.position - before, STEP * 3.0)
		_crowd.step(STEP)
		cost += _crowd.last_ms
		filled += Game.suspicion.notice
		watched += int(_crowd.sight.watchers > 0)
		Game.suspicion.reset()
		if i % 60 == 59:
			var kind := _place(_player.position)
			seen[kind] = seen.get(kind, []) + [_on_screen()]
		if i % 600 == 0:
			await get_tree().process_frame
	for kind: String in seen:
		var n: Array = seen[kind]
		n.sort()
		print("COUNT %s: middle %d, least %d, most %d on screen (%d s)" % [kind, n[n.size() / 2], n[0], n[-1], n.size()])
	print("COUNT %d people; notice fills %.3f a second, somebody watching %.2f of the time; %.2f ms a step" % [_crowd.people.size(), filled / seconds, float(watched) / steps, cost / steps])
	get_tree().quit()


func _place(p: Vector3) -> String:
	if Vector2(p.x, p.z).length() < 34.0:
		return "square"
	var wide := _city.streets.width[_city.streets.nearest_on(p).edge]
	if Quarter.at(p) == Quarter.YELLOW and wide >= 5.0:
		return "market"
	return "main street" if wide >= 4.5 else "lane"


func _film(way: Vector3, share: float) -> void:
	way.y = 0.0
	if way.length() > 0.001:
		var back := -way.normalized() * 3.6
		var from := _player.position + Vector3.UP * 1.5
		var to := _player.position + back + Vector3.UP * 2.2
		var hit := _cam.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
		if not hit.is_empty():
			to = from.lerp(hit.position, 0.9)
		_cam.position = _cam.position.lerp(to, minf(1.0, share * 2.0))
		_cam.basis = _cam.basis.slerp(Basis.looking_at(way.normalized() + Vector3.DOWN * 0.08), share).orthonormalized()
	_cam.force_update_transform()


func _on_screen() -> int:
	var n := 0
	for p in _crowd.people:
		var at := p.position + Vector3.UP * 1.3
		if at.distance_to(_cam.position) < 60.0 and _cam.is_position_in_frustum(at) \
				and _cam.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(_cam.position, at, 1)).is_empty():
			n += 1
	return n
