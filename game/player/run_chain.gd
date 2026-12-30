class_name RunChain
extends RefCounted
## A run without a stop. Every move that leads into the next is a link, and a
## long chain carries Ilo a little faster than a plain sprint. Stopping,
## stumbling or being caught breaks it; running along with nothing to jump lets
## it fade.
##
##   player.chain.links   how many moves in a row
##   player.chain.level   0..1, eased: for speed, camera and sound
##
## Hopping or sliding up and down the street earns nothing: a second jump in a
## row only counts across a gap or to another height, a second slide never.

signal changed(links: int, why: StringName) ## why: the move, timed (a link more for good timing), or stop, stumble, caught, fallen, faded

const MOVES := [&"vault", &"mantle", &"roll", &"slide", &"banner", &"swing", &"wallrun"]
const BREAKS := [&"stumble", &"caught", &"fallen"]
const FULL := 6 ## links for the full level
const PATIENCE := 0.7 ## seconds slower than SLOW before it breaks
const SLOW := 2.0
const FADE := 4.0 ## seconds without a new link

var links := 0
var level := 0.0

var _last: StringName = &""
var _slow := 0.0
var _since := 0.0
var _jump_from := Vector3.INF


func jumped(kind: StringName, at: Vector3) -> void:
	_jump_from = at
	if kind in [&"awning", &"wall"]:
		_link(kind)


## A jump is worth something once it has got somewhere.
func landed(p: Player) -> void:
	if not _jump_from.is_finite():
		return
	var from := _jump_from
	_jump_from = Vector3.INF
	var mid := (from + p.global_position) * 0.5
	mid.y = maxf(from.y, p.global_position.y)
	if _last != &"jump" or absf(from.y - p.global_position.y) > 0.5 or p.probe.ground(mid, 0.5, 1.2) == -INF:
		_link(&"jump")


## Good timing is worth a link of its own.
func timed() -> void:
	_link(&"timed")


func entered(state: StringName) -> void:
	if state in BREAKS:
		snap(state)
	elif state in MOVES and (state != &"slide" or _last != &"slide"):
		_link(state)


func snap(why: StringName) -> void:
	_last = &""
	_since = 0.0
	_jump_from = Vector3.INF
	if links > 0:
		links = 0
		changed.emit(0, why)


## Put somewhere else: nothing of the run before is left, not even its speed.
func reset() -> void:
	snap(&"stop")
	level = 0.0


func tick(p: Player, dt: float) -> void:
	_since += dt
	var idle := p.state in [&"ground", &"balance", &"hang", &"bow", &"cut"] and p.speed() < SLOW
	_slow = _slow + dt if idle else 0.0
	if p.carrying != &"" or _slow > PATIENCE:
		snap(&"stop")
	elif _since > FADE and p.state in [&"ground", &"balance"]:
		snap(&"faded")
	level = move_toward(level, clampf((links - 1.0) / (FULL - 1.0), 0.0, 1.0), dt * (1.2 if links > 0 else 0.8))


func _link(kind: StringName) -> void:
	links += 1
	if kind != &"timed": # the move it belongs to still counts as the last
		_last = kind
	_since = 0.0
	_slow = 0.0
	changed.emit(links, kind)
