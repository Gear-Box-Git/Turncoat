class_name StreetLife
extends RefCounted
## Small scenes in the lanes that had the least to look at. Each leaves the lane free to run
## through and gives the feet something too: planks to cross, steps to a wall top, a row to weave.

const FURS := ["c98a4a", "6d6a66", "e9e2d6", "3a3532"]


static func _cat(k: LayoutKit, kind: String, at: Vector3, yaw: float, fur: int) -> void:
	k.prop(kind, at.x, at.z, at.y, yaw, {"tint": Color(FURS[fur])})


static func blue(k: LayoutKit) -> void:
	# somebody is painting a whale on the blank wall by the square, and has gone to lunch
	var w := k.on_wall("b7", LayoutKit.S, -34.3, 0.75, 0.02)
	k.prop("mural", w.x, w.z, w.y)
	k.prop("scaffold", -34.3, -3.25)
	_cat(k, "cat", Vector3(-33.6, 0.95, -3.2), 40.0, 2)
	k.awning("b7", LayoutKit.S, -41.0, 2.6, {"striped": false})
	# fish hung to dry across the back lane, and everybody who takes an interest
	for x: float in [-34.4, -35.7, -39.2, -40.4]:
		k.prop("fish_line", x, -30.0, 3.35, 90.0)
	k.prop("fish_crate", -36.2, -28.45, 0.0, 4.0)
	k.prop("fish_crate", -35.2, -28.5, 0.0, -9.0)
	k.prop("crate", -40.9, -28.5, 0.0, 6.0)
	_cat(k, "cat_up", Vector3(-40.9, 0.82, -28.55), 150.0, 0)
	_cat(k, "cat_up", Vector3(-38.0, 0.0, -28.6), 110.0, 3)
	for e: Array in [[-36.0, 0.24, -28.4], [-35.0, 0.0, -29.4], [-37.0, 0.0, -29.3], [-34.2, 0.0, -28.7]]:
		k.d.life.append({"kind": "gull", "at": Vector3(e[0], e[1], e[2]), "sit": true})


static func green(k: LayoutKit) -> void:
	# lemons trained along the glasshouse wall, and boxes that make a stair to its top
	for z: float in [-52.4, -56.0, -65.6]:
		k.prop("espalier", 66.83, z, 0.0, -90.0)
		k.d.life.append({"kind": "butterfly", "at": Vector3(66.2, 1.4, z), "n": 2, "wide": 1.0})
	k.prop("crate", 66.38, -59.2, 0.0, 3.0)
	k.prop("crate", 66.38, -60.15, 0.0, -2.0)
	k.prop("crate", 66.4, -60.15, 0.81, 5.0)
	k.prop("basket_lemon", 66.45, -58.2)
	k.prop("basket_lemon", 66.5, -54.2, 0.0, 70.0)
	_cat(k, "cat", Vector3(67.0, 2.3, -63.0), 90.0, 0)
	# a goose clipped from box leads her young over the open square
	k.prop("moss_goose", 76.4, -39.0, 0.0, 100.0)
	for i in 5:
		k.prop("gosling", 74.6 - i * 1.35, -38.9 - 0.5 * sin(i * 1.5), 0.0, [92.0, 80.0, 104.0, 88.0, 140.0][i])
	# supper left out under a lantern in the dark lane, and the moths that come to it
	var l := k.on_wall("g14", LayoutKit.N, 26.2, 2.9)
	k.prop("lantern", l.x, l.z, l.y, LayoutKit.N * 90.0)
	k.d.life.append({"kind": "moth", "at": l + Vector3(0, -0.15, -0.55), "n": 7, "wide": 0.8})
	k.prop("crate", 26.2, -60.62, 0.0, 2.0)
	k.prop("jug", 26.0, -60.7, 0.81)
	k.prop("basket_fruit", 26.4, -60.55, 0.81, 0.0, {"scale": 0.6})
	k.prop("chair", 25.3, -60.65, 0.0, 80.0)
	k.prop("chair", 27.1, -60.7, 0.0, -100.0)
	_cat(k, "cat", Vector3(22.0, 2.3, -64.0), 10.0, 1)
