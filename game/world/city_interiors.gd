class_name CityInteriors
extends RefCounted
## Fits out the rooms a layout lists under `interiors`: {kind, building, ...}.
## Kind "landmark" goes to CityLandmarks.

static func build(e: Dictionary, b: Dictionary, city: City, props: CityProps) -> void:
	var o: Vector3 = b.pos
	var hw: float = b.size.x * 0.5
	var hd: float = b.size.y * 0.5
	var add := func(kind: String, x: float, z: float, yaw := 0.0, y := 0.0, extra := {}) -> void:
		var p := {"kind": kind, "pos": o + Vector3(x, y, z), "yaw": yaw}
		p.merge(extra)
		props.put(p)
	var mark := func(id: String, x: float, z: float, yaw := 0.0) -> void:
		city.layout_markers[id] = {"pos": o + Vector3(x, 0, z), "yaw": yaw}
	match e.kind:
		"landmark":
			CityLandmarks.build(e, b, city, props)
		"market_house":
			# a timber hall with two rows of posts, stalls between them, goods along the walls
			var marks := CityLandmarks.new()
			marks.city = city
			marks.shell = city.shell
			marks.props = props
			marks.solids = props.solids
			(load("res://world/layouts/yellow_landmarks.gd") as GDScript).call(&"hall_frame", Transform3D(Basis(), o), hw, hd, marks)
			var kinds := ["a", "b", "c", "cloth"]
			var i := 0
			for z: float in [-hd * 0.62, hd * 0.62]:
				for x: float in [-hw * 0.55, 0.0, hw * 0.55]:
					props.stall({"kind": kinds[i % 4], "pos": o + Vector3(x, 0, z), "yaw": 0.0 if z < 0 else 180.0, "dye": b.dye, "awning": false})
					i += 1
			for x: float in [-hw + 0.7, -hw + 1.6]:
				add.call("barrel", x, hd - 0.9)
			add.call("crate", hw - 1.0, hd - 1.0, 12.0)
			add.call("crate", hw - 1.0, hd - 1.0, -9.0, 0.8, {"scale": 0.8})
			add.call("crate", hw - 1.0, hd - 2.1, 4.0)
			add.call("sack", hw - 2.1, hd - 0.8)
			add.call("sack", hw - 2.75, hd - 0.75, 70.0)
			add.call("barrel", -hw + 0.8, -hd * 0.26)
			add.call("crate", -hw + 0.8, -hd * 0.12, 7.0)
			for x: float in [-hw * 0.62, 0.0]:
				add.call("shelf", x, -hd + 0.6)
			_lamp(city, o + Vector3(-hw * 0.62, 4.1, hd * 0.25), 8.0, 1.5)
			_lamp(city, o + Vector3(hw * 0.62, 4.1, hd * 0.25), 8.0, 1.5)
			mark.call("market_house", 0, 0)
			mark.call("market_house_back", 0, -hd + 1.6, PI)
		"jail":
			# three cells on the north wall, a warden's desk by the door
			var n := 3
			var w := (hw * 2.0 - 0.6) / n
			var z0 := -hd + 3.0
			for i in n:
				var cx := -hw + 0.3 + w * (i + 0.5)
				var bars := int(w)
				for k in bars:
					var gap := i == 1 and k == bars / 2
					if gap:
						continue
					props.batch.put(&"jail_bars", Transform3D(Basis.from_scale(Vector3(w / bars, 1.12, 1)), o + Vector3(cx + (k - (bars - 1) * 0.5) * w / bars, 0, z0)), Color(1, 1, 1, 0.3))
					props.solids.box(Transform3D(Basis(), o + Vector3(cx + (k - (bars - 1) * 0.5) * w / bars, 1.45, z0)), Vector3(w / bars, 2.9, 0.1), &"metal")
				if i > 0:
					props.solids.box(Transform3D(Basis(), o + Vector3(cx - w * 0.5, 1.45, z0 - 1.35)), Vector3(0.2, 2.9, 2.7), &"stone")
					city.shell.aim(o)
					city.shell.ink(CityShell.PLASTER, Color("cbbda4"), 0.6)
					city.shell.box(Transform3D(Basis(), o + Vector3(cx - w * 0.5, 0, z0 - 1.35)), Vector3(-0.1, 0, -1.35), Vector3(0.1, 2.95, 1.35))
				add.call("cot", cx - w * 0.5 + 0.75, z0 - 1.5)
				mark.call("cell_%d" % i, cx + 0.5, z0 - 1.4)
			add.call("chair", hw - 1.8, hd - 1.4, 150.0)
			add.call("barrel", -hw + 0.8, hd - 0.9)
			add.call("shelf", hw - 1.4, hd - 0.55, 180.0)
			add.call("crate", hw - 2.8, hd - 2.0, 8.0)
			_lamp(city, o + Vector3(0, 2.6, hd * 0.3), 7.0, 1.1)
			mark.call("jail", 0, hd - 1.8)
			mark.call("jail_desk", hw - 3.0, hd - 0.95, PI * 0.5)


static func _lamp(city: City, at: Vector3, r: float, power: float) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.omni_range = r
	l.light_color = Color(1.0, 0.82, 0.58)
	l.light_energy = power
	l.distance_fade_enabled = true
	l.distance_fade_begin = 30.0
	l.distance_fade_length = 10.0
	city.add_child(l)
