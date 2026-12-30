extends TestCase
## What the crowd wears.

## Machado, Oliveira and Fernandes 2009, as in ui/shaders/filter.gdshader.
const EYES := [
	[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)],
	[Vector3(0.152286, 1.052583, -0.204868), Vector3(0.114503, 0.786281, 0.099216), Vector3(-0.003882, -0.048116, 1.051998)],
	[Vector3(0.367322, 0.860646, -0.227968), Vector3(0.280085, 0.672501, 0.047413), Vector3(-0.011820, 0.042940, 0.968881)],
	[Vector3(1.255528, -0.076749, -0.178779), Vector3(-0.078411, 0.930809, 0.147602), Vector3(0.004733, 0.691367, 0.303900)],
]


## However faded or deep, a coat still looks more like its own dye than like any
## other, to every kind of eye the settings know; and people do differ.
func test_faded_cloth_keeps_its_colour() -> void:
	for eye in EYES.size() * 2 - 1: ## the filters come after the plain simulations
		for dye in Dye.ALL:
			var wrong := 0
			for who in 60:
				var c := _seen(NpcLook.cloth(dye, who), eye)
				var best := dye
				for other in Dye.ALL:
					if c.distance_to(_seen(Dye.color(other), eye)) < c.distance_to(_seen(Dye.color(best), eye)) - 0.0001:
						best = other
				wrong += int(best != dye)
			eq(wrong, 0, "%s to eye %d" % [Dye.label(dye), eye])
	var kinds := {}
	for who in 60:
		kinds[NpcLook.cloth(Dye.YELLOW, who).to_html()] = true
	check(kinds.size() > 25, "only %d yellows" % kinds.size())


func test_one_of_each_shows_every_shader() -> void:
	var shaders := {}
	var all := CrowdFigures.one_of_each(self)
	for g in all:
		var mats: Array = [g.material_override]
		var mesh: Mesh = null
		if g is MultiMeshInstance3D:
			mesh = (g as MultiMeshInstance3D).multimesh.mesh
		if mesh:
			check(mesh.get_surface_count() == 1 or g.material_override != null or not mesh.surface_get_material(0) is ShaderMaterial, "one shader at a time")
			for i in mesh.get_surface_count():
				mats.append(mesh.surface_get_material(i))
		for m: Variant in mats:
			if m is ShaderMaterial:
				shaders[(m as ShaderMaterial).shader] = true
	check(shaders.size() >= 7, "coat, skin, hair and four of water: %d" % shaders.size())
	for near: String in ["coat", "skin", "hair"]:
		check(shaders.has(PoseBake.crowd_shader(load("res://player/shaders/%s.gdshader" % near))), near + " is among them")
	for g in all:
		g.free()


## Each quarter has its own mix, and nobody hides the dye under white and grey.
func test_every_quarter_dresses_its_own_way() -> void:
	var sleeves: Array[int] = [0, 0, 0, 0]
	var shawls: Array[int] = [0, 0, 0, 0]
	for q in 4:
		for i in 6:
			var bake := PoseBake.of(NpcLook.FOLK[i], self)
			for k in 20:
				var p := bake.person(i + k * 6, NpcLook.HABITS[q])
				var bits := int((p[&"look_skin"] as Vector4).w)
				var bare := bits >> 10 & 1
				var shawl := bits >> 4 & 1
				sleeves[q] += bare
				shawls[q] += shawl
				check(bare + shawl < 2, "a shawl and white sleeves")
				check(bare == 0 or (p[&"look_cloth"] as Vector4).w == 1.0, "a white apron and white sleeves")
	check(sleeves[Quarter.GREEN] > sleeves[Quarter.RED] * 2, "sleeves up in the gardens: %s" % [sleeves])
	check(shawls[Quarter.RED] > shawls[Quarter.GREEN], "shawls in the courts: %s" % [shawls])
	print("     sleeves %s, shawls %s of 120" % [sleeves, shawls])


func test_who_moves_dresses_like_the_others() -> void:
	var l := NpcLook.new()
	l.build("folk_a", Dye.YELLOW, 7)
	eq(l.wear(), NpcLook.HABITS[Quarter.YELLOW])
	l.fitted = true
	l.settle(Quarter.YELLOW)
	check(l.fitted, "nothing to change at home")
	l.settle(Quarter.GREEN)
	eq(l.wear(), NpcLook.HABITS[Quarter.GREEN])
	check(not l.fitted, "chosen again")
	l.free()


func _through(v: Vector3, eye: int) -> Vector3:
	var r: Array = EYES[eye]
	return Vector3(v.dot(r[0]), v.dot(r[1]), v.dot(r[2]))


## OKLab
func _seen(c: Color, eye: int) -> Vector3:
	var v := Vector3(pow(c.r, 2.2), pow(c.g, 2.2), pow(c.b, 2.2)) ## as the filter has it
	if eye >= EYES.size():
		eye -= EYES.size() - 1
		var lost := v - _through(v, eye)
		v += Vector3(lost.x + 0.7 * lost.z, lost.y + 0.7 * lost.z, 0) if eye == 3 else Vector3(0, 0.7 * lost.x + lost.y, 0.7 * lost.x + lost.z)
		v = v.clamp(Vector3.ZERO, Vector3.ONE)
	v = _through(v, eye).clamp(Vector3.ZERO, Vector3.ONE)
	v = v.clamp(Vector3.ZERO, Vector3.ONE)
	var a := pow(v.dot(Vector3(0.41222, 0.53633, 0.05145)), 1.0 / 3.0)
	var b := pow(v.dot(Vector3(0.21190, 0.68070, 0.10740)), 1.0 / 3.0)
	var d := pow(v.dot(Vector3(0.08830, 0.28172, 0.62998)), 1.0 / 3.0)
	return Vector3(0.21045 * a + 0.79362 * b - 0.00407 * d, 1.97800 * a - 2.42859 * b + 0.45059 * d, 0.02590 * a + 0.78277 * b - 0.80868 * d)
