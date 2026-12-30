class_name HandCues
extends RefCounted
## What people near by do with their hands, read from the clip they are playing, and what a
## warden's helmet does once it has left the head.

const NEAR := 16.0
const CALL_GAP := 5.0 ## seconds between two sellers
## clip: [[second, sound], ...]. "call" and "gasp" are that person's own voice.
const CLIPS := {
	&"sweep": [[0.12, "sweep"], [0.82, "sweep"]],
	&"fold_wash": [[0.25, "fold"], [2.6, "pat"], [4.2, "pat"]],
	&"browse": [[5.6, "pat"]],
	&"call_wares": [[0.3, "call"]],
	&"gasp": [[0.1, "gasp"]],
}
const CLANK := 0.9 ## m/s down that is heard

var pool: SoundPool
var _seen: Dictionary = {} ## person: [clip, second]
var _call_in := 0.0
var _helmets: Dictionary = {} ## helmet: [position, speed down, seconds since it last moved]


func clear() -> void:
	_seen.clear()
	_helmets.clear()


## `folk` near the ear, `wardens` within earshot of a helmet.
func advance(dt: float, folk: Array, wardens: Array) -> void:
	_call_in -= dt
	for n: Variant in _seen.keys():
		if not is_instance_valid(n) or not folk.has(n):
			_seen.erase(n)
	for n: Variant in folk:
		if is_instance_valid(n):
			_clip(n)
	var rolls := 0.0
	var where := Vector3.ZERO
	for h: Variant in _helmets.keys():
		if not is_instance_valid(h):
			_helmets.erase(h)
	for w: Variant in wardens:
		if not is_instance_valid(w):
			continue
		var look: Variant = w.get("look")
		var h: Variant = look.get("helmet") if is_instance_valid(look) else null
		if is_instance_valid(h) and h is Node3D and (h as Node3D).is_inside_tree():
			var r := _helmet(dt, h)
			if r > rolls:
				rolls = r
				where = (h as Node3D).global_position
	pool.loop("helmet", "helmet_roll_loop", rolls, where if rolls > 0.0 else null, 0.85 + 0.3 * rolls, &"Sfx", 0.15)


func _clip(n: Node3D) -> void:
	var look: Variant = n.get("look")
	var actor: Variant = look.get("actor") if is_instance_valid(look) else null
	var p: AnimationPlayer = actor.get("player") as AnimationPlayer if is_instance_valid(actor) else null
	if p == null:
		return
	var clip := StringName(p.current_animation)
	if not CLIPS.has(clip):
		_seen.erase(n)
		return
	var now := p.current_animation_position
	var was: Array = _seen.get(n, [&"", now])
	var from: float = was[1] if was[0] == clip else maxf(0.0, now - 0.05)
	_seen[n] = [clip, now]
	for e: Array in CLIPS[clip]:
		var t: float = e[0]
		if (from < t and t <= now) if now >= from else (t > from or t <= now): # the second when the clip came round
			_make(n, e[1])


func _make(n: Node3D, sound: String) -> void:
	var at := n.global_position
	if sound != "call" and sound != "gasp":
		pool.at(sound, at + Vector3.UP * (0.1 if sound == "sweep" else 1.0), 0.0)
		return
	var who := VoiceCast.of_node(n)
	if not who.begins_with("folk"):
		return
	if sound == "call":
		if _call_in > 0.0:
			return
		_call_in = CALL_GAP
	pool.at("voice/%s_%s" % [who, sound], at + Vector3.UP * 1.6, 0.0, 1.0, &"Voice", -1, sound if sound == "call" else "voice")


## Returns how loudly it rolls. A helmet on a head does nothing.
func _helmet(dt: float, h: Node3D) -> float:
	var at := h.global_position
	if not h.top_level:
		if _helmets.has(h):
			_helmets.erase(h)
			pool.at("helmet_clank", at, -13.0, 0.8) # back on
		return 0.0
	if not _helmets.has(h):
		_helmets[h] = [at, 0.0, 0.0]
		return 0.0
	var s: Array = _helmets[h]
	s[2] += dt
	if at.is_equal_approx(s[0]): # moved in the physics step, so some frames see nothing
		if s[2] > 0.1:
			s[1] = 0.0
		return 0.0 if s[2] > 0.1 else pool.loop_level("helmet")
	var v: Vector3 = (at - s[0]) / maxf(s[2], 0.0001)
	var fell: float = s[1]
	s[0] = at
	s[1] = -v.y
	s[2] = 0.0
	if fell > CLANK and -v.y < fell * 0.4:
		pool.at("helmet_clank", at, lerpf(-12.0, 1.0, clampf(fell / 5.0, 0.0, 1.0)), 1.0)
	return clampf((Vector2(v.x, v.z).length() - 0.15) / 1.3, 0.0, 1.0) if absf(v.y) < 0.5 else 0.0
