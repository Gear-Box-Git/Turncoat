class_name MissionZone
extends RefCounted
## A place that is not for everybody. There is never a lock: somebody minds the
## door, says so when you do not belong, gives you a moment to leave and then
## shouts. What gets you past is the right look, or nobody looking.
##
## From a dictionary:
##   id, guard (person id), boxes [[centre, size], ...]
##   pass [{dye?, carry?, party?, blend?, walk?, bow?, brisk?}, ...]: any one
##        will do; brisk = not standing about
##   warn (what the guard says), patience (seconds, 2.5)

var d := {}
var inside := false
var bowed := false
var pressed := 0.0 ## how long the guard has had enough of you
var warned := false
var shouted := -99.0
var idle := 0.0 ## how long Ilo has stood still in here


func _init(p_d: Dictionary) -> void:
	d = p_d


func holds(p: Vector3) -> bool:
	for b: Array in d.boxes:
		var o: Vector3 = (p - (b[0] as Vector3)).abs() * 2.0
		var s: Vector3 = b[1]
		if o.x < s.x and o.y < s.y and o.z < s.z:
			return true
	return false


func admits(p: Player, cast: MissionCast) -> bool:
	for r: Dictionary in d.pass:
		if r.has("dye") and p.coat.dye != int(r.dye):
			continue
		if r.has("carry") and p.carrying != StringName(r.carry):
			continue
		if r.get("blend", false) and not p.is_blending():
			continue
		if r.has("party") and cast.beside != str(r.party):
			continue
		if r.get("walk", false) and p.is_running():
			continue
		if r.get("brisk", false) and idle > 2.0:
			continue
		if r.get("bow", false) and not bowed:
			continue
		return true
	return false


func tick(dt: float, r: MissionRunner) -> void:
	var p := r.player
	inside = holds(p.global_position + Vector3.UP * 0.9)
	if not inside:
		pressed = maxf(0.0, pressed - dt)
		idle = 0.0
		if pressed == 0.0:
			warned = false
			bowed = false
		return
	idle = 0.0 if Vector2(p.velocity.x, p.velocity.z).length() > 0.8 else idle + dt
	if p.state == &"bow":
		bowed = true
	if admits(p, r.cast) or r.calm_until > r.crowd.now:
		pressed = maxf(0.0, pressed - dt)
		return
	var g := r.cast.person(d.guard)
	if g == null or r.cast.is_blind(g) or r.crowd.sight.can_see(g, p.global_position) <= 0:
		return
	pressed += dt
	g.gaze = p.global_position
	if not warned:
		warned = true
		r.warned_by = d.id
		var words := str(d.get("warn", "Not in that coat, you don't."))
		Events.bark.emit(g, words, "talk")
		Events.callout.emit(g, words, "danger", 2.5) # seen with subtitles off, too
	elif pressed > float(d.get("patience", 2.5)) * Game.tune("reaction") and r.crowd.now - shouted > 8.0:
		shouted = r.crowd.now
		r.crowd.raise_hunt(g, p.coat.dye)
