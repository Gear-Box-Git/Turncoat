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
