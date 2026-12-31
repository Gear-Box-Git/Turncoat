class_name JobCues
extends RefCounted
## The things of a job: what Ilo picks up, hands over, unseals or carries, and the
## crate on its hook. Reads the running job; jobs need not know that it is there.

signal reads(seconds: float) ## something is about to be read aloud

const LOOKS := {"letter": "letter", "basket": "basket", "basket_cloth": "basket", "sack": "basket", "brick": "scrape", "jug": "glasshouse", "lantern": "lamp_out", "pen_case": "basket", "wax_box": "basket", "ledger": "letter", "loose_brick": "scrape"}
## Said before looks: the same crate can be opened or carried off.
const WORDS := {"put out": "lamp_out", "hoist": "flag_hoist", "lift the lid": "lid", "look under": "lid", "wave": "dry_flap", "shake": "slosh", "paste": "slosh"}
const NOT_PAPER: Array[String] = ["stone", "wall"] ## read with the eyes, nothing to unfold
const CRANE := "crane" ## reach key
const ROPE_GAP := 1.7 ## seconds between creaks of a load that is moving
const READY := 1.3 ## seconds of warning before a hanging load moves off
const LOOK_EVERY := 0.1
const FLIES := 0.5 ## m/s at which a letter is on the wind and no longer in a hand

var pool: SoundPool
var _carried: StringName = &""
var _loads: Dictionary = {} ## load node: [was still, seconds to the next creak, seconds it has hung still, warned]
var _letters: Dictionary = {} ## letter lying about: [where it was, looks in a row it has moved]
var _look := 0.0


## A thing or a load has come into the city.
func enter(n: Node, kind: StringName) -> void:
	if kind == &"MissionThing":
		var c := _on_used
		if not n.is_connected(&"used", c):
			n.connect(&"used", c)
		var d: Dictionary = n.get("data")
		if d.get("look", "") == "letter":
			_letters[n] = [null, 0]
	elif kind == &"SwingLoad" and not _loads.has(n):
		_loads[n] = [true, 0.0, 0.0, false]


func advance(dt: float, player: Node3D) -> void:
	for n: Variant in _loads.keys():
		if not is_instance_valid(n) or not (n as Node3D).is_inside_tree():
			_loads.erase(n)
			continue
		var was: Array = _loads[n]
		var still: bool = n.get("still")
		var at := (n as Node3D).global_position
		if still != was[0]:
			pool.at("crane", at + Vector3.UP * 4.0, 2.0 if not still else -3.0, 1.0 if not still else 0.86, &"Sfx", -1, CRANE)
			was[2] = 0.0
			was[3] = false
		was[0] = still
		was[2] += dt
		if still and not was[3] and was[2] > _hangs(n) - READY:
			was[3] = true
			pool.at("crane_ready", at + Vector3.UP * 2.0, 3.0, 1.0, &"Sfx", -1, CRANE)
		was[1] -= dt
		if not still and was[1] <= 0.0:
			was[1] = ROPE_GAP * pool.rng.randf_range(0.7, 1.3)
			pool.at("rope_creak", at + Vector3.UP, -2.0, 0.8, &"Sfx", -1, CRANE)
	_blown(dt)
	if player == null:
		_carried = &""
		return
	var c: Variant = player.get("carrying")
	var now := StringName(c) if c is StringName or c is String else &""
	if now != _carried:
		var what := now if now != &"" else _carried
		var paper := what in [&"papers", &"order"]
		if now != &"":
			pool.at("letter" if paper else "basket", player.global_position + Vector3.UP, 0.0)
		else:
			pool.at("letter" if paper else "basket_down", player.global_position, 0.0)
		_carried = now


## How long the load hangs at the stop it is at now.
static func _hangs(n: Node) -> float:
	var stops: Variant = n.get("stops")
	if not stops is Array or stops.is_empty():
		return INF
	return float(stops[int(n.get("stop")) % stops.size()].get("seconds", INF))


## A letter that the wind has taken can be followed by ear. Things move with the physics,
## which may be slower than the picture, so it looks a few times a second.
func _blown(dt: float) -> void:
	_look -= dt
	var look := _look <= 0.0
	if look:
		_look = LOOK_EVERY
	for n: Variant in _letters.keys():
		if not is_instance_valid(n) or not (n as Node3D).is_inside_tree():
			_letters.erase(n)
			continue
		var at := (n as Node3D).global_position
		var l: Array = _letters[n]
		if look:
			var moved: bool = l[0] is Vector3 and at.distance_to(l[0]) > FLIES * LOOK_EVERY and not _on_a_load(at)
			l[0] = at
			l[1] = l[1] + 1 if moved else 0
		var flies: bool = l[1] > 1 # a single jump: it was put there
		pool.loop("paper%d" % n.get_instance_id(), "paper_loop", 1.2 if flies else 0.0, at, 1.0, &"Sfx", 0.12 if flies else 0.5, "paper")


func _on_a_load(at: Vector3) -> bool:
	return _loads.keys().any(func(n: Variant) -> bool: return is_instance_valid(n) and (n as Node3D).global_position.distance_to(at) < 3.0)


## What using a thing sounds like, or "" when something else already says it.
static func sound_of(d: Dictionary) -> String:
	if d.has("passage") or d.has("carry"):
		return "" # the door and the hands have their own
	var id := str(d.get("id", ""))
	var says := str(d.get("text", "")).to_lower()
	if d.has("sound"):
		return str(d.sound)
	if id == "seal":
		return "seal"
	if says.begins_with("open"):
		return "door_open"
	if says.begins_with("buy"):
		return "coins"
	for word: String in WORDS:
		if says.contains(word):
			return WORDS[word]
	if LOOKS.has(d.get("look", "")):
		return LOOKS[d.look]
	if NOT_PAPER.any(func(w: String) -> bool: return says.contains(w)):
		return ""
	for word: String in ["letter", "read", "give", "swap"]:
		if says.contains(word):
			return "letter"
	return ""


## Words in quotation marks are read from paper.
static func aloud(text: String) -> bool:
	return text.begins_with("\"")


func _on_used(t: Node3D) -> void:
	var d: Dictionary = t.get("data")
	var lines: Array = d.get("lines", [])
	if d.has("seconds") and not lines.is_empty() and aloud(lines[0][1]):
		reads.emit(float(d.seconds) + 1.0)
	var s := sound_of(d)
	if s != "" and t.is_inside_tree():
		pool.at(s, t.global_position, 1.0)
