class_name City
extends Node3D
## Builds Selvedge from the layout files for one washing day.
##   var city := City.build({"index": 1, "wash": [Dye.RED], "weather": "clear"})
## See docs/LAYOUTS.md for the layout and day dictionaries.

const LANTERN_RANGE := 9.0
const LAYOUTS := ["square", "yellow", "red", "blue", "green"]

var day := {}
var streets: StreetGraph
var roof_links: Array[Dictionary] = [] ## every roof-to-roof move: {a, b, kind, gap, rise}
var weather: Weather
var fx: DyeFx
var layouts: Array[Dictionary] = []
var layout_markers := {}
var shell := CityShell.new()
var build_ms := 0

var _grid := {} ## 4 m cells -> building dictionaries, for occupied()
var _cloths: Array[Cloth] = []
var _swap_mats: Array[Callable] = []
var _lantern_at := PackedVector3Array()
var _domes := PackedVector3Array()


## day: {index 0..2, wash [dyes wet today], weather clear|overcast|rain|dusk|night, wind 0..1, only [layout names]}
static func build(p_day: Dictionary) -> City:
	var c := City.new()
	c.name = "City"
	c.day = {"index": 0, "wash": [Dye.YELLOW], "weather": "clear", "wind": 0.35}.merged(p_day, true)
	c._build()
	return c


func _build() -> void:
	var t0 := Time.get_ticks_msec()
	for n: String in day.get("only", LAYOUTS):
		var s := load("res://world/layouts/%s.gd" % n) as GDScript
		layouts.append(s.call(&"data"))
	if not day.has("only"):
		layouts.append_array((load("res://world/layouts/jobs.gd") as GDScript).call(&"extra", layouts, day))
	for l in layouts:
		var tweaks: Dictionary = l.get("tweaks", {})
		for id: String in tweaks:
			_building(id).merge(tweaks[id], true)
	for l in layouts:
		var v: Dictionary = l.variants.get(day.weather, l.variants.get(day.index, {}))
		for k: String in v:
			(l[k] as Array).append_array(v[k])
		for b: Dictionary in l.buildings:
			_enter_grid(b)
		layout_markers.merge(l.markers, true)
	var mark := func(what: String) -> void:
		if day.get("profile", false):
			print("  %s %d" % [what, Time.get_ticks_msec() - t0])
	mark.call("layouts")
	var batch := CityBatch.new()
	var solids := CitySolids.new(self)
	var maker := CityBuilding.new()
	maker.shell = shell
	maker.batch = batch
	maker.solids = solids
	maker.blocked = occupied
	var props := CityProps.new(batch, solids)
	for l in layouts:
		for b: Dictionary in l.buildings:
			maker.make(b)
		for p: Dictionary in l.props:
			props.put(p)
		for s: Dictionary in l.stalls:
			props.stall(s)
		for e: Dictionary in l.interiors:
			if e.kind == "dome":
				CityDome.build(e.pos, batch, solids, layout_markers)
				_dome_lights(e.pos)
			else:
				CityInteriors.build(e, _building(e.building), self, props)
	_blocks(solids)
	mark.call("buildings")
	CityGround.build(layouts, self, shell, solids)
	var far := CityBatch.new()
	if day.get("backdrop", true):
		maker.detail = false
		maker.blocked = func(_p: Vector3) -> bool: return false
		far.chunk = 96.0
		maker.batch = far
		CityBackdrop.build(maker)
	mark.call("backdrop")
	_traversal(batch)
	_lanterns(batch)
	_rooms()
	mark.call("traversal")
	shell.build(self)
	mark.call("shell")
	batch.build(self)
	far.build(self)
	mark.call("batch")
	solids.finish()
	_occluder()
	mark.call("solids")
	streets = CityGraph.streets(layouts, solids)
	roof_links = CityGraph.roofs(streets, layouts, solids)
	CityMaterials.set_env("t_shade", StreetShade.texture(buildings()))
	mark.call("graph")
	fx = DyeFx.new()
	add_child(fx)
	add_child(FootShadows.new())
	weather = Weather.new()
	weather.setup(day)
	add_child(weather)
	build_ms = Time.get_ticks_msec() - t0


func _ready() -> void:
	Game.city = self
	# Sheets are hung by the lines themselves, which need the tree.
	for l in layouts:
		for e: Dictionary in l.lines:
			_hang(e)
	for f in _swap_mats:
		f.call()
	Events.coat_changed.connect(_on_coat_changed)


func _exit_tree() -> void:
	if Game.city == self:
		Game.city = null
	if Events.coat_changed.is_connected(_on_coat_changed):
		Events.coat_changed.disconnect(_on_coat_changed)


func _on_coat_changed(_from: int, to: int, _mixed: bool, pos: Vector3) -> void:
	var v: Vector3 = Game.player.get(&"velocity") if Game.player != null and Game.player.get(&"velocity") != null else Vector3.ZERO
	if to != Dye.NONE:
		fx.splash(pos + Vector3.UP, v, to)


# --- public queries

func marker(id: String) -> Transform3D:
	var m: Dictionary = layout_markers.get(id, {})
	if m.is_empty():
		push_warning("City: no marker '%s'" % id)
		return Transform3D(Basis(), Vector3(0, 0.1, 26))
	return Transform3D(Basis(Vector3.UP, m.yaw), m.pos + Vector3.UP * 0.05)


func has_marker(id: String) -> bool:
	return layout_markers.has(id)


func markers() -> Array:
	return layout_markers.keys()


## Cloths still hanging.
func cloths() -> Array[Cloth]:
	var out: Array[Cloth] = []
	for c in _cloths:
		if is_instance_valid(c) and not c.gone:
			out.append(c)
	return out


## A sheet hung while the city is there already, by a job.
func add_cloth(c: Cloth) -> void:
	_cloths.append(c)


func spots() -> Array:
	return _gather("spots")


func flows() -> Array:
	return _gather("flows")


func perches() -> Array:
	return _gather("perches")


func buildings() -> Array:
	return _gather("buildings")


## True when p is inside a building (or within `grow` of its walls) and below its eaves.
func occupied(p: Vector3, grow := 0.0) -> bool:
	for b: Dictionary in _grid.get(Vector2i(floori(p.x / 4.0), floori(p.z / 4.0)), []):
		if p.y < b.floors * CityBuilding.FH and absf(p.x - b.pos.x) < b.size.x * 0.5 + grow and absf(p.z - b.pos.z) < b.size.y * 0.5 + grow:
			return true
	return false


## True inside a house without rooms to walk into.
func walled(p: Vector3) -> bool:
	for b: Dictionary in _grid.get(Vector2i(floori(p.x / 4.0), floori(p.z / 4.0)), []):
		if p.y < b.floors * CityBuilding.FH and int(b.get("hollow", 0)) == 0 and absf(p.x - b.pos.x) < b.size.x * 0.5 and absf(p.z - b.pos.z) < b.size.y * 0.5:
			return true
	return false


## True under the roof of a room one can walk into.
func indoors(p: Vector3) -> bool:
	for d in _domes:
		if p.y > d.y - 0.5 and p.y < d.y + CityDome.H2 and Vector2(p.x - d.x, p.z - d.z).length() < CityDome.R_IN:
			return true
	for b: Dictionary in _grid.get(Vector2i(floori(p.x / 4.0), floori(p.z / 4.0)), []):
		if int(b.get("hollow", 0)) > 0 and p.y < int(b.hollow) * CityBuilding.FH and absf(p.x - b.pos.x) < b.size.x * 0.5 and absf(p.z - b.pos.z) < b.size.y * 0.5:
			return true
	return false


## How well lit somebody at p is: 1 in daylight, about 0.1 in the dark between two
## lanterns at night, up to 1 beside one. A wall between p and a lantern keeps its light off.
func light_at(p: Vector3) -> float:
	var night := CityMaterials.env("night")
	var sum := 1.0 - 0.9 * night
	if night < 0.05:
		return sum
	if indoors(p):
		return maxf(sum, 0.7)
	var from := p + Vector3.UP
	for l in _lantern_at:
		var d := from.distance_to(l)
		if d >= LANTERN_RANGE:
			continue
		if is_inside_tree():
			var way := (l - from).normalized()
			var q := PhysicsRayQueryParameters3D.create(from, l - way * minf(0.6, d), 1)
			if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				continue
		sum += night * pow(1.0 - pow(d / LANTERN_RANGE, 2.0), 1.5)
	return minf(sum, 1.0)


## Behind the loading cloth: see CityWarmUp.
func warm_up() -> void:
	if is_inside_tree() and DisplayServer.get_name() != "headless":
		await CityWarmUp.run(self)


## Draw calls, primitives and objects of the last frame, for the current view.
static func render_stats() -> Dictionary:
	return {"draws": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"prims": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		"objects": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)}


# --- pieces of the build

func _gather(key: String) -> Array:
	var out := []
	for l in layouts:
		out.append_array(l[key])
	return out


func _building(id: String) -> Dictionary:
	for l in layouts:
		for b: Dictionary in l.buildings:
			if b.id == id:
				return b
	push_error("City: no building '%s'" % id)
	return layouts[0].buildings[0]


func _enter_grid(b: Dictionary) -> void:
	var r := CityGraph.rect_of(b).grow(1.0)
	for x in range(floori(r.position.x / 4.0), floori(r.end.x / 4.0) + 1):
		for z in range(floori(r.position.y / 4.0), floori(r.end.y / 4.0) + 1):
			var k := Vector2i(x, z)
			if not _grid.has(k):
				_grid[k] = []
			_grid[k].append(b)


func is_wet(e: Dictionary) -> bool:
	if e.has("days") and not (e.days as Array).is_empty():
		return int(day.index) in e.days
	return int(e.dye) in day.wash


## Plain solid blocks and planks that a job adds.
func _blocks(solids: CitySolids) -> void:
	for l in layouts:
		for e: Dictionary in l.get("boxes", []):
			var h: Vector3 = e.size * 0.5
			shell.aim(e.at)
			shell.ink(e.layer, e.tint, 0.2)
			var at := Transform3D(e.get("basis", Basis()), e.at)
			shell.box(at, -h, h, true)
			solids.box(at, e.size, e.surface)
		for e: Dictionary in l.get("ramps", []):
			var way: Vector3 = e.b - e.a
			var side := way.cross(Vector3.UP).normalized()
			var bs := Basis(side, side.cross(-way.normalized()) * -1.0, -way.normalized()).orthonormalized()
			if bs.y.y < 0.0:
				bs = Basis(-bs.x, -bs.y, bs.z)
			var size := Vector3(e.w, 0.14, way.length())
			var xf := Transform3D(bs, (e.a + e.b) * 0.5 - bs.y * 0.07)
			shell.aim(e.a)
			shell.ink(CityShell.PLANK, Color(0.66, 0.55, 0.44), 0.2)
			shell.box(xf, -size * 0.5, size * 0.5, true)
			solids.box(xf, size, &"wood")


func _traversal(batch: CityBatch) -> void:
	for l in layouts:
		for e: Dictionary in l.beams:
			var m := Beam.make(e.a, e.b)
			add_child(m)
			var axis: Vector3 = (e.b - e.a).normalized()
			var x := axis.cross(Vector3.UP).normalized()
			batch.put(&"beam", Transform3D(Basis(x, x.cross(axis), -axis).scaled_local(Vector3(1, 1, e.a.distance_to(e.b))), (e.a + e.b) * 0.5), Color(1, 1, 1, randf()))
			_swap_mats.append(_hide_look.bind(m))
		for e: Dictionary in l.spars: # out of reach, so only a look
			var axis: Vector3 = (e.b - e.a).normalized()
			var x := axis.cross(Vector3.UP).normalized()
			batch.put(&"beam", Transform3D(Basis(x, x.cross(axis), -axis).scaled_local(Vector3(0.45, 0.5, e.a.distance_to(e.b))), (e.a + e.b) * 0.5), Color(1, 1, 1, randf()))
		for e: Dictionary in l.climbs:
			var n := LayoutKit.normal(e.side)
			var c := ClimbSurface.make(e.kind, e.size, e.pos, n)
			add_child(c)
			_swap_mats.append(_hide_look.bind(c))
			_climb_look(e, batch)
		for e: Dictionary in l.banners:
			var b := Banner.make_banner(e.top, e.bottom, e.normal, e.w, e.dye, is_wet(e))
			_cloths.append(b)
			add_child(b)
		for e: Dictionary in l.awnings:
			_awning(e.pos, e.side * 90.0, e.w, e.depth, e, batch)
		for s: Dictionary in l.stalls:
			if s.awning:
				var bs := CityProps.turned(s.yaw)
				_awning(s.pos + bs * Vector3(0, 2.78, -0.7), s.yaw, 2.9, 2.0, {"striped": true, "dye": s.dye}, null)


func _awning(at: Vector3, yaw: float, w: float, depth: float, e: Dictionary, batch: CityBatch) -> void:
	var a := Awning.make_awning(w, depth, e.dye, e.striped, false)
	a.transform = Transform3D(CityProps.turned(yaw), at)
	_cloths.append(a)
	add_child(a)
	if batch != null:
		batch.put(&"awning_frame", a.transform * Transform3D(Basis.from_scale(Vector3(w, a.sink / 0.36, depth)), Vector3(0, -0.04, 0)), Color(1, 1, 1, randf()))


func _hide_look(n: Node3D) -> void:
	var m := n.get_node_or_null(^"Mesh") as Node3D
	if m != null:
		m.queue_free()


func _climb_look(e: Dictionary, batch: CityBatch) -> void:
	var piece: StringName = {"trellis": &"trellis", "net": &"net", "ladder": &"ladder"}[e.kind]
	var unit: Vector2 = {"trellis": Vector2(2, 3), "net": Vector2(3, 3), "ladder": Vector2(0.55, 3.2)}[e.kind]
	var n := maxi(1, roundi(e.size.y / unit.y))
	var bs := CityProps.turned(e.side * 90.0)
	var sc := Vector3(e.size.x / unit.x if e.kind != "ladder" else 1.0, e.size.y / (n * unit.y), 1)
	var paint := CityPalette.custom(Color("5a7a5e") if e.kind == "trellis" else Color.WHITE, randf())
	for i in n:
		batch.put(piece, Transform3D(bs * Basis.from_scale(sc), e.pos + bs * Vector3(0, i * e.size.y / n, -0.12)), paint)
	if e.green != "":
		for i in n:
			var s := 0.85 + 0.25 * randf()
			batch.put(StringName(e.green), Transform3D(bs * Basis.from_scale(Vector3(s, sc.y, 1.0)), e.pos + bs * Vector3(randf_range(-0.2, 0.2), i * e.size.y / n, 0.02)), Color(1, 1, 1, randf()))
	# a strip of undyed cloth tied at the side: this can be climbed
	var edge: float = e.size.x * 0.5 - (0.13 if e.kind == "ladder" else 0.04)
	var ups: Array[float] = [minf(2.5, e.size.y * 0.6), e.size.y - 0.35]
	if e.size.y > 7.0:
		ups.append(e.size.y * 0.5)
	if e.size.y < 3.5: # no room for two
		ups.remove_at(0)
	for y: float in ups:
		_rag(Transform3D(bs, e.pos + bs * Vector3(edge, y, 0.0)))


## A knot and two tails of white cloth with a dark stripe woven in, like a tea towel, so it
## stands out from pale walls by day and dark ones by night. Part of the shell: no draw call.
func _rag(xf: Transform3D) -> void:
	shell.aim(xf.origin)
	var white := Color(1.0, 0.99, 0.95)
	shell.ink(CityShell.LINEN, white)
	shell.box(xf, Vector3(-0.12, -0.09, -0.16), Vector3(0.12, 0.1, 0.13), true)
	for t: Array in [[-0.05, -0.26, 1.15, 0.12], [0.08, 0.3, 0.9, 0.17]]: # x at the knot, x at the hem, length, depth
		var cuts: Array[float] = [0.0, 0.3, 0.58, 0.7, 0.82, 0.9, 1.0]
		for k in cuts.size() - 1:
			shell.ink(CityShell.LINEN, Color("1d2740") if k in [2, 4] else white)
			var a := _rag_edge(xf, t, cuts[k])
			var b := _rag_edge(xf, t, cuts[k + 1])
			var v := Vector2(0, (cuts[k + 1] - cuts[k]) * float(t[2]))
			var u := Vector2(0.3, 0)
			shell.quad(b[0], b[1], a[1], a[0], v, v + u, u, Vector2.ZERO)
			shell.quad(b[1], b[0], a[0], a[1], v + u, v, Vector2.ZERO, u)


static func _rag_edge(xf: Transform3D, t: Array, u: float) -> Array[Vector3]:
	var mid := Vector3(lerpf(t[0], t[1], u), -0.04 - u * float(t[2]), float(t[3]) + 0.08 * sin(u * 4.0))
	var half := Vector3(0.1 + 0.07 * u, 0.04 * u, 0.03 * u)
	return [xf * (mid - half), xf * (mid + half)]


func _hang(e: Dictionary) -> void:
	var line := SwingLine.make(e.a, e.b)
	add_child(line)
	var rope := line.get_child(0) as MeshInstance3D
	if rope != null and rope.material_override is StandardMaterial3D:
		var m := rope.material_override as StandardMaterial3D
		m.albedo_color = Color(0.56, 0.45, 0.29)
		m.roughness = 0.95
		rope.visibility_range_end = 65.0
		rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c: Dictionary in e.cloths:
		var s := Cloth.make(c.dye, is_wet(c), Vector2(c.w, c.h))
		_cloths.append(s)
		line.hang(s, c.t)


func _lanterns(batch: CityBatch) -> void:
	for l in layouts:
		for p: Dictionary in l.props:
			if p.kind == "lamp_post" or p.kind == "lantern":
				var at: Vector3 = p.pos + (Vector3(0, 3.1, 0) if p.kind == "lamp_post" else CityProps.turned(p.get("yaw", 0.0)) * Vector3(0, -0.1, 0.55))
				var o := OmniLight3D.new()
				o.position = at
				o.omni_range = LANTERN_RANGE
				o.omni_attenuation = 1.3
				o.light_color = Color(1.0, 0.83, 0.6) # any warmer and yellow cloth reads as orange
				o.light_energy = 0.0
				o.visible = false
				o.distance_fade_enabled = true
				o.distance_fade_begin = 38.0
				o.distance_fade_length = 14.0
				o.add_to_group(&"city_lantern")
				add_child(o)
				_lantern_at.append(at)


## Lamps in rooms; Weather gives the low ones shadows where the quality allows.
func _rooms() -> void:
	for l in layouts:
		for e: Dictionary in l.interiors:
			if e.kind == "dome":
				_domes.append(e.pos)
	for c in get_children():
		if c is OmniLight3D and not c.is_in_group(&"city_lantern") and c.position.y < 7.0:
			c.add_to_group(&"city_room_lamp")


## The Red Dome. The hall is lit from the crown of its ceiling, so the stair throws its shadow
## down the wall; upstairs an eye in the ceiling lights the table. The
## sun itself comes in at the windows: CityBatch leaves their glass out of the shadow.
func _dome_lights(at: Vector3) -> void:
	var warm := Color(1.0, 0.85, 0.66)
	for p: Vector3 in [Vector3(4.2, 12.2, 4.2), Vector3(-4.2, 12.2, 4.2), Vector3(4.2, 12.2, -4.2), Vector3(-3.6, 12.2, -3.0)]:
		var l := OmniLight3D.new()
		l.position = at + p
		l.omni_range = 8.0
		l.light_color = warm
		l.light_energy = 0.45
		_fade(l)
	var crown := _spot(at + Vector3(0, 9.1, 0), Vector3.DOWN, 78.0, 13.0, warm, Vector2(14.0, 7.5))
	crown.spot_attenuation = 0.8
	crown.add_to_group(&"city_room_lamp")
	_spot(at + Vector3(0, CityDome.H2 - 0.1, 0), Vector3.DOWN, 48.0, 9.0, Color(0.92, 0.95, 1.0), Vector2(1.5, 18.0))
	var glow := OmniLight3D.new() # what the sunlit floor throws back at the walls
	glow.position = at + Vector3(-3.4, 0.9, -2.8)
	glow.omni_range = 9.0
	glow.light_color = Color(1.0, 0.86, 0.68)
	glow.set_meta(&"power", Vector2(0.0, 1.6))
	glow.add_to_group(&"city_day_lamp")
	_fade(glow)
	for e: Array in [[CityDome.H2 - 0.05, 1.25, 0.0], [9.26, 0.8, 1.0]]:
		var disc := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = e[1]
		c.bottom_radius = e[1]
		c.height = 0.03
		c.radial_segments = 32
		c.rings = 0
		disc.mesh = c
		disc.position = at + Vector3(0, e[0], 0)
		disc.material_override = CityMaterials.get_mat(&"eye")
		disc.set_instance_shader_parameter(&"lamp", e[2])
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		disc.visibility_range_end = 40.0
		add_child(disc)


## power: at night, and on a clear day.
func _spot(at: Vector3, way: Vector3, angle: float, reach: float, col: Color, power: Vector2) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.transform = Transform3D(Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.95 else Vector3.BACK), at)
	l.spot_angle = angle
	l.spot_range = reach
	l.light_color = col
	l.light_energy = power.x
	l.set_meta(&"power", power)
	l.add_to_group(&"city_day_lamp")
	_fade(l)
	return l


func _fade(l: Light3D) -> void:
	l.distance_fade_enabled = true
	l.distance_fade_begin = 34.0
	l.distance_fade_length = 8.0
	add_child(l)


## One occluder per building block, a little inside the walls.
func _occluder() -> void:
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	for l in layouts:
		for b: Dictionary in l.buildings:
			if int(b.get("hollow", 0)) > 0 or b.get("open", false):
				continue
			var h := Vector3(b.size.x * 0.5 - 0.3, CityBuilding.height(b), b.size.y * 0.5 - 0.3)
			var k := v.size()
			for i in 8:
				v.append(b.pos + Vector3(h.x if i & 1 else -h.x, h.y - 0.3 if i & 2 else 0.0, h.z if i & 4 else -h.z))
			for f: int in [0, 1, 3, 0, 3, 2, 4, 6, 7, 4, 7, 5, 0, 4, 5, 0, 5, 1, 2, 3, 7, 2, 7, 6, 0, 2, 6, 0, 6, 4, 1, 5, 7, 1, 7, 3]:
				idx.append(k + f)
	var a := ArrayOccluder3D.new()
	a.set_arrays(v, idx)
	var o := OccluderInstance3D.new()
	o.occluder = a
	add_child(o)
