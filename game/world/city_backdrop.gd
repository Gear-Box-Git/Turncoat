class_name CityBackdrop
extends RefCounted
## Roofs beyond the edge of the map, so a high perch looks over a whole town.
## Cheap versions: no colliders or shadows, plain walls, roofs still in the quarter's colour.
## Behind the first rows the houses stand tall, with works chimneys among them.

const STACKS := [[Vector3(38, 0, -124), 40.0, 2.6], [Vector3(121, 0, -52), 34.0, 2.3], [Vector3(126, 0, 40), 42.0, 2.7], [Vector3(52, 0, 128), 36.0, 2.4], [Vector3(-40, 0, 122), 44.0, 2.8], [Vector3(-124, 0, 62), 35.0, 2.3], [Vector3(-28, 0, -128), 33.0, 2.2]] ## foot, height, radius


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
				var f := rng.randi_range(2, 3) + (1 if q == Quarter.RED else 0) + (rng.randi_range(2, 4) if ring in [2, 3] and q != Quarter.BLUE else rng.randi_range(1, 2) if ring > 1 else 0)
				m.make({"id": "back_%d_%d_%d" % [ring, side, i], "pos": p, "size": Vector2(w, d), "floors": f, "quarter": q, "dye": Quarter.dye(q),
					"roof": "flat" if rng.randf() < 0.18 else ("gable_x" if w > d else "gable_z"), "rot": rng.randf_range(-7, 7), "plain": true, "backdrop": true,
					"win": "a", "glaze": 0.8, "no_band": ring > 1})
	for e: Array in STACKS:
		_stack(m.shell, e[0], e[1], e[2])


## A tapering brick chimney in the merged shell.
static func _stack(shell: CityShell, at: Vector3, high: float, wide: float) -> void:
	shell.aim(at, false)
	shell.seed_v = fposmod(at.x * 0.13, 1.0)
	var rings := [[0.0, 1.0], [high * 0.9, 0.66], [high * 0.9, 0.8], [high * 0.96, 0.8], [high, 0.7]]
	const N := 14
	for k in rings.size() - 1:
		shell.ink(CityShell.BRICK, Color(0.95, 0.84, 0.78) if k == 0 else Color(0.7, 0.62, 0.58))
		for i in N:
			var p: Array[Vector3] = []
			for c: Vector2i in [Vector2i(i, k), Vector2i(i + 1, k), Vector2i(i + 1, k + 1), Vector2i(i, k + 1)]:
				var a := -TAU * c.x / N
				p.append(at + Vector3(cos(a) * wide * rings[c.y][1], rings[c.y][0], sin(a) * wide * rings[c.y][1]))
			var u := TAU * wide / N
			shell.quad(p[0], p[1], p[2], p[3], Vector2(u * i, rings[k][0]), Vector2(u * (i + 1), rings[k][0]), Vector2(u * (i + 1), rings[k + 1][0]), Vector2(u * i, rings[k + 1][0]))
