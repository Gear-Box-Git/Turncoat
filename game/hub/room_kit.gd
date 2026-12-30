class_name RoomKit
extends RefCounted
## Simple solid pieces for the laundry and the title scene, in the city's own
## textures. Falls back to plain tints when those are missing.

enum Tile { PLASTER, BRICK, CEMENT, COBBLE, STUCCO, BLOCK, PLANK, PAINT, LINEN, SLUB, TAR, RUST, EARTH, PALE, FLAG, WICKER }

const SHEETS := "res://assets/city/tex/city_%s.png"

static var _tex := {}


static func tex(which: String) -> Texture:
	if not _tex.has(which):
		var p := SHEETS % which
		_tex[which] = load(p) if ResourceLoader.exists(p) else null
	return _tex[which]


static func _layer(m: ShaderMaterial, slot: String, tile: int) -> void:
	m.set_shader_parameter("albedo_" + slot, cut("albedo", tile))
	m.set_shader_parameter("surface_" + slot, cut("surface", tile))


## One layer (or cell of a 4x4 sheet) as its own repeating, mipmapped texture: seen this
## close and flat, sampling the sheet itself shimmers.
static func cut(which: String, tile: int) -> Texture2D:
	var key := "%s%d" % [which, tile]
	if _tex.has(key):
		return _tex[key]
	_tex[key] = null
	var t := tex(which)
	if t is TextureLayered:
		if tile < t.get_layers():
			var layer: Image = t.get_layer_data(tile)
			if layer != null and not layer.is_empty():
				_tex[key] = _shrink(layer)
		return _tex[key]
	if not _tex.has("im_" + which):
		_tex["im_" + which] = (t as Texture2D).get_image() if t is Texture2D else null
	var im: Image = _tex["im_" + which]
	if im != null and not im.is_empty():
		if im.is_compressed():
			im.decompress()
		var n := im.get_width() / 4
		_tex[key] = _shrink(im.get_region(Rect2i(tile % 4 * n, tile / 4 * n, n, n)))
	return _tex[key]


static func _shrink(im: Image) -> ImageTexture:
	if im.is_compressed():
		im.decompress()
	im.clear_mipmaps()
	if im.get_width() > 512:
		im.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


## Let go of the full sheets once a scene is built.
static func done_cutting() -> void:
	for k: String in ["im_albedo", "im_surface"]:
		_tex.erase(k)


static func noise() -> Texture2D:
	if tex("noise") is Texture2D:
		return tex("noise")
	if not _tex.has("made"):
		var n := FastNoiseLite.new()
		n.frequency = 0.02
		var im := n.get_seamless_image(128, 128)
		im.generate_mipmaps()
		_tex.made = ImageTexture.create_from_image(im)
	return _tex.made


static func mat(tile: int, tint: Color, metres := 2.0, extra := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://hub/shaders/room.gdshader")
	m.set_shader_parameter("has_sheets", cut("albedo", tile) != null)
	_layer(m, "a", tile)
	if extra.has("under"):
		m.set_shader_parameter("has_under", true)
		_layer(m, "b", extra.under)
	m.set_shader_parameter("noise", noise())
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("metres", metres)
	for k: String in extra:
		if k == "under":
			continue
		m.set_shader_parameter(k, extra[k])
	return m


static func plain(c: Color, rough := 0.6, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


static func add(parent: Node3D, mesh: Mesh, m: Material, at: Vector3, turn := Vector3.ZERO) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = m
	i.position = at
	i.rotation_degrees = turn
	parent.add_child(i)
	return i


## A box with its edges taken off, so that they catch the light.
static func block(size: Vector3, bevel := 0.02) -> ArrayMesh:
	var h := size * 0.5
	var b := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.9)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corner := func(s: Vector3, axis: int) -> Vector3:
		var v := (h - Vector3(b, b, b)) * s
		v[axis] = h[axis] * s[axis]
		return v
	var quad := func(p: Array) -> void:
		var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized()
		var mid: Vector3 = (p[0] + p[1] + p[2] + p[3]) * 0.25
		if n.dot(mid) < 0.0:
			p = [p[3], p[2], p[1], p[0]]
			n = -n
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.add_vertex(p[i])
	for a in 3:
		var u := (a + 1) % 3
		var w := (a + 2) % 3
		for sa: float in [-1.0, 1.0]:
			var face: Array = []
			for k: Array in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var s := Vector3.ZERO
				s[a] = sa
				s[u] = k[0]
				s[w] = k[1]
				face.append(corner.call(s, a))
			quad.call(face)
			for su: float in [-1.0, 1.0]:
				var s1 := Vector3.ZERO
				s1[a] = sa
				s1[u] = su
				s1[w] = -1.0
				var s2 := s1
				s2[w] = 1.0
				quad.call([corner.call(s1, a), corner.call(s2, a), corner.call(s2, u), corner.call(s1, u)])
	return st.commit()


## A turned shape from [radius, height] points, bottom to top.
static func lathe(pts: Array, sides := 28) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size() - 1:
		for k in sides:
			var a0 := TAU * k / sides
			var a1 := TAU * (k + 1) / sides
			var q: Array = []
			for c: Array in [[pts[i], a0], [pts[i], a1], [pts[i + 1], a1], [pts[i + 1], a0]]:
				q.append(Vector3(cos(c[1]) * c[0][0], c[0][1], sin(c[1]) * c[0][0]))
			for j: int in [0, 1, 2, 0, 2, 3]:
				st.set_smooth_group(0)
				st.add_vertex(q[j])
	st.index()
	st.generate_normals()
	return st.commit()


static func rod(r: float, length: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = length
	c.radial_segments = 14
	c.rings = 1
	return c


static func ball(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 24
	s.rings = 12
	return s


## A cloth hanging from its top edge.
static func cloth(dye: int, size: Vector2, wet := 0.0, wind := 0.3, phase := 0.0) -> MeshInstance3D:
	var p := PlaneMesh.new()
	p.orientation = PlaneMesh.FACE_Z
	p.size = size
	p.subdivide_width = 40
	p.subdivide_depth = 24
	p.center_offset = Vector3(0, -size.y * 0.5, 0)
	var m := ShaderMaterial.new()
	m.shader = preload("res://hub/shaders/cloth.gdshader")
	m.set_shader_parameter("dye", Dye.color(dye))
	m.set_shader_parameter("pattern", dye)
	m.set_shader_parameter("ink", 0.7 if Settings.get_v("patterns_boost") else 0.15)
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("depth", minf(1.0, size.x / 1.2))
	m.set_shader_parameter("wet", wet)
	m.set_shader_parameter("wind", wind)
	m.set_shader_parameter("phase", phase)
	m.set_shader_parameter("noise", noise())
	var i := MeshInstance3D.new()
	i.mesh = p
	i.material_override = m
	return i


## A stave-built vat, rim at `h`, with iron hoops.
static func vat(dye: int, r := 0.62, h := 0.78) -> Node3D:
	var root := Node3D.new()
	var wood := mat(Tile.PLANK, Color(1.0, 0.86, 0.7), 1.1, {"turn": 1.0, "local_space": true})
	var staves := 22
	for i in staves:
		var a := TAU * i / staves
		var s := block(Vector3(TAU * r / staves * 1.0, h, 0.06), 0.008)
		var m := add(root, s, wood, Vector3(sin(a) * r, h * 0.5, cos(a) * r))
		m.rotation.y = a
		m.position.y += 0.012 * sin(i * 5.3)
	var iron := mat(Tile.RUST, Color(1.2, 1.0, 0.85), 0.8)
	for y: float in [0.17, 0.6]:
		add(root, lathe([[r + 0.034, h * y], [r + 0.048, h * y + 0.005], [r + 0.048, h * y + 0.05], [r + 0.034, h * y + 0.055]], 44), iron, Vector3.ZERO)
	var top := CylinderMesh.new()
	top.top_radius = r - 0.03
	top.bottom_radius = r - 0.03
	top.height = 0.01
	top.radial_segments = 40
	var liquid := ShaderMaterial.new()
	liquid.shader = preload("res://hub/shaders/vat.gdshader")
	liquid.set_shader_parameter("dye", Dye.color(dye))
	var l := add(root, top, liquid, Vector3(0, h - 0.09, 0))
	l.name = "Liquid"
	return root


static func environment(sky_top: Color, sky_low: Color, ambient: float) -> WorldEnvironment:
	var w := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = sky_top
	sm.sky_horizon_color = sky_low
	sm.ground_horizon_color = sky_low
	sm.ground_bottom_color = Color("8a7458")
	sm.sun_angle_max = 0.0
	sky.sky_material = sm
	e.sky = sky
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = ambient
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.82
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.05
	e.ssao_enabled = int(Settings.get_v("quality")) >= 2
	e.ssao_radius = 0.6
	e.ssao_intensity = 1.6
	w.environment = e
	return w


static func sun(dir: Vector3, energy: float, c := Color("ffe2b8")) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.light_color = c
	l.light_energy = energy
	l.shadow_enabled = true
	l.light_angular_distance = 0.6
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	l.directional_shadow_max_distance = 22.0
	l.shadow_blur = 1.2
	l.basis = Basis.looking_at(dir.normalized())
	return l
