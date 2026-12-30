class_name PlayerPose
extends RefCounted
## What the body is doing, in the terms an animator needs. Rebuilt every tick
## and exposed as Player.pose_info.
##
## Always present: state, anim, anim_speed, speed, vy, lean (radians, + right),
## hand_l, hand_r (world Vector3 or null), wall_normal (ZERO when none),
## swing_angle, landing_speed, vault_height, progress (0..1 of a timed move),
## duration (seconds the timed move takes, else 0).

const T := preload("res://player/move_tune.gd")

var info := {}
var landing_speed := 0.0
var _last_facing := Vector3.FORWARD
var _lean := 0.0
var _since_land := 9.0
var _was_landing := 0.0
var _still := 0.0


func update(p: Player, move: MoveState, dt: float) -> void:
	var s := p.speed()
	var yaw_rate := _last_facing.signed_angle_to(p.facing, Vector3.UP) / maxf(dt, 0.001)
	_last_facing = p.facing
	_lean = lerpf(_lean, clampf(-yaw_rate * s * 0.012, -0.35, 0.35), 1.0 - exp(-9.0 * dt))
	_since_land += dt
	if landing_speed != _was_landing:
		_since_land = 0.0
		_was_landing = landing_speed
	_still = _still + dt if s < 0.2 and p.state == &"ground" else 0.0
	info = {
		"state": p.state, "anim": &"idle", "anim_speed": 1.0, "speed": s, "vy": p.velocity.y,
		"lean": _lean, "hand_l": null, "hand_r": null, "wall_normal": Vector3.ZERO,
		"swing_angle": 0.0, "landing_speed": landing_speed, "vault_height": 0.0,
		"progress": 0.0, "duration": 0.0, "climb_dir": Vector2.ZERO, "since_land": _since_land,
	}
	move.fill_pose(info)
	_pick(p, s)


func _pick(p: Player, s: float) -> void:
	var a: StringName = &"idle"
	var rate := 1.0
	match p.state:
		&"ground":
			if info.get("pivot", false):
				a = &"turn_180"
			elif info.get("stepping", false):
				a = &"step_up"
			elif s < 0.2:
				a = &"carry_idle" if p.carrying != &"" else &"idle"
				if _since_land < 0.25:
					a = &"land"
				elif p.looking_closer:
					a = &"crouch_perch"
			elif p.carrying != &"":
				a = &"carry_walk"
				rate = s / T.WALK
			elif s <= 2.4:
				a = &"walk"
				rate = s / T.WALK
			elif s <= 5.8:
				a = &"jog"
				rate = s / T.JOG
			else:
				a = &"sprint"
				rate = s / T.SPRINT
		&"balance":
			a = &"balance_idle" if s < 0.2 else &"balance_walk"
			rate = maxf(0.6, s / 1.4) if s >= 0.2 else 1.0
		&"air":
			if info.get("jump", &"") == &"awning" and float(info.get("air_time", 0.0)) < 0.45:
				a = &"awning_bounce"
			elif info.get("jump", &"") != &"" and p.velocity.y > 0.5:
				a = &"jump_start"
			else:
				a = &"fall"
		&"hang":
			var side: float = (info.climb_dir as Vector2).x
			if absf(side) > 0.1:
				a = &"shimmy_r" if side > 0.0 else &"shimmy_l"
				rate = absf(side) / T.SHIMMY
			else:
				a = &"hang"
		&"climb":
			var v: Vector2 = info.climb_dir
			a = &"climb_down" if v.y < -0.1 else &"climb_up"
			rate = v.length() / T.CLIMB
		&"wallrun": a = &"wallrun_up"
		&"stumble": a = &"land_hard"
		&"banner": a = &"banner_slide"
		&"fallen": a = &"fall"
		_: a = p.state # vault, mantle, slide, roll, bow, cut, caught, swing
	if info.get("path_anim", &"") != &"":
		a = info.path_anim
	info.anim = a
	info.anim_speed = rate
