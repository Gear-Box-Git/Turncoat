class_name CityKit
extends RefCounted
## Meshes of the modular kit by name, plus how each piece is drawn:
## how far it is worth drawing, what stands in for it beyond that, and whether
## it is big enough to earn a shadow.

const DIR := "res://assets/city/kit/"
const FILES := ["openings", "roof", "street", "market", "harbour", "garden", "landmark", "scenes", "foot", "jobs"]
const NEAR := 44.0
const LEVEL_EDGE := [0.03, 0.1] ## metres that must shrink to a pixel before the next level shows: about 20 and 65 m at 1080p

static var _mesh := {} ## StringName -> ArrayMesh
static var _levels := {} ## Mesh -> the coarser outlines folded into it
static var _imported: Array[Material] = [] ## kept: freeing them one file at a time recompiles their shader


static func mesh(n: StringName) -> Mesh:
	if _mesh.is_empty():
		_load_all()
	if not _mesh.has(n):
		push_error("CityKit: no piece '%s'" % n)
		return null
	return _mesh[n]


static func names() -> Array:
	if _mesh.is_empty():
		_load_all()
	return _mesh.keys()


static func _load_all() -> void:
	for f: String in FILES:
		var ps := load(DIR + f + ".glb") as PackedScene
		if ps == null:
			push_error("CityKit: missing " + f)
			continue
		var root := ps.instantiate()
		for c in root.find_children("*", "MeshInstance3D", true, false):
			var m := (c as MeshInstance3D).mesh as ArrayMesh
			for s in m.get_surface_count():
				var mn := m.surface_get_name(s)
				var old := m.surface_get_material(s)
				if old != null and old.resource_name != "":
					mn = old.resource_name
				_imported.append(old)
				var use := &"kit"
				if mn.begins_with("foliage"):
					use = &"foliage"
				elif mn.begins_with("glass"):
					use = &"glass"
				elif String(c.name).begins_with("tiles_"):
					use = &"tiles_far" if c.name == &"tiles_far" else &"tiles"
				if c.name == &"rowboat":
					use = &"boat"
				elif c.name == &"ship_out":
					use = &"boat_out"
				m.surface_set_material(s, CityMaterials.get_mat(use))
			_mesh[StringName(c.name)] = m
		root.free()
	for n: StringName in _mesh.keys():
		if _mesh.has(StringName(n + "__1")):
			_mesh[n] = _fold(_mesh[n], [_mesh[StringName(n + "__1")], _mesh[StringName(n + "__2")]])
	for n: StringName in _mesh.keys():
		if String(n).contains("__"):
			_mesh.erase(n)


## One mesh whose far levels are separate outlines from the kit, so the engine picks between
## them by size on screen without another draw call.
static func _fold(near: ArrayMesh, far: Array) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in near.get_surface_count():
		var a := near.surface_get_arrays(s)
		var mat := near.surface_get_material(s)
		var lods := {}
		var least := (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
		for i in far.size():
			var m: ArrayMesh = far[i]
			for t in m.get_surface_count():
				if m.surface_get_material(t) != mat:
					continue
				var b := m.surface_get_arrays(t)
				var index: PackedInt32Array = b[Mesh.ARRAY_INDEX]
				if index.size() >= least:
					continue # this surface has nothing to leave out
				least = index.size()
				var base := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
				for k in Mesh.ARRAY_INDEX:
					if a[k] != null and b[k] != null:
						a[k].append_array(b[k])
				for j in index.size():
					index[j] += base
				lods[LEVEL_EDGE[i]] = index
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods)
		out.surface_set_material(s, mat)
	_levels[out] = far
	return out


static func has_levels(mesh: Mesh) -> bool:
	return _levels.has(mesh)


## The first of a piece's outlines with no more than `most` triangles, or its coarsest.
static func outline(mesh: Mesh, most: int) -> Mesh:
	for m: Mesh in [mesh] + _levels.get(mesh, []):
		var n := 0
		for k in m.get_surface_count():
			n += m.surface_get_array_index_len(k) / 3
		mesh = m
		if n <= most:
			break
	return mesh


## {end, far, shadow}: end 0 = always drawn; far = stand-in piece from `end` on.
static func rule(n: StringName) -> Dictionary:
	var s := String(n)
	if s.begins_with("win_"):
		if s.begins_with("win_far"):
			return {"end": 0.0, "shadow": false}
		return {"end": NEAR, "far": &"win_far_bare" if s.ends_with("bare") else &"win_far_shut", "shadow": false}
	if s.begins_with("tiles_") and s != "tiles_far":
		return {"end": NEAR, "far": &"tiles_far", "shadow": false}
	match n:
		&"tiles_far", &"ridge_far": return {"end": 0.0, "shadow": false}
		&"ridge": return {"end": NEAR, "far": &"ridge_far", "shadow": false}
		&"verge", &"gutter": return {"end": 60.0, "shadow": false}
		&"drum", &"dome", &"dome_tower", &"ship", &"ship_out", &"mast", &"crane", &"smokestack", &"tree_oak", &"cypress", &"tree_olive", &"glass_bay", &"glass_end":
			return {"end": 0.0, "shadow": true}
		&"chimney_0", &"chimney_1", &"chimney_2", &"pole": return {"end": 95.0, "shadow": true}
		&"hedge", &"pergola", &"tree_lemon", &"ivy_a", &"ivy_b", &"vine_a", &"beam", &"downpipe": return {"end": 75.0, "shadow": n != &"downpipe"}
		&"stall_a", &"stall_b", &"stall_c", &"stall_cloth": # every apple up close, a simpler heap from across the street
			return {"end": 13.0, "shadow": false, "alone": true}
		&"stall_far_a", &"stall_far_b", &"stall_far_c", &"stall_far_cloth":
			return {"begin": 13.0, "end": 65.0, "shadow": true, "alone": true}
		&"cart", &"well", &"fountain", &"vat", &"pier", &"stair", &"rowboat", &"trellis", &"net":
			return {"end": 65.0, "shadow": true}
		&"vane_goose", &"vane_fish": return {"end": 110.0, "shadow": false}
		&"clover", &"litter", &"sill_pots": return {"end": 34.0, "shadow": false}
		&"grass", &"tall_grass", &"lavender", &"fern", &"letter", &"shard_0", &"shard_1", &"shard_2", &"flower_box", &"fish_crate", &"rope_coil", &"sack", &"lantern", &"nest":
			return {"end": 42.0, "shadow": false}
		&"door_a", &"door_b": # set into the wall, which casts for them
			return {"end": 55.0, "shadow": false}
	return {"end": 55.0, "shadow": true}
