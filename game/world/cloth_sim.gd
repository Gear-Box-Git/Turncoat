class_name ClothSim
extends RefCounted
## Verlet cloth on a coarse grid, written to a small float texture the cloth
## shader reads. Coordinates are the visual's own: top edge at y 0, hanging down.

const NX := 15
const NY := 13
const GROUND := Vector2i(9, 9)

var texture: ImageTexture
var size: Vector2
var p := PackedVector3Array()
var o := PackedVector3Array()
var _rest := PackedFloat32Array([0, 0, 0])
var _t := 0.0
var _seed := 0.0
var _free := false
var _floor := -100.0
var _lumps := PackedVector3Array()
var _bytes := PackedFloat32Array()
var _acc := 0.0
var _let_go := 0.0
var _aim := Vector2.ZERO ## where the sheet settles: drawn towards whoever is under it
var _landed := 0.0 ## seconds since it came down
var _ground := PackedFloat32Array() ## heights under the sheet, GROUND samples over _area
var _area := Rect2()
var _rumple := PackedFloat32Array() ## how high each point rests above the ground: the folds of a heap


func _init(p_size: Vector2, p_seed: float) -> void:
	size = p_size
	_seed = p_seed
	for j in NY:
		for i in NX:
			p.append(rest_point(float(i) / (NX - 1), float(j) / (NY - 1)))
	o = p.duplicate()
	# Slack across the width is what lets folds form.
	_rest = PackedFloat32Array([size.x / (NX - 1) * 1.12, size.y / (NY - 1), 0.0])
	_bytes.resize(NX * NY * 4)
	texture = ImageTexture.create_from_image(_image())


## Mirrors the resting folds in cloth.gdshader closely enough to blend.
func rest_point(u: float, v: float) -> Vector3:
	var n := maxf(3.0, roundf(size.x * 1.9))
	var amp := (0.014 + 0.1 * pow(v, 0.7)) * minf(1.0, size.x * 0.5)
	return Vector3((u - 0.5) * size.x * (1.0 - 0.05 * v), -v * size.y, sin((u * n + _seed * 7.0) * TAU) * amp)


func poke(at: Vector3, v: Vector3, r: float) -> void:
	for lift: float in [-0.55, 0.0, 0.55]:
		var c := at + Vector3(0, lift, 0) + v * 0.03
		for k in range(NX, p.size()):
			var d := p[k] - c
			var l := d.length()
			if l < r:
				var out := v.normalized() * (r - l) * 0.8 + (d / maxf(l, 0.01)) * (r - l) * 0.35
				p[k] += out
				o[k] += out * 0.45 # keep part of it as speed


## Lets go of the line. `ground` holds GROUND heights over `area` (x and z), row by row,
## so the sheet hangs off a crate or a stall instead of lying level through it.
func release(ground: PackedFloat32Array, area: Rect2, lumps: PackedVector3Array) -> void:
	_free = true
	_let_go = _t
	_ground = ground
	_area = area
	_lumps = lumps
	for l in lumps:
		_aim += Vector2(l.x, l.z) / lumps.size()
	_aim = _aim.limit_length(0.8)
	_floor = 1000.0
	for h in ground:
		_floor = minf(_floor, h)
	_rumple.resize(p.size())
	for j in NY:
		for i in NX:
			var bend := sin(j * 0.55 + _seed * 20.0) * 1.3 + sin(i * 0.35 + _seed * 11.0) * 0.8
			var long := pow(absf(sin(i * 0.8 + bend)), 3.0)
			var cross := pow(absf(sin(j * 0.62 + i * 0.3 + _seed * 5.0)), 4.0)
			_rumple[j * NX + i] = 0.012 + 0.13 * long + 0.07 * cross


func _under(c: Vector3) -> float:
	var x := clampf((c.x - _area.position.x) / _area.size.x, 0.0, 1.0) * (GROUND.x - 1)
	var z := clampf((c.z - _area.position.y) / _area.size.y, 0.0, 1.0) * (GROUND.y - 1)
	var i := mini(int(x), GROUND.x - 2)
	var j := mini(int(z), GROUND.y - 2)
	var k := j * GROUND.x + i
	return lerpf(lerpf(_ground[k], _ground[k + 1], x - i), lerpf(_ground[k + GROUND.x], _ground[k + GROUND.x + 1], x - i), z - j)


## Lying still: the texture can stay as it is.
func done() -> bool:
	return _landed > 1.6


func step(dt: float, wet: bool, wind: float) -> void:
	if done():
		return
	_acc = minf(_acc + dt, 0.05)
	while _acc >= 1.0 / 60.0:
		_acc -= 1.0 / 60.0
		_tick(1.0 / 60.0, wet, wind)
	texture.update(_image())


func _tick(dt: float, wet: bool, wind: float) -> void:
	_t += dt
	var damp := 0.985 if not _free else lerpf(0.985, 0.55, clampf(_landed / 0.7, 0.0, 1.0))
	var fall := Vector3(0, -9.8 if not _free else -12.0, 0) * dt * dt * (1.0 if _landed < 0.5 else 0.3)
	var g := fall
	var gust := (sin(_t * 1.3 + _seed * 9.0) + 0.6 * sin(_t * 2.9)) * wind * (0.7 if wet else 1.8) * dt * dt
	for k in range(0 if _free else NX, p.size()):
		var c := p[k]
		if _free: # air caught under the middle holds it up, so the sheet comes down as a bell
			var u := float(k % NX) / (NX - 1) * 2.0 - 1.0
			var v := float(k / NX) / (NY - 1) * 2.0 - 1.0
			g = fall * (1.0 - 0.15 * (1.0 - u * u) * (1.0 - v * v))
		p[k] = c + (c - o[k]) * damp + g + Vector3(0, 0, gust * (1.0 + 0.6 * sin(c.x * 3.0 + _t * 2.0)))
		o[k] = c
	if _free and _landed < 0.3:
		_open_out()
	for it in 4:
		for j in NY:
			var r := j * NX
			for i in NX - 1:
				_link(r + i, r + i + 1, _rest[0], j == 0 and not _free)
		for j in NY - 1:
			var r := j * NX
			for i in NX:
				var a := p[r + i]
				var d := p[r + i + NX] - a
				var l := maxf(d.length(), 0.0001)
				if l > _rest[1] or _free:
					var m := d * ((l - _rest[1]) / l)
					if j == 0 and not _free:
						p[r + i + NX] -= m
					else:
						p[r + i] = a + m * 0.5
						p[r + i + NX] -= m * 0.5
	if _free:
		var touching := 0
		for k in p.size():
			var c := p[k]
			for l in _lumps:
				var d := c - l
				var r := 0.6
				if d.length_squared() < r * r:
					c = l + d.normalized() * r
					o[k] = c.lerp(o[k], 0.4)
					touching += 1
			var low := _under(c) + _rumple[k]
			if c.y < low:
				c.y = low
				o[k] = c.lerp(o[k], 0.1)
				touching += 1
			p[k] = c
		if touching > p.size() * 0.42 or _t - _let_go > 4.0:
			_landed += dt


## Air under a falling sheet spreads it, late and unevenly, so it covers people instead of
## landing as a rope, and gathers a little across its width.
func _open_out() -> void:
	var top := NY - 1
	var age := _t - _let_go
	var k := 0.075 * smoothstep(0.0, 0.35, age)
	for j in NY:
		var v := float(j) / top - 0.5
		for i in NX:
			var c := p[j * NX + i]
			if c.y > _floor + 0.12:
				var u := float(i) / (NX - 1) - 0.5
				var pull := (v * size.y * 0.9 + sin(u * 5.0 + _seed * 9.0) * 0.22 + _aim.y - c.z) * k * (1.0 + 0.5 * sin(i * 0.9 + _seed * 6.0))
				var side := (u * size.x * 0.95 + sin(v * 6.0 + _seed * 4.0) * 0.12 + _aim.x - c.x) * k * 0.9
				p[j * NX + i] = c + Vector3(side, 0, pull)
				o[j * NX + i] += Vector3(side, 0, pull) * 0.7


func _link(a: int, b: int, rest: float, pinned: bool) -> void:
	if pinned:
		return
	var d := p[b] - p[a]
	var l := maxf(d.length(), 0.0001)
	# Cloth resists stretch, hardly resists gathering.
	var k := 0.5 if l > rest else 0.02
	var m := d * ((l - rest) / l) * k
	p[a] += m
	p[b] -= m


func _image() -> Image:
	for k in p.size():
		var c := p[k]
		_bytes[k * 4] = c.x
		_bytes[k * 4 + 1] = c.y
		_bytes[k * 4 + 2] = c.z
	return Image.create_from_data(NX, NY, false, Image.FORMAT_RGBAF, _bytes.to_byte_array())
