class_name MissionNudge
extends RefCounted
## Help for whoever is stuck, and for nobody else. A stage may carry up to three
## `nudges`, each vaguer than the next: they come after a while without getting
## anywhere, never while people talk or wardens run.
##
## nudge: [who, text], or {mix: dye}: the general lesson about mixing first,
## then the two sheets by name

const AFTER := [45.0, 50.0, 60.0] ## seconds without progress before each
const PACE := [0.6, 1.0, 1.6] ## by difficulty
const CLOSER := 6.0 ## metres nearer than ever before counts as progress

var r: MissionRunner
var given := 0
var still := 0.0
var _best := INF
var _was := []


func _init(runner: MissionRunner) -> void:
	r = runner


func begin() -> void:
	given = 0
	_best = INF
	moved()


## Something was got done: the player is not stuck.
func moved() -> void:
	still = 0.0


func tick(dt: float) -> void:
	if r.talking() or Game.suspicion.level >= Suspicion.Level.WANTED or Game.mode == Game.Mode.TIME_TRIAL:
		return
	var now := [r.gates.size(), r.noted.size(), r.got.size(), r.moments.size(), r.player.carrying]
	var d := r.target().distance_to(r.player.global_position)
	if now != _was or d < _best - CLOSER:
		_was = now
		_best = minf(d, _best)
		moved()
		return
	still += dt
	var list := words()
	if given >= list.size() or still < float(AFTER[mini(given, 2)]) * float(PACE[clampi(int(Settings.get_v("difficulty")), 0, 2)]):
		return
	moved()
	given += 1
	var n: Variant = list[given - 1]
	if n is Array:
		r.speak([n])
	else:
		_show_mix(n.mix)


func words() -> Array:
	var s := r.stage()
	if s.has("nudges"):
		return s.nudges
	return [["Ilo", "Up there I could see where I'm going."]] if r.player.global_position.y < 3.0 else []


## Points at two sheets that would do, the nearest pair there is.
func _show_mix(dye: int) -> void:
	if r.player.coat.dye == dye:
		return
	var pair := pair_for(dye)
	if pair.is_empty():
		return
	var a: Cloth = pair[0]
	var b: Cloth = pair[1]
	Events.callout.emit(a, "First %s" % Dye.label(a.dye), "gold", 14.0)
	Events.callout.emit(b, "Then %s, before it dries" % Dye.label(b.dye), "gold", 14.0)


func pair_for(dye: int) -> Array:
	var wet: Array = r.city.cloths().filter(func(c: Cloth) -> bool: return c.wet and not c.gone and c.dye in Dye.PRIMARIES and c.kind != "awning" and c.size.x > 1.2)
	var best := INF
	var out := []
	for a: Cloth in wet:
		var far := a.centre().distance_to(r.player.global_position)
		for b: Cloth in wet:
			var gap := a.centre().distance_to(b.centre())
			if a.dye == b.dye or Dye.mix(a.dye, b.dye) != dye or gap > 28.0 or absf(a.centre().y - b.centre().y) > 2.5:
				continue
			if gap * 1.5 + far * 0.6 < best:
				best = gap * 1.5 + far * 0.6
				out = [a, b]
	return out
