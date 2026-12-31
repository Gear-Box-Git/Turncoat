class_name CityProps
extends RefCounted
## Places kit props with their colliders.

## kind -> [collider size, surface]; the box stands on the prop's origin.
const SOLID := {
	"crate": [Vector3(0.82, 0.8, 0.82), &"wood"], "barrel": [Vector3(0.62, 0.9, 0.62), &"wood"], "vat": [Vector3(1.75, 0.92, 1.75), &"wood"],
	"bench": [Vector3(1.6, 0.47, 0.42), &"wood"], "well": [Vector3(2.0, 0.88, 2.0), &"stone"], "cart": [Vector3(1.3, 0.75, 1.9), &"wood"],
	"lamp_post": [Vector3(0.26, 3.4, 0.26), &"metal"], "tree_oak": [Vector3(0.5, 2.6, 0.5), &"wood"], "tree_olive": [Vector3(0.45, 1.6, 0.45), &"wood"],
	"tree_lemon": [Vector3(0.25, 1.5, 0.25), &"wood"], "cypress": [Vector3(0.7, 4.5, 0.7), &"wood"], "hedge": [Vector3(1.0, 1.05, 0.75), &"grass"],
	"topiary": [Vector3(0.6, 1.5, 0.6), &"grass"], "planter": [Vector3(2.0, 0.45, 0.8), &"wood"], "bollard": [Vector3(0.4, 0.62, 0.4), &"metal"],
	"fish_crate": [Vector3(0.86, 0.22, 0.56), &"wood"], "pot_herb": [Vector3(0.45, 0.42, 0.45), &"stone"], "pot_ivy": [Vector3(0.45, 0.42, 0.45), &"stone"],
	"pot_lemon": [Vector3(0.45, 0.42, 0.45), &"stone"], "stall": [Vector3(2.5, 0.92, 1.2), &"wood"], "sack": [Vector3(0.5, 0.55, 0.5), &"cloth"],
	"table_round": [Vector3(3.6, 0.9, 3.6), &"wood"], "shelf": [Vector3(1.85, 2.1, 0.42), &"wood"], "cot": [Vector3(0.9, 0.52, 1.9), &"cloth"],
	"desk": [Vector3(1.6, 0.82, 0.8), &"wood"], "chair": [Vector3(0.42, 0.48, 0.42), &"wood"], "floor_lamp": [Vector3(0.2, 1.8, 0.2), &"metal"], "scaffold": [Vector3(3.6, 0.95, 0.74), &"wood"],
	"gosling": [Vector3(0.46, 0.9, 0.5), &"grass"], "moss_goose": [Vector3(0.9, 1.7, 1.0), &"grass"], "smokestack": [Vector3(2.8, 24.0, 2.8), &"stone"],
}
const HEDGES := ["hedge"]

var batch: CityBatch
var solids: CitySolids
var rng := RandomNumberGenerator.new()


func _init(b: CityBatch, s: CitySolids) -> void:
	batch = b
	solids = s
	rng.seed = 77


static func turned(yaw_deg: float) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(yaw_deg))


func paint(c: Color) -> Color:
	return CityPalette.custom(c, rng.randf())


func put(p: Dictionary) -> void:
	var kind: String = p.kind
	var at: Vector3 = p.pos
	var bs := turned(p.get("yaw", 0.0))
	var col: Color = p.get("tint", Color.WHITE) if not p.has("dye") else Dye.color(p.dye)
	match kind:
		"pole":
			batch.put(&"pole", Transform3D(Basis.from_scale(Vector3(1, p.h, 1)), at), paint(col))
			if p.get("solid", false):
				solids.box(Transform3D(Basis(), at + Vector3(0, p.h * 0.5, 0)), Vector3(0.14, p.h, 0.14), &"wood")
			return
		"pier": # a run of `n` two metre units from pos along yaw
			for i in int(p.n):
				batch.put(&"pier", Transform3D(bs, at + bs * Vector3(0, 0, -1.0 - 2.0 * i)), paint(col))
			solids.box(Transform3D(bs, at + bs * Vector3(0, -0.15, -float(p.n))), Vector3(2.6, 0.3, 2.0 * p.n), &"wood")
			return
		"hedge": # a run of `n` metres along local x
			for i in int(p.get("n", 1)):
				batch.put(&"hedge", Transform3D(bs, at + bs * Vector3(i + 0.5, 0, 0)), paint(col))
			var n := float(p.get("n", 1))
			solids.box(Transform3D(bs, at + bs * Vector3(n * 0.5, 0.52, 0)), Vector3(n, 1.05, 0.72), &"grass")
			return
		"glasshouse":
			_glasshouse(at, bs, int(p.n))
			return
		"ship":
			_ship(at, bs)
			return
		"rowboat":
			batch.put(&"rowboat", Transform3D(bs, at), paint(col))
			solids.box(Transform3D(bs, at + Vector3(0, 0.1, 0)), Vector3(1.2, 0.3, 3.6), &"wood")
			return
		"crane":
			_crane(at, bs)
			return
		"mast":
			batch.put(&"mast", Transform3D(bs, at), paint(col))
			_mast_solids(Transform3D(bs, at), 13.0)
			return
		"pergola":
			batch.put(&"pergola", Transform3D(bs, at), paint(col))
			for x: float in [-1.4, 1.4]:
				for z: float in [-1.4, 1.4]:
					solids.box(Transform3D(bs, at + bs * Vector3(x, 1.25, z)), Vector3(0.16, 2.5, 0.16), &"wood")
			solids.box(Transform3D(bs, at + Vector3(0, 2.72, 0)), Vector3(3.4, 0.16, 3.4), &"wood")
			return
		"fountain":
			batch.put(&"fountain", Transform3D(bs, at), paint(col))
			var c := CylinderShape3D.new()
			c.radius = 2.2
			c.height = 0.72
			solids.add(Transform3D(bs, at + Vector3(0, 0.36, 0)), c, &"stone")
			solids.box(Transform3D(bs, at + Vector3(0, 1.4, 0)), Vector3(0.5, 2.8, 0.5), &"stone")
			return
	if p.has("tilt"): # standing on a tiled slope
		var s := float(p.side)
		bs = (Basis(Vector3.RIGHT, atan(CityBuilding.PITCH) * s) if p.tilt == "gable_x" else Basis(Vector3.BACK, -atan(CityBuilding.PITCH) * s)) * bs
	var k := float(p.get("scale", 1.0))
	batch.put(StringName(kind), Transform3D(bs.scaled(Vector3.ONE * k), at), paint(col))
	if SOLID.has(kind):
		var e: Array = SOLID[kind]
		solids.box(Transform3D(bs, at + Vector3(0, e[0].y * 0.5 * k, 0)), e[0] * k, e[1])
		if not p.has("tilt"):
			batch.ground(Transform3D(bs, at), Vector2(e[0].x, e[0].z) * 0.5 * k)
	if kind == "tree_oak":
		solids.box(Transform3D(bs, at + Vector3(0, 3.3 * k, 0)), Vector3(1.6, 0.3, 1.6) * k, &"wood")


func stall(s: Dictionary) -> void:
	var kind: String = s.kind
	var bs := turned(s.yaw)
	batch.put(StringName("stall_" + kind), Transform3D(bs, s.pos), paint(Dye.color(s.dye)))
	batch.put(StringName("stall_far_" + kind), Transform3D(bs, s.pos), paint(Dye.color(s.dye)))
	solids.box(Transform3D(bs, s.pos + Vector3(0, 0.46, 0)), Vector3(2.5, 0.92, 1.2), &"wood")
	batch.ground(Transform3D(bs, s.pos), Vector2(1.25, 0.6))
	if s.awning:
		for x: float in [-1.3, 1.3]:
			batch.put(&"pole", Transform3D(bs.scaled(Vector3(0.7, 2.75, 0.7)), s.pos + bs * Vector3(x, 0, -0.62)), paint(Color.WHITE))
			batch.put(&"pole", Transform3D(bs.scaled(Vector3(0.7, 2.25, 0.7)), s.pos + bs * Vector3(x, 0, 1.0)), paint(Color.WHITE))


## 6 m wide, 2 m per bay, doors at both ends; walls and roof are real, walkable colliders.
func _glasshouse(at: Vector3, bs: Basis, n: int) -> void:
	var len := n * 2.0
	for i in n:
		batch.put(&"glass_bay", Transform3D(bs, at + bs * Vector3(0, 0, -len * 0.5 + 1.0 + i * 2.0)), paint(Color.WHITE))
	batch.put(&"glass_end", Transform3D(bs, at + bs * Vector3(0, 0, len * 0.5)), paint(Color.WHITE))
	batch.put(&"glass_end", Transform3D(bs * Basis(Vector3.UP, PI), at + bs * Vector3(0, 0, -len * 0.5)), paint(Color.WHITE))
	for s: float in [-1.0, 1.0]:
		solids.box(Transform3D(bs, at + bs * Vector3(3.0 * s, 1.5, 0)), Vector3(0.24, 3.0, len), &"stone")
		var tilt := atan2(2.0, 3.0)
		solids.box(Transform3D(bs * Basis(Vector3.BACK, -tilt * s), at + bs * Vector3(1.5 * s, 4.0, 0)), Vector3(3.65, 0.1, len), &"metal")
		for e: float in [-1.0, 1.0]:
			solids.box(Transform3D(bs, at + bs * Vector3(1.9 * s, 1.5, len * 0.5 * e)), Vector3(2.2, 3.0, 0.2), &"stone")
	for e: float in [-1.0, 1.0]:
		solids.box(Transform3D(bs, at + bs * Vector3(0, 3.6, len * 0.5 * e)), Vector3(3.0, 2.0, 0.12), &"metal")


func _mast_solids(xf: Transform3D, h: float, z := 0.0) -> void:
	solids.box(xf * Transform3D(Basis(), Vector3(0, h * 0.37, z)), Vector3(0.32, h * 0.74, 0.32), &"wood")
	solids.box(xf * Transform3D(Basis(), Vector3(0, h * 0.74 - 0.08, z)), Vector3(1.4, 0.16, 1.4), &"wood")
	solids.box(xf * Transform3D(Basis(), Vector3(0, h * 0.62, z + 0.2)), Vector3(5.0, 0.18, 0.26), &"wood")


## Deck at the given height; hull, bulwarks, hatch, cabin and both masts are solid.
func _ship(at: Vector3, bs: Basis) -> void:
	var xf := Transform3D(bs, at)
	batch.put(&"ship", xf, paint(Color.WHITE))
	solids.box(xf * Transform3D(Basis(), Vector3(0, -1.1, 0.6)), Vector3(4.3, 2.2, 12.6), &"wood")
	for s: float in [-1.0, 1.0]:
		solids.box(xf * Transform3D(Basis(), Vector3(2.15 * s, 0.4, 1.2)), Vector3(0.2, 0.9, 11.0), &"wood")
	solids.box(xf * Transform3D(Basis(), Vector3(0, 0.22, 0.25)), Vector3(1.6, 0.45, 1.9), &"wood")
	solids.box(xf * Transform3D(Basis(), Vector3(0, 1.0, 5.85)), Vector3(2.7, 2.0, 2.0), &"wood")
	_mast_solids(xf, 13.5, -2.6)
	_mast_solids(xf, 11.5, 3.0)


func _crane(at: Vector3, bs: Basis) -> void:
	var xf := Transform3D(bs, at)
	batch.put(&"crane", xf, paint(Color.WHITE))
	solids.box(xf * Transform3D(Basis(), Vector3(0, 0.2, 0)), Vector3(2.6, 0.4, 2.6), &"stone")
	solids.box(xf * Transform3D(Basis(), Vector3(0, 3.6, 0)), Vector3(1.3, 6.6, 1.3), &"wood")
	solids.box(xf * Transform3D(Basis(), Vector3(0, 7.0, 0)), Vector3(1.4, 0.2, 1.4), &"wood")
	var a := Vector3(0, 7.1, -0.4)
	var b := Vector3(0, 9.0, 7.0)
	var tilt := -atan2(b.y - a.y, b.z - a.z)
	solids.box(xf * Transform3D(Basis(Vector3.RIGHT, tilt), (a + b) * 0.5), Vector3(0.32, 0.3, a.distance_to(b)), &"wood")
