class_name VoiceCast
extends RefCounted
## Who sounds like what, and which wordless phrase fits a line of a given length.

const FOLK: Array[String] = ["folk_a", "folk_b", "folk_c", "folk_d", "folk_e", "folk_f"]
const NAMED: Array[String] = ["ilo", "oda", "mordant", "judge", "warden"]
const SPEECH := &"Speech" ## bus of lines that must be heard
const SYLLABLES := {"talk": [3, 4, 6, 8, 11, 14], "whisper": [3, 5, 7, 10], "shout": [2, 2, 3, 4]}

var pool: SoundPool
var _busy: Dictionary = {} ## speaker instance id: time free again
var _clock := 0.0


func advance(dt: float) -> void:
	_clock += dt


static func of_node(npc: Node) -> String:
	if npc == null or not is_instance_valid(npc):
		return "folk_a"
	if npc.is_in_group(&"warden"):
		return "warden"
	for key: String in ["voice", "model", "person_name"]:
		var v := str(npc.get_meta(key) if npc.has_meta(key) else npc.get(key)).to_lower()
		for n in NAMED + FOLK:
			if v.contains(n):
				return n
	var id: Variant = npc.get("id")
	return FOLK[posmod(int(id) if id is int else npc.get_instance_id(), FOLK.size())]


static func of_name(speaker: String) -> String:
	var s := speaker.to_lower()
	for n in NAMED:
		if s.contains(n):
			return n
	return FOLK[posmod(s.hash(), FOLK.size())]


## The take whose syllable count is nearest to the text's, so mouths and words end together.
static func take_for(text: String, kind: String) -> int:
	var count := 0
	var was := false
	for c in text.to_lower():
		var v := "aeiouy".contains(c)
		count += int(v and not was)
		was = v
	var best := 0
	var list: Array = SYLLABLES.get(kind, SYLLABLES.talk)
	for i in list.size():
		if absi(int(list[i]) - count) < absi(int(list[best]) - count):
			best = i
	if kind == "shout" and best == 0 and randf() < 0.5:
		best = 1 # two takes of the same length
	return best + 1


## Positional speech. Each person keeps a slightly different pitch for good. `matters`: a warning,
## a rumour or a hunter, which everything else makes room for.
func say(npc: Node, text: String, kind: String, matters := false) -> void:
	var bus: StringName = SPEECH if matters else &"Voice"
	if not SYLLABLES.has(kind):
		kind = "talk"
	var who := of_node(npc)
	if npc is Node3D and (npc as Node3D).is_inside_tree():
		var id := npc.get_instance_id()
		if float(_busy.get(id, 0.0)) > _clock and kind != "shout":
			return
		_busy[id] = _clock + 1.2
		var own := 0.94 + 0.12 * fposmod(float(hash(id)) * 0.000173, 1.0)
		pool.at("voice/%s_%s" % [who, kind], (npc as Node3D).global_position + Vector3.UP * 1.6, _db(kind), own, bus,
				take_for(text, kind), "voice" if kind == "talk" else kind)
	else:
		pool.flat("voice/%s_%s" % [who, kind], _db(kind) - 5.0, 1.0, bus, take_for(text, kind))


## Story lines, close and centred.
func narrate(speaker: String, text: String) -> void:
	pool.flat("voice/%s_talk" % of_name(speaker), -3.0, 1.0, SPEECH, take_for(text, "talk"))


static func _db(kind: String) -> float:
	return {"talk": 0.0, "whisper": 5.0, "shout": -7.0}.get(kind, 0.0)
