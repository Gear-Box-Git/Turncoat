class_name CrowdFigures
extends Node3D
## Draws people. Everyone of one model is drawn together from baked poses
## (PoseBake), in two degrees of detail and once more for shadows; the few who
## are close to the camera, or have a helmet to lose, get a real CharacterVisual
## from a small pool. The cost hardly grows with the number of people.

const NEAR := 8.0 ## metres from the camera within which someone gets a real figure
const NEAR_STORY := 14.0 ## Oda, Mordant and judges, who are looked in the face
const LEAVE := 1.25 ## times that before it is taken back
const MOST := 8
const MID := 24.0 ## up to here the middle model, beyond it the small one
const GONE := 150.0 ## too small to see
const SHADOW := 45.0
const THINGS := 40.0 ## baskets and brooms beyond this are not drawn
const PEOPLE_ROWS := 512

## One model's three batches.
class Batch:
	var bake: PoseBake
	var parts: Array[MultiMeshInstance3D] = [] ## mid, far, shadow
	var data: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	var count := PackedInt32Array([0, 0, 0])
	var low := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	var high := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	var pool: Array[CharacterVisual] = []

static var on := DisplayServer.get_name() != "headless" ## tests may turn it on
static var _all: Dictionary = {} ## host id -> CrowdFigures

var limit := MOST ## real figures at once, pinned ones not counted
var looks: Array[NpcLook] = []
var actors: Array[NpcLook] = []
var last_ms := 0.0
var _batches: Dictionary = {} ## model -> Batch
var _things: Dictionary = {} ## kind -> MultiMeshInstance3D
var _sizes := PackedVector3Array() ## by people row
var _free := PackedInt32Array()
var _people := Image.create_empty(6, PEOPLE_ROWS, false, Image.FORMAT_RGBAF)
var _people_tex := ImageTexture.create_from_image(_people)
var _dirty := false
var _host := 0


## Everybody under one Crowd, or else under one parent, is drawn by one of these.
static func join(l: NpcLook) -> void:
	if not on:
		return
	var host: Node = l.get_parent()
	var up := host
	while up != null:
		if up is Crowd:
			host = up
			break
		up = up.get_parent()
	var f: CrowdFigures = _all.get(host.get_instance_id())
	if f == null or not is_instance_valid(f):
		f = CrowdFigures.new()
		f._host = host.get_instance_id()
		_all[f._host] = f
		host.add_child.call_deferred(f)
	f.looks.append(l)


static func part(l: NpcLook) -> void:
	for id: int in _all:
		var f: CrowdFigures = _all[id]
		if not is_instance_valid(f):
			continue
		var i := f.looks.find(l)
		if i >= 0:
			f.looks[i] = f.looks[-1]
			f.looks.pop_back()
			f._forget(l)
			return


## Everything the crowd draws with, a piece at a time, for FirstShaders: show one
## a frame and free it. The pieces that only cast a shadow come last. `host` is in
## the tree.
static func one_of_each(host: Node) -> Array[GeometryInstance3D]:
	var out: Array[GeometryInstance3D] = []
	var people := ImageTexture.create_from_image(Image.create_empty(6, 1, false, Image.FORMAT_RGBAF))
	var shadows: Array[GeometryInstance3D] = []
	for who: String in ["folk_a", "warden"]:
		var bake := PoseBake.of(who, host)
		bake.set_people(people)
		for mesh: ArrayMesh in [bake.mid, bake.far]:
			for i in mesh.get_surface_count():
				var one := ArrayMesh.new()
				one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(i), [], {}, mesh.surface_get_format(i))
				one.surface_set_material(0, mesh.surface_get_material(i))
				out.append(_alone(one, true))
				if mesh == bake.far:
					shadows.append(_alone(one, true))
					shadows[-1].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for kind in NpcProps.KINDS:
		out.append(_alone(NpcProps.mesh(kind), false))
	for kind: StringName in [&"crown", &"patch", &"throw"]:
		var sheet := MeshInstance3D.new()
		sheet.mesh = WaterSplash.grid(2, 2)
		sheet.material_override = WaterSplash.material(kind)
		out.append(sheet)
	var drops := MultiMeshInstance3D.new()
	drops.multimesh = WaterSplash._spray_drops()
	drops.material_override = WaterSplash.material(&"drops")
	out.append(drops)
	for g in out:
		g.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 3, 2))
	out.append_array(shadows)
	return out


static func _alone(mesh: Mesh, person: bool) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = MultiMesh.new()
	mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mi.multimesh.use_custom_data = person
	mi.multimesh.mesh = mesh
	mi.multimesh.instance_count = 1
	return mi


func _init() -> void:
	name = "Figures"
	process_priority = 100 ## after everyone has moved
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_sizes.resize(PEOPLE_ROWS)
	for i in range(PEOPLE_ROWS - 1, -1, -1):
		_free.append(i)


func _ready() -> void:
	Settings.changed.connect(_on_setting)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_all.erase(_host)
		for m: String in _batches:
			for v: CharacterVisual in (_batches[m] as Batch).pool:
				if is_instance_valid(v):
					v.free()


func _on_setting(k: String) -> void:
	if k == "patterns_boost":
		for m: String in _batches:
			(_batches[m] as Batch).bake.copy_settings.call_deferred()


func _process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	draw(dt)
	last_ms = (Time.get_ticks_usec() - t0) / 1000.0


func draw(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var eye := cam.get_global_transform_interpolated().origin if cam else Vector3.ZERO
	for m: String in _batches:
		(_batches[m] as Batch).count.fill(0)
	var holders: Array[NpcLook] = []
	var close: Array = [] ## [distance, look]
	for l in looks:
		if not l.visible or l.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		if l.bake == null or l.row_in_people < 0:
			_take_in(l)
			if l.row_in_people < 0:
				continue
		if not l.fitted:
			_fit(l, l.bake)
		if not l.dressed:
			_dress(l)
		l.advance(dt)
		var at := l.get_global_transform_interpolated()
		var away := at.origin.distance_to(eye)
		var reach := NEAR_STORY if l.model in NpcLook.STORY else NEAR
		if l.pinned or not l.model.ends_with(PoseBake.CHILD) and away < reach * (LEAVE if l.actor else 1.0):
			close.append([-1.0 if l.pinned else away * (0.85 if l.actor else 1.0), l])
		if away > GONE:
			continue
		if l.actor == null:
			_put(l, at, 0 if away < MID else 1)
			if away < SHADOW:
				_put(l, at, 2)
		if away < THINGS and l.holding() != &"":
			holders.append(l)
	_lend(close)
	for m: String in _batches:
		_send(_batches[m])
	_send_things(holders)
	if _dirty:
		_dirty = false
		_people_tex.update(_people)


## --- who is who ------------------------------------------------------------

func _take_in(l: NpcLook) -> void:
	if l.model == "" or _free.is_empty():
		return
	if not _batches.has(l.model):
		var b := Batch.new()
		b.bake = PoseBake.of(l.model, self)
		b.bake.set_people(_people_tex)
		for i in 3:
			b.parts.append(_part(b.bake.mid if i == 0 else b.bake.far, i == 2))
		_batches[l.model] = b
	var bake: PoseBake = (_batches[l.model] as Batch).bake
	l.row_in_people = _free[-1]
	_free.remove_at(_free.size() - 1)
	_fit(l, bake)
	l.dressed = false
	l.use(bake)


func _fit(l: NpcLook, bake: PoseBake) -> void:
	l.fitted = true
	var p := bake.person(l.number, l.wear())
	_sizes[l.row_in_people] = p.scale
	var k := 0
	for n: StringName in [&"look_skin", &"look_hair", &"look_cloth"]:
		var v: Vector4 = p[n] if p[n] is Vector4 else Vector4(1, 1, 1, 255.0 if k == 0 else 0.0)
		_people.set_pixel(k, l.row_in_people, Color(v.x, v.y, v.z, v.w))
		k += 1
	_dirty = true


func _dress(l: NpcLook) -> void:
	l.dressed = true
	var plain := l.model in NpcLook.STORY
	_people.set_pixel(3, l.row_in_people, (Dye.color(l.dye_from) if plain else NpcLook.cloth(l.dye_from, l.number)).srgb_to_linear())
	_people.set_pixel(4, l.row_in_people, (Dye.color(l.dye) if plain else NpcLook.cloth(l.dye, l.number)).srgb_to_linear())
	_people.set_pixel(5, l.row_in_people, Color(l.dye_from, l.dye, l.soak, 0.0))
	if l.model == "warden": ## black, whatever anyone says
		_people.set_pixel(5, l.row_in_people, Color(0, 0, 0, 0))
	_dirty = true


func _forget(l: NpcLook) -> void:
	if l.actor:
		actors.erase(l)
		## the look is on its way out of the tree, and so is its actor
		l.actor = null
	if l.row_in_people >= 0:
		_free.append(l.row_in_people)
		l.row_in_people = -1
	l.bake = null


## --- real figures ----------------------------------------------------------

func _lend(close: Array) -> void:
	close.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var want: Dictionary = {}
	var n := 0
	for c: Array in close:
		if c[0] >= 0.0:
			n += 1
			if n > limit:
				break
		want[c[1]] = true
	for l: NpcLook in actors.duplicate():
		if not want.has(l):
			actors.erase(l)
			(_batches[l.model] as Batch).pool.append(l.give_up_actor())
	var made := 0
	for l: NpcLook in want:
		if l.actor != null:
			continue
		var pool := (_batches[l.model] as Batch).pool
		if pool.is_empty():
			made += 1
			if made > 1:
				continue ## building one takes a moment, so no more than one a frame
			pool.append(CharacterVisual.create(l.model, l.model not in NpcLook.STORY))
		l.lend(pool.pop_back())
		actors.append(l)


## --- drawing ---------------------------------------------------------------

func _part(mesh: Mesh, shadow: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi


func _put(l: NpcLook, at: Transform3D, part_i: int) -> void:
	var b: Batch = _batches[l.model]
	var i := b.count[part_i]
	b.count[part_i] = i + 1
	var d := b.data[part_i]
	if d.size() < (i + 1) * 16:
		d.resize((i + 16) * 16)
	var s := _sizes[l.row_in_people]
	var x := at.basis.x * s.x
	var y := at.basis.y * s.y
	var z := at.basis.z * s.z
	var o := at.origin
	var k := i * 16
	d[k] = x.x
	d[k + 1] = y.x
	d[k + 2] = z.x
	d[k + 3] = o.x
	d[k + 4] = x.y
	d[k + 5] = y.y
	d[k + 6] = z.y
	d[k + 7] = o.y
	d[k + 8] = x.z
	d[k + 9] = y.z
	d[k + 10] = z.z
	d[k + 11] = o.z
	d[k + 12] = l.row()
	d[k + 13] = l.before
	d[k + 14] = l.blend
	d[k + 15] = l.row_in_people
	b.data[part_i] = d
	b.low[part_i] = o if i == 0 else b.low[part_i].min(o)
	b.high[part_i] = o if i == 0 else b.high[part_i].max(o)


func _send(b: Batch) -> void:
	for i in 3:
		var mi := b.parts[i]
		mi.visible = b.count[i] > 0
		if not mi.visible:
			continue
		var room := b.data[i].size() / 16
		if mi.multimesh.instance_count != room:
			mi.multimesh.instance_count = room
		mi.multimesh.buffer = b.data[i]
		mi.multimesh.visible_instance_count = b.count[i]
		mi.custom_aabb = AABB(b.low[i] - Vector3(1.2, 0.3, 1.2), b.high[i] - b.low[i] + Vector3(2.4, 2.6, 2.4))


func _send_things(holders: Array[NpcLook]) -> void:
	for kind in NpcProps.KINDS:
		var some := holders.filter(func(l: NpcLook) -> bool: return l.holding() == kind and l.bake.held.has(l.clip))
		if some.is_empty():
			if _things.has(kind):
				(_things[kind] as MultiMeshInstance3D).visible = false
			continue
		if not _things.has(kind):
			var made := MultiMeshInstance3D.new()
			made.multimesh = MultiMesh.new()
			made.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			made.multimesh.mesh = NpcProps.mesh(kind)
			add_child(made)
			_things[kind] = made
		var mi: MultiMeshInstance3D = _things[kind]
		if mi.multimesh.instance_count < some.size():
			mi.multimesh.instance_count = some.size() + 6
		mi.multimesh.visible_instance_count = some.size()
		var box := AABB()
		for i in some.size():
			var l: NpcLook = some[i]
			var at := l.get_global_transform_interpolated().scaled_local(_sizes[l.row_in_people]) * l.bake.hand(l.clip, l.clip_t)
			mi.multimesh.set_instance_transform(i, at)
			box = AABB(at.origin, Vector3.ZERO) if i == 0 else box.expand(at.origin)
		mi.custom_aabb = box.grow(1.4)
		mi.visible = true
