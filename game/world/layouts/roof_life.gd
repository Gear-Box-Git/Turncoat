class_name RoofLife
extends RefCounted
## Signs of people on flat roofs: small groups of things in corners that nothing else uses,
## so that no roof is a bare box and no way over it is blocked.

const INSET := 1.15
const ROOM := 2.3 ## metres kept free round ladders, beams, lines and other props


## sets: [[[kind, dx, dz, yaw, dy?], ...], ...] laid out for the corner at +x +z, turned for the others.
static func fill(k: LayoutKit, sets: Array, seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var next := rng.randi() % sets.size()
	for b: Dictionary in k.d.buildings:
		if b.roof != "flat" or b.id == "light":
			continue
		var y := CityBuilding.height(b)
		var used := _used(k, y)
		var corners := [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
		var turn := rng.randi() % 4
		var made := 0
		for i in 4:
			var c: Vector2 = corners[(i + turn) % 4]
			var at := Vector2(b.pos.x + c.x * (b.size.x * 0.5 - INSET), b.pos.z + c.y * (b.size.y * 0.5 - INSET))
			if used.any(func(u: Vector2) -> bool: return u.distance_to(at) < ROOM):
				continue
			for e: Array in sets[next % sets.size()]:
				k.prop(e[0], at.x + e[1] * c.x, at.y + e[2] * c.y, y + (e[4] if e.size() > 4 else 0.0), e[3])
			next += 1
			made += 1
			if made == 2:
				break


## Everything on or against a roof at this height, seen from above.
static func _used(k: LayoutKit, y: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var see := func(p: Vector3) -> void:
		if p.y > y - 1.0 and p.y < y + 5.0:
			out.append(Vector2(p.x, p.z))
	for p: Dictionary in k.d.props:
		see.call(p.pos)
	for key: String in ["beams", "lines", "spars"]:
		for e: Dictionary in k.d[key]:
			see.call(e.a)
			see.call(e.b)
	for e: Dictionary in k.d.climbs:
		see.call(e.pos + Vector3.UP * (e.size as Vector2).y)
	for e: Dictionary in k.d.banners:
		see.call(e.top)
	return out
