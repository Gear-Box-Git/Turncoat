class_name CoatCues
extends RefCounted
## What the coat tells the ear: drips while wet, a warning before it sets, a heartbeat of drops
## when the colour is nearly gone, tails in the wind.

const LOW := 0.2 ## fraction of dye left at which the heartbeat starts
const DRYING := 2.0 ## seconds of wetness left

var pool: SoundPool
var beats := 0 ## heartbeats played, for tests
var warned := false
var _was_wet := 0.0
var _drip := 0.0
var _beat := 0.0


func advance(dt: float, coat: Object, pos: Vector3) -> void:
	if coat == null:
		return
	var wet: float = coat.get("wet_left")
	if wet > 0.0:
		_drip -= dt
		if _drip <= 0.0:
			_drip = pool.rng.randf_range(0.18, 0.75)
			pool.at("drip", pos, -2.0)
		if wet > DRYING:
			warned = false
		elif not warned and _was_wet > 0.0:
			warned = true
			pool.flat("ui/drying", -3.0, 1.0, &"Sfx", -1, false)
	elif _was_wet > 0.0 and int(coat.get("dye")) != Dye.NONE:
		pool.flat("ui/dried", -3.0, 1.0, &"Sfx", -1, false)
	_was_wet = wet
	var left: float = coat.call("fraction")
	if int(coat.get("dye")) == Dye.NONE or left > LOW:
		_beat = 0.0
		return
	_beat -= dt
	if _beat <= 0.0:
		var near := 1.0 - left / LOW
		_beat = lerpf(1.45, 0.62, near)
		beats += 1
		pool.flat("ui/heart_drip", lerpf(-12.0, -1.0, near), lerpf(0.96, 1.08, near), &"Sfx", -1, false)
