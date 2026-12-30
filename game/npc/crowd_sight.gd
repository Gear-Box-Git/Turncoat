class_name CrowdSight
extends RefCounted
## Who can see the player. A fixed number of rays a tick, taken in turns, and
## one sum of attention per full round.

const RAYS_PER_TICK := 12
const LOOKS_PER_TICK := 20
const MASK := 1 | 4 | 8 ## solid, people, cloth
const CHEST := 1.1
const HEAD := 1.6
const NEAR_SENSE := 2.0 ## felt even from behind
const WARNING := 1.2 ## seconds of staring before any shout
const LINGER := 1.5 ## seconds unseen before the staring starts to fade
const BLEND_RANGE := 0.35
const BUSY_REACH := 3.0 ## m; for those who mind their own affairs
const STILL_REACH := 10.0 ## m; for townsfolk, when the coat keeps still up on a roof
const BUSY_MIND := 0.6 ## and they make this much of it, where others make 1
const EXTRA_WITNESS := 2.5 ## m; a change right under their noses even they remark on
const DARK_REACH := 0.45 ## of their sight, for somebody in the dark between two lanterns
const DARK := 0.1 ## City.light_at there
const LIT := 0.5 ## and from here on nothing is lost: any day, rain and dusk too
const LIGHT_EVERY := 0.25 ## seconds between looks at the light, which cost rays
const AT_PLAYER := 1.0 ## the cloth being run through doesn't hide the runner

var crowd: Crowd
var watchers := 0
var light := 1.0 ## how well the player is lit: 0.1 in a dark lane, 1 by day or by a lantern
var hidden_by_dark := 1.0 ## what that leaves of everybody's sight
var _light_in := 0.0
var _cursor := 0
var _round_t := 0.0
var _peak := 0.0
var _count := 0
var _warden_watching: Warden
var _folk_watching: Array[Townsfolk] = []
var _noticed_at := INF
var _told_at := -99.0
var _watched_at := -99.0


func _init(owner_crowd: Crowd) -> void:
	crowd = owner_crowd


func tick(dt: float) -> void:
	_round_t += dt
	var people := crowd.people
	if crowd.player == null or people.is_empty():
		return
	_light_in -= dt
	if _light_in <= 0.0:
		_light_in = LIGHT_EVERY
		_read_light()
	var rays := 0
	var looks := 0
	while looks < LOOKS_PER_TICK:
		if _cursor >= people.size():
			_finish_round()
			_cursor = 0
			return
		if rays >= RAYS_PER_TICK:
			return
		var n := people[_cursor]
		_cursor += 1
		if n is Warden and (n.state == Warden.State.BURIED or crowd.now < n.content_until):
			n.sees = false
			continue
		if n.extra: ## they fill the street; they may glance up, but nothing comes of it
			n.sees = n.distance_to_player() < BUSY_REACH and can_see(n, crowd.player_pos) > 0
			continue
		looks += 1
		var cost := can_see(n, crowd.player_pos)
		rays += absi(cost)
		n.sees = cost > 0
		if n.sees:
			n.seen_at = crowd.now
			_noted(n)


func _read_light() -> void:
	light = 1.0
	if is_instance_valid(Game.city) and Game.city.has_method(&"light_at"):
		light = Game.city.call(&"light_at", crowd.player_pos)
	hidden_by_dark = lerpf(DARK_REACH, 1.0, smoothstep(DARK, LIT, light))


## Positive when visible; the size is the number of rays it took.
func can_see(n: Npc, target: Vector3, through_near_cloth := false) -> int:
	var eye := n.position + Vector3(0, Npc.EYE, 0)
	var to := target - n.position
	var d := to.length()
	var reach := maxf(n.sight_range * hidden_by_dark, minf(n.sight_range, NEAR_SENSE)) ## Oda is given no sight at all
	if crowd.player_blending:
		reach *= BLEND_RANGE
	if n.busy:
		reach = minf(reach, BUSY_REACH)
	elif crowd.player_high and not n is Warden and crowd.player_vel.length_squared() < 0.25:
		reach = minf(reach, STILL_REACH)
	if d > reach:
		return 0
	if d > NEAR_SENSE or n.busy:
		var flat := Vector3(to.x, 0.0, to.z)
		var fwd := Vector3(-sin(n.yaw), 0.0, -cos(n.yaw))
		if fwd.dot(flat) < n.sight_cos * flat.length():
			return 0
		## people don't look at the sky unless something is climbing there
		if to.y > 3.0 and to.y > flat.length() * 1.4 and not crowd.player_climbing:
			return 0
	if _clear(n, eye, target + Vector3(0, CHEST, 0), through_near_cloth):
		return 1
	return 2 if _clear(n, eye, target + Vector3(0, HEAD, 0), through_near_cloth) else -2


func _clear(n: Npc, from: Vector3, to: Vector3, through_near_cloth: bool) -> bool:
	var skip: Array[RID] = [n.get_rid()]
	for attempt in 5:
		var hit := crowd.ray(from, to, MASK, skip)
		if hit.is_empty():
			return true
		var o: Object = hit.collider
		if o is Warden and n is Warden:
			skip.append(hit.rid) ## wardens point things out to each other
		elif through_near_cloth and hit.position.distance_to(to) < AT_PLAYER and o is Area3D:
			skip.append(hit.rid)
		else:
			return false
	return false


func _noted(n: Npc) -> void:
	if crowd.is_hunted_by(n):
		crowd.hunt.sighting(not n is Warden)
		crowd.net.tell(n.id, crowd.net.knows(n.id) if Game.suspicion.level == Suspicion.Level.WASHED else crowd.player_dye)
		return
	if crowd.conspic <= 0.0:
		return
	var weight := lerpf(1.0, 0.35, clampf(n.distance_to_player() / (n.sight_range * hidden_by_dark), 0.0, 1.0))
	if n.quarter == Quarter.GREEN:
		weight *= 1.4
	if n.busy:
		weight *= BUSY_MIND
	_count += 1
	_peak = maxf(_peak, weight)
	if n is Warden:
		if _warden_watching == null or n.distance_to_player() < _warden_watching.distance_to_player():
			_warden_watching = n
	elif n is Townsfolk:
		_folk_watching.append(n)


func _finish_round() -> void:
	var s := Game.suspicion
	var amount := 0.0
	if _count > 0 and crowd.now >= crowd.immune_until:
		## a crowd is worse than one person, but not ten times worse
		amount = crowd.conspic * _peak * (1.0 + 0.15 * minf(_count - 1, 5.0))
	watchers = _count
	s.fill_scale = Game.tune("notice")
	var before := s.level
	if amount > 0.0:
		_watched_at = crowd.now
	if amount > 0.0 or crowd.now - _watched_at > LINGER:
		s.observe(amount, _round_t)
	if s.level == Suspicion.Level.NOTICED:
		if before == Suspicion.Level.CALM:
			_noticed_at = crowd.now
			_first_stare()
		_talk_about_it(amount)
	_round_t = 0.0
	_count = 0
	_peak = 0.0
	_warden_watching = null
	_folk_watching.clear()


## The warning: whoever is nearest stops and stares, out loud.
func _first_stare() -> void:
	var best: Townsfolk = null
	for n in _folk_watching:
		if best == null or n.distance_to_player() < best.distance_to_player():
			best = n
	if best:
		best.react(Townsfolk.React.STARE, &"stare_undyed" if crowd.player_dye == Dye.NONE else &"stare", crowd.player_dye)


func _talk_about_it(amount: float) -> void:
	if amount <= 0.0 or crowd.now - _noticed_at < WARNING * Game.tune("reaction"):
		return
	var s := Game.suspicion
	var dye := crowd.player_dye
	if _warden_watching and (s.notice >= Suspicion.NOTICE_FILL or crowd.net.knows(_warden_watching.id) == dye):
		_warden_watching.shout_out(dye)
		return
	if crowd.now - _told_at < 4.0:
		return
	for n in _folk_watching:
		if s.notice >= (0.65 if n.is_nosy() else Suspicion.NOTICE_FILL):
			_told_at = crowd.now
			crowd.hunt.tip(crowd.player_pos)
			crowd.net.tell(n.id, dye)
			n.whisper(dye)
			return


## Everybody who has the player in plain view at this very moment.
func witnesses() -> Array[Npc]:
	var out: Array[Npc] = []
	for n in crowd.people:
		if n is Warden and n.state == Warden.State.BURIED:
			continue
		if n.extra and n.distance_to_player() > EXTRA_WITNESS:
			continue
		if can_see(n, crowd.player_pos, true) > 0:
			out.append(n)
	out.sort_custom(func(a: Npc, b: Npc) -> bool: return a.distance_to_player() < b.distance_to_player())
	return out
