class_name CrowdVoice
extends RefCounted
## Who speaks when. Keeps the street from talking all at once.

const EARSHOT := 24.0
const GAP := {"talk": 2.2, "whisper": 1.6, "shout": 0.7}
## Warnings the player must not miss don't wait for small talk to end.
const URGENT: Array[StringName] = [&"stare", &"stare_undyed", &"w_notice", &"w_ask", &"w_lost", &"join"]

var crowd: Crowd
var _last: Dictionary = {}
var _chat_in := 4.0


func _init(owner_crowd: Crowd) -> void:
	crowd = owner_crowd


## `dye` -2 means the colour being hunted, -1 none.
func bark(n: Npc, situation: StringName, kind := "talk", dye := -2) -> void:
	if crowd.player and n.distance_to_player() > (EARSHOT * 2.0 if kind == "shout" else EARSHOT):
		return
	if crowd.now - float(_last.get(kind, -9.0)) < (0.7 if situation in URGENT else float(GAP[kind])):
		return
	var line := Barks.pick(situation, -1 if n is Warden else n.quarter, crowd.hunt.dye() if dye == -2 else dye, crowd.rng)
	if line != "":
		_last[kind] = crowd.now
		Events.bark.emit(n, line, kind)


## Now and then somebody says something about lemons.
func small_talk(dt: float) -> void:
	_chat_in -= dt
	if _chat_in > 0.0:
		return
	_chat_in = crowd.rng.randf_range(5.0, 10.0)
	## a warden looking for another coat says so to someone in plain sight
	if Game.suspicion.level == Suspicion.Level.WANTED and not Game.suspicion.matches(crowd.player_dye):
		for w in crowd.wardens:
			if w.sees and w.distance_to_player() < 7.0:
				bark(w, &"w_passby", "talk")
				return
	var near: Array[Townsfolk] = []
	for n in crowd.people:
		if n is Townsfolk and n.lod == Npc.Lod.NEAR and n.reacting == 0 and n.distance_to_player() < 14.0:
			near.append(n)
	if near.is_empty():
		return
	var n := near[crowd.rng.randi_range(0, near.size() - 1)]
	var about: StringName = {Townsfolk.Act.SWEEP: &"sweep", Townsfolk.Act.SHOP: &"stall"}.get(n.act, &"chat")
	bark(n, about)
