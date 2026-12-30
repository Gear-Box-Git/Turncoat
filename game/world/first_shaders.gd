class_name FirstShaders
extends RefCounted
## Shows every 3D shader of the game once, alone, before anything else uses it.
##
## Godot 4.7.2 can lock up for good when a new shader first arrives on several
## kinds of mesh in one frame: the main thread holds the shader and waits for the
## workers to compile it, and every worker waits for the shader. One plain mesh a
## frame never fills the workers. After the files come the shaders that the crowd
## makes at run time. Boot calls this before any city or person is made.

const FOLDERS: Array[String] = ["res://world/shaders", "res://player/shaders", "res://npc", "res://hub/shaders"]

static var kept: Array[Shader] = [] ## what has been shown stays loaded


## Resolves when all have been drawn, one frame for each: about a second, or many
## on the very first start, while they are compiled. `told` hears how far it is, 0..1.
static func show(host: Node, told := Callable()) -> void:
	if not kept.is_empty() or DisplayServer.get_name() == "headless":
		return
	var view := SubViewport.new()
	view.size = Vector2i(16, 16)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.add_child(view)
	var cam := Camera3D.new()
	view.add_child(cam)
	cam.make_current()
	var sun := DirectionalLight3D.new() # so that the shadow passes are made as well
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-40, 20, 0)
	view.add_child(sun)
	var all := paths()
	for i in all.size():
		var path := all[i]
		if told.is_valid():
			told.call(float(i) / all.size())
		var shader: Shader = load(path)
		if shader == null or shader.get_mode() != Shader.MODE_SPATIAL:
			continue
		kept.append(shader)
		var mat := ShaderMaterial.new()
		mat.shader = shader
		var m := MeshInstance3D.new()
		m.mesh = QuadMesh.new()
		m.material_override = mat
		m.position.z = -1.0
		m.ignore_occlusion_culling = true
		m.extra_cull_margin = 100.0 # some shaders move their mesh far away
		view.add_child(m)
		await host.get_tree().process_frame
		if not is_instance_valid(view) or not view.is_inside_tree():
			return
		m.queue_free()
	# the crowd's shaders are written while the game runs, from the ones above
	var crowd := CrowdFigures.one_of_each(host)
	for i in crowd.size():
		var one := crowd[i]
		one.position.z = -1.0
		one.ignore_occlusion_culling = true
		one.extra_cull_margin = 100.0
		view.add_child(one)
		_keep(one)
		await host.get_tree().process_frame
		if not is_instance_valid(view) or not view.is_inside_tree():
			for rest in crowd.slice(i + 1):
				rest.free()
			return
		one.queue_free()
	await host.get_tree().process_frame
	if is_instance_valid(view):
		view.queue_free()


static func _keep(one: GeometryInstance3D) -> void:
	var mat := one.material_override
	if mat == null and one is MultiMeshInstance3D:
		mat = (one as MultiMeshInstance3D).multimesh.mesh.surface_get_material(0)
	if mat is ShaderMaterial and (mat as ShaderMaterial).shader not in kept:
		kept.append((mat as ShaderMaterial).shader)


static func paths() -> PackedStringArray:
	var out := PackedStringArray()
	for folder in FOLDERS:
		for f in ResourceLoader.list_directory(folder):
			if f.ends_with(".gdshader"):
				out.append(folder.path_join(f))
	return out
