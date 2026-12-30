class_name PoseBake
extends RefCounted
## One model's clips written into a texture, so that any number of people can be
## moved by the graphics card and drawn together. Made once a run from the same
## model, clips and shaders the near figures use, so nothing needs regenerating
## when those change.
##
## Texture: a row is one moment. Three texels a bone (a 3x4 matrix that takes the
## resting mesh to the pose), then the six leg joints that keep a coat off the legs.

const LEGS: Array[String] = ["LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot"]
const LEG_PARAMS: Array[String] = ["leg_hip_l", "leg_knee_l", "leg_foot_l", "leg_hip_r", "leg_knee_r", "leg_foot_r"]
const QUICK := 30.0 ## rows a second for clips that move the body along
const SLOW := 10.0
## Clips of the player's that nobody in the street ever needs.
const NOT_HERE: Array[StringName] = [&"awning_bounce", &"balance_idle", &"balance_walk", &"banner_slide", &"crouch_perch", &"cut", &"hang",
	&"mantle", &"roll", &"roll_quick", &"soar", &"shimmy_l", &"shimmy_r", &"slide", &"swing", &"vault", &"wallrun_up", &"jump_start", &"fall", &"land_hard"]
const CHILD := ":child" ## after a model's name: the same person, small, with a child's head
const CHILD_SIZE := 0.64
const CHILD_HEAD := 1.38
const HOLDS := {&"whisper": &"apple", &"carry_walk": &"basket", &"carry_idle": &"basket", &"sweep": &"broom", &"throw_water": &"bucket", &"warden_run": &"bucket"}

var model := ""
var first: Dictionary = {} ## clip -> first row
var rate: Dictionary = {} ## clip -> rows a second
var length: Dictionary = {} ## clip -> seconds
var loops: Dictionary = {}
var held: Dictionary = {} ## clip -> Array[Transform3D], where the thing in the hands is, by row of the clip
var poses: ImageTexture
var mid: ArrayMesh ## LOD1 and any helmet, with their materials
var far: ArrayMesh ## LOD2
var template: CharacterVisual ## never shown; answers what a person looks like
var _sources: Array = [] ## [our material, the near figure's], to copy settings again

static var _done: Dictionary = {}
static var _shaders: Dictionary = {}


## `host` only has to be in the tree.
static func of(who: String, host: Node) -> PoseBake:
	if _done.has(who) and is_instance_valid(_done[who].template):
		return _done[who]
	var b: PoseBake = _done.get(who)
	if b == null:
		b = PoseBake.new()
		b.model = who
	b.template = CharacterVisual.create(who.trim_suffix(CHILD), true)
	b.template.visible = false
	b.template.process_mode = Node.PROCESS_MODE_DISABLED
	host.add_child(b.template)
	if b.poses == null:
		b._bake()
		b._meshes()
		_done[who] = b
	return b


## Let go of everything, at the end of a run.
static func forget() -> void:
	_done.clear()
	_shaders.clear()


func row(clip: StringName, t: float) -> float:
	return float(first[clip]) + t * float(rate[clip])


func has(clip: StringName) -> bool:
	return first.has(clip)


## The thing in the hands at a moment, in the space of the figure.
func hand(clip: StringName, t: float) -> Transform3D:
	var a: Array = held[clip]
	var x := clampf(t * float(rate[clip]), 0.0, a.size() - 1.001)
	return (a[int(x)] as Transform3D).interpolate_with(a[int(x) + 1], x - int(x))


## What vary(n, wear) makes of this model: the shader values and the size.
func person(n: int, wear := CharacterVisual.WEAR) -> Dictionary:
	if template.has_method(&"vary"):
		template.vary(n, wear)
	var m: MeshInstance3D = template.find_child("LOD1", true, false)
	var out := {"scale": (template.get_child(0) as Node3D).scale * (CHILD_SIZE if model.ends_with(CHILD) else 1.0)}
	for p: StringName in [&"look_skin", &"look_hair", &"look_cloth"]:
		out[p] = m.get_instance_shader_parameter(p)
	return out


func _bake() -> void:
	var sk := template.skeleton
	var player := template.player
	var skin: Skin = (template.find_child("LOD1", true, false) as MeshInstance3D).skin
	var binds := skin.get_bind_count()
	var bone := PackedInt32Array()
	var rest: Array[Transform3D] = []
	for i in binds:
		var b := skin.get_bind_bone(i)
		bone.append(b if b >= 0 else sk.find_bone(skin.get_bind_name(i)))
		rest.append(skin.get_bind_pose(i))
	var legs := PackedInt32Array()
	for l in LEGS:
		legs.append(sk.find_bone(l))
	var data := PackedFloat32Array()
	var wide := binds * 3 + legs.size()
	var rows := 0
	for clip: StringName in player.get_animation_list():
		if clip in NOT_HERE:
			continue
		var a := player.get_animation(clip)
		var hz := QUICK if a.length < 1.5 else SLOW
		var n := maxi(2, ceili(a.length * hz) + 1)
		first[clip] = rows
		rate[clip] = (n - 1) / a.length
		length[clip] = a.length
		loops[clip] = a.loop_mode != Animation.LOOP_NONE
		data.resize((rows + n) * wide * 4)
		var things: Array[Transform3D] = []
		player.play(clip, 0.0)
		for i in n:
			## just short of the end: a loop would wrap to its start, which is the same pose
			player.seek(minf(i / float(rate[clip]), a.length - 0.0005), true)
			if model.ends_with(CHILD):
				sk.set_bone_pose_scale(sk.find_bone("Head"), Vector3.ONE * CHILD_HEAD)
			var at := (rows + i) * wide * 4
			for k in binds:
				var t := sk.get_bone_global_pose(bone[k]) * rest[k]
				var x := t.basis.x
				var y := t.basis.y
				var z := t.basis.z
				var o := t.origin
				data[at] = x.x
				data[at + 1] = y.x
				data[at + 2] = z.x
				data[at + 3] = o.x
				data[at + 4] = x.y
				data[at + 5] = y.y
				data[at + 6] = z.y
				data[at + 7] = o.y
				data[at + 8] = x.z
				data[at + 9] = y.z
				data[at + 10] = z.z
				data[at + 11] = o.z
				at += 12
			for l in legs:
				var o := sk.get_bone_global_pose(l).origin
				data[at] = o.x
				data[at + 1] = o.y
				data[at + 2] = o.z
				at += 4
			if HOLDS.has(clip):
				things.append(NpcProps.place(HOLDS[clip], sk, clip, i / float(rate[clip])))
		if HOLDS.has(clip):
			held[clip] = things
		rows += n
	var img := Image.create_from_data(wide, rows, false, Image.FORMAT_RGBAF, data.to_byte_array())
	img.convert(Image.FORMAT_RGBAH)
	poses = ImageTexture.create_from_image(img)


func _meshes() -> void:
	mid = ArrayMesh.new()
	far = ArrayMesh.new()
	var scene: Node = (load(CharacterVisual.DIR + model.trim_suffix(CHILD) + ".glb") as PackedScene).instantiate()
	var binds := (poses.get_width() - LEGS.size()) / 3
	for m: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if m.name == &"LOD0":
			continue
		var into := far if m.name == &"LOD2" else mid
		for s in m.mesh.get_surface_count():
			_add(into, m.mesh, s, _material(m.mesh.surface_get_material(s).resource_name, m.name == &"LOD2", binds))
	scene.free()


## The same surface with its bones as plain numbers, which the engine leaves alone.
static func _add(into: ArrayMesh, from: Mesh, s: int, mat: Material) -> void:
	var a := from.surface_get_arrays(s)
	var which := PackedFloat32Array()
	for b: int in a[Mesh.ARRAY_BONES]:
		which.append(b)
	var share := PackedFloat32Array(a[Mesh.ARRAY_WEIGHTS])
	a[Mesh.ARRAY_BONES] = null
	a[Mesh.ARRAY_WEIGHTS] = null
	a[Mesh.ARRAY_CUSTOM0] = which
	a[Mesh.ARRAY_CUSTOM1] = share
	into.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {},
		Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	into.surface_set_material(into.get_surface_count() - 1, mat)


func _material(slot: String, is_far: bool, binds: int) -> ShaderMaterial:
	var near: ShaderMaterial = template._material(slot, is_far)
	var mat := ShaderMaterial.new()
	mat.shader = crowd_shader(near.shader)
	mat.set_shader_parameter(&"crowd_poses", poses)
	mat.set_shader_parameter(&"crowd_binds", binds)
	_sources.append([mat, near])
	copy_settings()
	return mat


## Textures, patterns and the like, as the near figures have them now.
func copy_settings() -> void:
	for pair: Array in _sources:
		var near: ShaderMaterial = pair[1]
		for u: Dictionary in near.shader.get_shader_uniform_list():
			var v: Variant = near.get_shader_parameter(u.name)
			if v != null:
				(pair[0] as ShaderMaterial).set_shader_parameter(u.name, v)


func set_people(t: Texture2D) -> void:
	for pair: Array in _sources:
		(pair[0] as ShaderMaterial).set_shader_parameter(&"crowd_people", t)


## A near figure's shader, turned into one that poses itself: what is set for each
## figure there is looked up here, by the number that comes with each instance.
static func crowd_shader(near: Shader) -> Shader:
	if _shaders.has(near.resource_path):
		return _shaders[near.resource_path]
	var code := _flat(near.code, near.resource_path.get_base_dir())
	var each := RegEx.create_from_string("instance\\s+uniform\\s+(\\w+)\\s+(\\w+)[^;]*;")
	var sets := ""
	for m in each.search_all(code):
		sets += _lookup(m.get_string(2))
	## The legs are wanted only by drape(), so they are handed to it: a varying each
	## would be more than some cards allow.
	var legs := ""
	for l in LEG_PARAMS:
		code = RegEx.create_from_string("instance\\s+uniform\\s+vec3\\s+%s[^;]*;" % l).sub(code, "")
		legs += l + ", "
	code = RegEx.create_from_string("(?<!void )\\bdrape\\(").sub(code, "drape(" + legs, true)
	code = code.replace("void drape(", "void drape(vec3 " + legs.trim_suffix(", ").replace(", ", ", vec3 ") + ", ")
	code = each.sub(code, "varying flat $1 $2;", true)
	var start := "void vertex() {"
	if not code.contains(start):
		code += "\n" + start + "\n}\n"
	code = code.replace(start, POSE + start + "\n" + POSE_CALL + sets)
	var s := Shader.new()
	s.code = code
	_shaders[near.resource_path] = s
	return s


static func _flat(code: String, dir: String) -> String:
	var inc := RegEx.create_from_string("(?m)^\\s*#include\\s+\"([^\"]+)\"")
	var m := inc.search(code)
	while m != null:
		var path := m.get_string(1)
		if not path.begins_with("res://"):
			path = dir.path_join(path)
		code = code.substr(0, m.get_start()) + "\n" + (load(path) as ShaderInclude).code + code.substr(m.get_end())
		m = inc.search(code)
	return code


## People texture, a row each: skin, hair, cloth, old dye, new dye, (old id, new id, soak, wet).
static func _lookup(n: String) -> String:
	if n in LEG_PARAMS:
		return "\tvec3 %s = crowd_leg(%d, INSTANCE_CUSTOM);\n" % [n, LEG_PARAMS.find(n)]
	var from: String = {"look_skin": "0).%s", "look_hair": "1).%s", "look_cloth": "2).%s", "dye_from": "3).%s", "dye_to": "4).%s"}.get(n, "")
	if from != "":
		return "\t%s = crowd_person(INSTANCE_CUSTOM, %s;\n" % [n, from % "rgba"]
	match n:
		"pattern_from": return "\tpattern_from = int(crowd_person(INSTANCE_CUSTOM, 5).r + 0.5);\n"
		"pattern_to": return "\tpattern_to = int(crowd_person(INSTANCE_CUSTOM, 5).g + 0.5);\n"
		"soak": return "\tsoak = crowd_person(INSTANCE_CUSTOM, 5).b;\n"
		"wetness": return "\twetness = crowd_person(INSTANCE_CUSTOM, 5).a;\n"
		"fade_seed": return "\tfade_seed = INSTANCE_CUSTOM.w * 0.37;\n"
	push_warning("PoseBake: nobody says what '%s' is for a distant figure" % n)
	return "\t%s *= 0;\n" % n


const POSE := """
uniform sampler2D crowd_poses : filter_nearest, repeat_disable;
uniform sampler2D crowd_people : filter_nearest, repeat_disable;
uniform int crowd_binds = 93;

// INSTANCE_CUSTOM: row now, row it came from, how far over, number of the person.
vec4 crowd_person(vec4 c, int what) {
	return texelFetch(crowd_people, ivec2(what, int(c.w + 0.5)), 0);
}

vec4 crowd_cell(int x, float row) {
	int r = int(row);
	return mix(texelFetch(crowd_poses, ivec2(x, r), 0), texelFetch(crowd_poses, ivec2(x, r + 1), 0), fract(row));
}

vec3 crowd_leg(int i, vec4 c) {
	vec3 now = crowd_cell(crowd_binds * 3 + i, c.x).xyz;
	return c.z < 1.0 ? mix(crowd_cell(crowd_binds * 3 + i, c.y).xyz, now, c.z) : now;
}

void crowd_pose(vec4 c, vec4 which, vec4 share, inout vec3 v, inout vec3 n, inout vec3 t) {
	vec4 a = vec4(0.0);
	vec4 b = vec4(0.0);
	vec4 d = vec4(0.0);
	for (int i = 0; i < 4; i++) {
		if (share[i] < 0.004) {
			continue;
		}
		int x = int(which[i] + 0.5) * 3;
		vec4 p = crowd_cell(x, c.x);
		vec4 q = crowd_cell(x + 1, c.x);
		vec4 r = crowd_cell(x + 2, c.x);
		if (c.z < 1.0) {
			p = mix(crowd_cell(x, c.y), p, c.z);
			q = mix(crowd_cell(x + 1, c.y), q, c.z);
			r = mix(crowd_cell(x + 2, c.y), r, c.z);
		}
		a += p * share[i];
		b += q * share[i];
		d += r * share[i];
	}
	vec4 w = vec4(v, 1.0);
	v = vec3(dot(a, w), dot(b, w), dot(d, w));
	n = normalize(vec3(dot(a.xyz, n), dot(b.xyz, n), dot(d.xyz, n)));
	t = normalize(vec3(dot(a.xyz, t), dot(b.xyz, t), dot(d.xyz, t)));
}

"""
const POSE_CALL := """	crowd_pose(INSTANCE_CUSTOM, CUSTOM0, CUSTOM1, VERTEX, NORMAL, TANGENT);
	BINORMAL = cross(NORMAL, TANGENT);
"""
