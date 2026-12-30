extends TestCase


func _grid() -> StreetGraph:
	return StreetGraph.from_data({
		"nodes": [
			{"id": "a", "pos": [0, 0, 0]}, {"id": "b", "pos": [20, 0, 0]}, {"id": "c", "pos": [20, 0, 20]},
			{"id": "d", "pos": [0, 0, 20]}, {"id": "r1", "pos": [10, 6, 10], "roof": true}, {"id": "r2", "pos": [16, 6, 10], "roof": true},
		],
		"edges": [{"a": "a", "b": "b", "width": 4}, {"a": "b", "b": "c"}, {"a": "c", "b": "d"}, {"a": "d", "b": "a"}, {"a": "r1", "b": "r2"}],
		"climbs": [{"a": "a", "b": "r1"}],
	})


func test_build_and_nearest() -> void:
	var g := _grid()
	eq(g.node_count(), 6)
	eq(g.edge_count(), 6)
	eq(g.islands(), 1)
	eq(g.nearest_node(Vector3(19, 0, 1)), 1)
	eq(g.nearest_node(Vector3(15, 0, 10), true), 5)
	var on := g.nearest_on(Vector3(9, 0, 1.5))
	check(on.pos.is_equal_approx(Vector3(9, 0, 0)), "projects on the edge")
	eq(on.edge, 0)
	check(g.nearest_on(Vector3(300, 0, 0)).edge >= 0, "far away still answers")


func test_route_does_not_double_back() -> void:
	var g := _grid()
	eq(g.route(Vector3(4, 0, 0), Vector3(16, 0, 0)).size(), 0, "same street: straight there")
	eq(g.route(Vector3(4, 0, 0), Vector3(20, 0, 16)), PackedInt32Array([1]), "only the corner between")


func test_avoid_and_roofs() -> void:
	var g := _grid()
	eq(g.route(Vector3(4, 0, 0), Vector3(16, 0, 0), false, 0), PackedInt32Array([0, 3, 2, 1]), "the long way round")
	eq(g.route(Vector3(4, 0, 0), Vector3(16, 6, 10)).has(4), false, "townsfolk stay down")
	check(g.route(Vector3(0, 0, 4), Vector3(14, 6, 10), true).has(4), "wardens may climb")


func test_lane_keeps_to_one_side() -> void:
	var g := _grid()
	var there := g.points(PackedInt32Array([0, 1]), 1.0)
	var back := g.points(PackedInt32Array([1, 0]), 1.0)
	check(there[0].z > 1.0 and back[0].z < -1.0, "right-hand side both ways: %s %s" % [there, back])


func test_empty_graph_is_harmless() -> void:
	var g := StreetGraph.new()
	eq(g.nearest_node(Vector3.ZERO), -1)
	eq(g.route(Vector3.ZERO, Vector3.ONE).size(), 0)
