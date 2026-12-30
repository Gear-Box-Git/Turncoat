extends TestCase
## City.light_at and City.indoors.


func test_lantern_pools_at_night() -> void:
	var c := City.build({"backdrop": false, "weather": "night"})
	add_child(c)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var lamp: Node3D = get_tree().get_nodes_in_group(&"city_lantern")[0]
	var under := Vector3(lamp.position.x + 0.8, 0.0, lamp.position.z + 0.8)
	check(c.light_at(under) > 0.6, "under a lantern %.2f" % c.light_at(under))
	check(c.light_at(Vector3(0, 60, 0)) < 0.2, "far from any lantern %.2f" % c.light_at(Vector3(0, 60, 0)))
	c.weather.change("clear", 0.01)
	c.weather._process(0.1)
	eq(c.light_at(under), 1.0)
	c.queue_free()


func test_indoors() -> void:
	var c := City.build({"backdrop": false})
	add_child(c)
	await get_tree().physics_frame
	for id: String in ["market_house", "jail", "dome_hall", "purple_room"]:
		check(c.indoors(c.marker(id).origin + Vector3.UP * 1.6), id)
	for id: String in ["dome_door", "dome_balcony", "jail_door", "yellow_edge"]:
		check(not c.indoors(c.marker(id).origin + Vector3.UP * 1.6), id + " is outside")
	c.queue_free()


func test_the_sun_comes_through_the_dome_windows() -> void:
	var whole := CityKit.mesh(&"drum")
	var open := CityBatch._unglazed(whole)
	var panes := 0
	for k in whole.get_surface_count():
		panes += (whole.surface_get_array_index_len(k) - open.surface_get_array_index_len(k)) / 3
	eq(panes, 48, "two faces of two triangles for each of twelve windows cast nothing")


func test_the_dome_lamps_follow_the_day() -> void:
	var c := City.build({"index": 0, "wash": [1], "weather": "clear", "job": ""})
	add_child(c)
	c.weather.change("clear", 0.01, 0.3)
	c.weather._process(0.1)
	var sunny := {}
	for l: Light3D in get_tree().get_nodes_in_group(&"city_day_lamp"):
		sunny[l] = l.light_energy
		near(l.light_energy, (l.get_meta(&"power") as Vector2).y, 0.1, "by day")
	eq(sunny.size(), 3)
	c.weather.change("night", 0.01, 0.3)
	c.weather._process(0.1)
	for l: Light3D in sunny:
		near(l.light_energy, (l.get_meta(&"power") as Vector2).x, 0.1, "at night")
	c.free()


## Red's lanes lie deep between the houses, the square is open, and so is every roof.
func test_streets_lie_in_shade() -> void:
	var c := City.build({"backdrop": false})
	var img := StreetShade.texture(c.buildings()).get_image()
	var deep := func(p: Vector3) -> Color:
		return img.get_pixelv(Vector2i(((Vector2(p.x, p.z) / StreetShade.SPAN + Vector2(0.5, 0.5)) * img.get_width()).floor()))
	check(deep.call(Vector3(0, 0, 26)).r < 0.06, "the square lies open")
	check(deep.call(Vector3(-48.8, 0, 40)).r > 0.2, "a lane in Red is shut in, %.2f" % deep.call(Vector3(-48.8, 0, 40)).r)
	for b: Dictionary in c.buildings():
		if b.floors == 2:
			var over: Color = deep.call(b.pos)
			check(over.r > over.a, "%s: more light above the roofs than in the street" % b.id)
	c.free()
