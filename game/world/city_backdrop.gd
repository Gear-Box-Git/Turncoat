class_name CityBackdrop
extends RefCounted
## Roofs beyond the edge of the map, so a high perch looks over a whole town.
## Cheap versions: no colliders, plain walls, roofs still in the quarter's colour.

static func build(m: CityBuilding) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for ring in 5:
		var r := 104.0 + ring * 15.0
		var n := int(r * 2.0 / 15.0)
		for side in 4:
			for i in n:
				var t := -r + (i + 0.5) * r * 2.0 / n + rng.randf_range(-1.5, 1.5)
				var o := r + rng.randf_range(-2.0, 2.0)
				var p: Vector3 = [Vector3(t, 0, o), Vector3(o, 0, t), Vector3(t, 0, -o), Vector3(-o, 0, t)][side]
				var q := Quarter.at(p)
				if q == Quarter.BLUE and p.x < -58.0:
					continue # open water
				if absf(p.x) < 6.0 or absf(p.z) < 6.0:
					continue
				var w := rng.randf_range(8.0, 12.5)
				var d := rng.randf_range(8.0, 12.0)
				var f := rng.randi_range(2, 3) + (1 if q == Quarter.RED else 0) + (1 if ring > 2 else 0)
				m.make({"id": "back_%d_%d_%d" % [ring, side, i], "pos": p, "size": Vector2(w, d), "floors": f, "quarter": q, "dye": Quarter.dye(q),
					"roof": "flat" if rng.randf() < 0.18 else ("gable_x" if w > d else "gable_z"), "rot": rng.randf_range(-7, 7), "plain": true, "backdrop": true,
					"win": "a", "glaze": 0.8, "no_band": ring > 1})
