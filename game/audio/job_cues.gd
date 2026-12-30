class_name JobCues
extends RefCounted
## The things of a job: what Ilo picks up, hands over, unseals or carries, and the
## crate on its hook. Reads the running job; jobs need not know that it is there.

signal reads(seconds: float) ## something is about to be read aloud

const LOOKS := {"letter": "letter", "basket": "basket", "basket_cloth": "basket", "sack": "basket", "brick": "scrape", "jug": "glasshouse"}
const CRANE := "crane" ## reach key
const ROPE_GAP := 1.7 ## seconds between creaks of a load that is moving

var pool: SoundPool
var _carried: StringName = &""
var _loads: Dictionary = {} ## load node: [was still, seconds to the next creak]


## A thing or a load has come into the city.
func enter(n: Node, kind: StringName) -> void:
	if kind == &"MissionThing":
		var c := _on_used
		if not n.is_connected(&"used", c):
			n.connect(&"used", c)
	elif kind == &"SwingLoad" and not _loads.has(n):
		_loads[n] = [true, 0.0]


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
		was[0] = still
		was[1] -= dt
		if not still and was[1] <= 0.0:
			was[1] = ROPE_GAP * pool.rng.randf_range(0.7, 1.3)
			pool.at("rope_creak", at + Vector3.UP, -2.0, 0.8, &"Sfx", -1, CRANE)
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
	if LOOKS.has(d.get("look", "")):
		return LOOKS[d.look]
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
