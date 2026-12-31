extends RefCounted
## 5. Mordant walks to a meeting in the great glasshouse, by another way each day.
## Follow him, hear three lines, take the minutes while everybody sees him out,
## and be gone when he comes back for his hat. Seed labels name his forgers.

const G := Dye.GREEN
const LOOKS_BACK := [0.3, 0.62] ## of his way: there he stops and turns round
const BACK_FOR := 3.4 ## seconds
const WALKS := 1.5
const TOO_NEAR := 10.0
const LABELS := {
	"label_a": [["Ilo", "\"Runner beans. Mr Fennimore. Writes a very good harbour.\" He's never even had wet feet."]],
	"label_b": [["Ilo", "\"Radishes. Mrs Oake. Court capitals, and she does the seals.\" Paid in jam."]],
	"label_c": [["Ilo", "\"Quill, T. Does all four quarters. Keep somewhere dry.\" That's not how you label a person."]],
}


static func data() -> Dictionary:
	return {
		"id": "under_glass", "title": "Under glass", "quarter": Quarter.GREEN,
		"blurb": "Mordant is holding a meeting among the tomatoes, because nobody listens to tomatoes. Somebody should.",
		"start": "home_green",
		"brief": [["Oda", "He meets them in the glasshouse. Listen first, then take the minutes."], ["Ilo", "He writes minutes of his own plot?"],
			["Oda", "He was a clerk. They can't help it."]],
		"closing": [["Oda", "\"Item four: keep them cross with each other until spring.\""], ["Ilo", "And item five?"],
			["Oda", "\"More biscuits.\" There is a name here too. Tamsin Quill. She writes them for him."], ["Ilo", "Do you think she wants to?"], ["Oda", "Nobody wants to."]],
		"days": [
			{"name": "Watering day", "wet": [Dye.YELLOW, Dye.BLUE], "weather": "Clear", "wind": 0.2, "wardens": 8, "patrols": "Neighbours at every hedge"},
			{"name": "Pruning day", "wet": [Dye.YELLOW, Dye.BLUE], "weather": "Overcast", "wind": 0.45, "wardens": 10, "patrols": "The gardener stands inside"},
			{"name": "Late sun", "wet": [Dye.BLUE, Dye.YELLOW, Dye.RED], "weather": "Dusk", "wind": 0.3, "wardens": 12, "patrols": "Two wardens round the glass"},
		],
		"people": [
			{"id": "fern", "model": "folk_d", "name": "Gardener Fern", "at": Vector3(72.6, 0, -56.0), "wears": G, "days": [0, 2], "turns": [[Vector3(74, 0, -50), 8.0], [Vector3(74, 0, -66), 7.0]]},
			{"id": "fern", "model": "folk_d", "name": "Gardener Fern", "at": Vector3(75.6, 0, -65.6), "wears": G, "days": [1], "turns": [[Vector3(74, 0, -76), 7.0], [Vector3(74, 0, -56), 8.0], [Vector3(72, 0, -65), 4.0]]},
			{"id": "forger", "model": "judge", "name": "A judge", "at": Vector3(72.6, 0, -59.0), "face": Vector3(75.4, 0, -58.4), "act": "talk", "mood": "worried", "sight": 4.0},
			{"id": "oda", "model": "oda", "name": "Oda", "at": Vector3(35.4, 6.4, -39.4), "face": "home_green", "wears": Dye.NONE},
			{"id": "pim", "model": "folk_f", "name": "Pim", "at": Vector3(50.4, 0, -45.6), "face": Vector3(50, 0, -50), "wears": G},
		],
		"parties": [
			_walk(0, [Vector3(49.5, 0, -10.0), Vector3(49.5, 0, -43.0), Vector3(51.6, 0, -46.4), Vector3(56.0, 0, -48.6)]),
			_walk(1, [Vector3(14.0, 0, -45.9), Vector3(46.0, 0, -45.9), Vector3(52.0, 0, -46.6), Vector3(56.0, 0, -48.6)]),
			_walk(2, [Vector3(64.2, 0, -10.0), Vector3(64.1, 0, -16.0), Vector3(64.2, 0, -33.0), Vector3(65.6, 0, -38.0), Vector3(66.3, 0, -42.0)]),
			{"id": "waterers", "name": "Gardener", "count": 4, "wears": G, "wait": 24.0, "held": true, "path": [Vector3(66.4, 0, -80.0), Vector3(74.2, 0, -80.0), Vector3(74.2, 0, -76.0), Vector3(74.2, 0, -70.0), Vector3(74.2, 0, -63.6)]},
		],
		"zones": [
			{"id": "glass", "guard": "fern", "boxes": [[Vector3(74, 1.5, -65.0), Vector3(5.8, 3.2, 25.0)]], "pass": [{"dye": G, "walk": true}, {"party": "waterers"}],
				"warn": "Mind the seedlings! Who let you in here?", "patience": 3.0},
		],
		"things": [
			{"id": "minutes", "at": "minutes", "look": "letter", "scale": 1.5, "text": "Take the minutes", "stand": Vector3(74.0, 0, -60.0), "from": "minutes",
				"lines": [["Ilo", "Item one, forgeries. Item two, more forgeries. Neat handwriting."]]},
			{"id": "pane", "at": "glass_pane", "reach": 0.9, "text": "Climb in through the open pane", "passage": "glass_inside", "again": true, "stand": Vector3(74.4, 4.7, -67.0), "sound": "door_open"},
			{"id": "seeds", "at": Vector3(16.6, 0.7, -71.6), "look": "sack", "scale": 0.7, "text": "Look at the forgotten sack", "moment": true, "found": "Letter scrap",
				"lines": [["Ilo", "Seed corn. \"For the red courts, with love from the gardens.\" It never left."]]},
			{"id": "pim", "on": "pim", "text": "Ask what he is looking at", "moment": true, "found": "A new friend",
				"lines": [["Pim", "That hedge moved."], ["Ilo", "Hedges don't move."], ["Pim", "That's what it wants you to think."]]},
			{"id": "view", "at": Vector3(40.0, 13.2, -87.0), "look": "", "reach": 1.4, "text": "Look over the gardens", "moment": true, "found": "The view from the green tower",
				"lines": [["Ilo", "Somebody has cut that hedge into a goose."], ["Ilo", "Bernard gets everywhere."]]},
			{"id": "hat", "at": Vector3(74.5, 0.95, -58.6), "look": "", "reach": 0.5, "text": "Try the hat on", "stand": Vector3(74.4, 0, -59.9), "from": "hat", "moment": true, "found": "A hat with opinions",
				"lines": [["Ilo", "Too big. It smells of sealing wax and being right."]]},
			_label("label_a", 0, Vector3(40.0, 0.8, -28.4), Vector3(40.0, 0, -27.3)), _label("label_b", 0, Vector3(20.6, 0.9, -69.6)), _label("label_c", 0, Vector3(17.0, 0.8, -47.8)),
			_label("label_a", 1, Vector3(72.0, 0.8, -20.2)), _label("label_b", 1, Vector3(86.0, 0.8, -30.4)), _label("label_c", 1, Vector3(86.0, 0.8, -47.8)),
			_label("label_a", 2, Vector3(44.4, 7.2, -51.5)), _label("label_b", 2, Vector3(12.5, 7.2, -51.3)), _label("label_c", 2, Vector3(38.1, 13.6, -82.8)),
			{"id": "home", "on": "oda", "text": "Give Oda the minutes", "from": "home"},
		],
		"sights": [
			{"id": "door", "at": "glasshouse_door", "note": "A garden door, and somebody with secateurs", "say": [["Ilo", "She looks at a coat the way you'd look at a slug."]]},
			{"id": "pane", "at": "glass_pane", "note": "A pane propped open on the ridge", "say": [["Ilo", "He does like fresh air. So do the tomatoes."]]},
			{"id": "waterers", "at": Vector3(74.2, 0, -80.4), "note": "Watering cans, by the back door", "say": [["Ilo", "Four cans, all full. They're waiting for him to sit down before they go in."]]},
			{"id": "lane", "at": Vector3(49.5, 0, -46.0), "note": "The hedge lane, and neighbours all along it", "days": [0, 1]},
			{"id": "rounds", "at": Vector3(66.0, 0, -58.0), "note": "A warden's path round the glass", "days": [2], "say": [["Ilo", "Two of them, walking off their supper. Round and round."]]},
		],
		"stages": [
			{"id": "look", "type": "scout", "title": "Under glass", "text": "Look the great glasshouse over from the roofs round it.", "at": [Vector3(62.0, 6.4, -70.0), Vector3(62.0, 9.1, -55.0), Vector3(83.0, 9.6, -55.0)], "sights": ["door", "pane", "waterers", "lane", "rounds"], "need": 3, "hint": "A view of the glasshouse",
				"nudges": [["Ilo", "East from here, past the wide lane. You can't hide that much glass."], ["Ilo", "One side at a time. Then another roof, and the other side."]]},
			_follow(0, "down the wide lane from the north", "He's early. Coming down the wide lane, being bowed at."),
			_follow(1, "along the cross lane from the west", "He's taking the cross lane today. All of it. On foot, like a person."),
			_follow(2, "down the narrow lane by the long garden", "The narrow lane. He must think it's a short cut. It isn't."),
			{"id": "listen", "type": "listen", "at": "glass_talk", "r": 7.4, "dy": 7.0, "title": "Among the tomatoes", "text": "Get close enough to hear the meeting in the glasshouse, and stay unnoticed", "hint": "The meeting",
				"nudges": [["Ilo", "Talk goes up. So does warm air. So could I."], ["Ilo", "Fern minds the colour and minds people running. She doesn't mind the watering."], ["Ilo", "The open pane is right over their heads. There's a trellis on the east side."]],
				"say": [["Ilo", "Garden door, back door, and an open pane on the roof. He does like fresh air."]],
				"lines": [["Mordant", "The harbour must believe the gardens laughed at them. Laughing is what sticks."], ["A judge", "And if somebody finds the real letters?"],
					["Mordant", "They are under seal in the Purple Room. Nobody looks there, because everybody bows."]],
				"done": [{"say": [["Mordant", "That will be all. Mind the step. Mind the tomatoes."]]}]},
			{"id": "minutes", "type": "take", "main": true, "thing": "minutes", "title": "Item one", "text": "Take the minutes from the table while they see him out", "hint": "The minutes",
				"nudges": [["Ilo", "Everybody is looking at his back. It won't last."], ["Ilo", "Green, and slowly. Or behind the cans. Or straight down through the roof."], {"mix": G}]},
			{"id": "hat", "type": "shake", "person": "mordant", "shout": "My hat! And where are my minutes?", "at": Vector3(58.0, 6.4, -72.0), "title": "The hat", "text": "He came back for his hat. Lose them, or lose the colour", "hint": "Out of sight",
				"say": [["Ilo", "He's left his hat. Nobody leaves a hat like that."]],
				"nudges": [["Ilo", "It's the coat he saw. He never looks at faces."], ["Ilo", "Any other colour will do. Or a roof, and a long quiet wait."]]},
			_labels(0, "in the walled garden, in the wild garden in the west, and by the west lane", "Watering day. They'll be somewhere wet."),
			_labels(1, "two in the long garden in the north, one by the east lane", "They prune up in the long garden today. Everything gets a new label."),
			_labels(2, "up on the two flat roofs along the west lane, and on top of the high tower", "Late sun. Whoever wants it takes the pots up on the roof."),
			{"id": "home", "type": "deliver", "thing": "home", "title": "Home", "text": "Bring the minutes to Oda on the roof of the green house", "hint": "Oda"},
		],
		"routes": [
			{"id": "door", "name": "By the garden door", "plain": false, "hint": "In the gardens' own colour, at a stroll", "gate": [{"at": Vector3(74.0, 0, -55.0), "r": 2.2, "weight": 80.0}, {"dye": G}],
				"bot": {"follow": [{"dye": G, "left": 80.0}, {"tail": "mordant"}], "listen": [{"dye": G, "left": 70.0}, {"to": "glasshouse_door"}, {"to": Vector3(74.0, 0, -61.6), "pace": "walk"}], "minutes": [{"use": "*", "pace": "walk"}]}},
			{"id": "ribs", "name": "Along the roof", "plain": true, "hint": "Lie on the ridge, where a pane is open", "gate": [{"used": "pane"}],
				"bot": {"follow": [{"to": Vector3(57.0, 6.4, -38.0), "by": "roof", "days": [0, 2]}, {"to": Vector3(38.0, 6.4, -53.0), "by": "roof", "days": [1]}, {"until": "half_way", "limit": 120.0}, {"to": Vector3(58.0, 6.4, -39.0), "by": "roof"}, {"until": "seated", "limit": 120.0}], 
					"listen": [{"to": "glass_ridge", "by": "roof"}], "minutes": [{"use": "pane", "by": "roof"}, {"use": "*"}]}},
			{"id": "back", "name": "With the watering party", "plain": true, "hint": "Four people carry cans in by the back door", "gate": [{"party": "waterers"}],
				"bot": {"follow": [{"to": Vector3(57.0, 6.4, -38.0), "by": "roof", "days": [0, 2]}, {"to": Vector3(38.0, 6.4, -53.0), "by": "roof", "days": [1]}, {"until": "half_way", "limit": 120.0}, {"to": Vector3(58.0, 6.4, -39.0), "by": "roof"}, {"until": "seated", "limit": 120.0}], 
					"listen": [{"to": Vector3(74.0, 6.4, -87.0), "by": "roof", "skip": "party:waterers"}, {"until": "party:waterers", "limit": 120.0}, {"to": Vector3(65.4, 0, -80.0)}, {"follow": "waterers", "limit": 120.0}],
					"minutes": [{"use": "*", "pace": "walk"}]}},
		],
		"letter": -1, "tool": "", "reward": "",
	}



static func _walk(on: int, way: Array) -> Dictionary:
	return {"id": "mordant", "days": [on], "model": "mordant", "name": "Mordant", "mood": "sly", "count": 1, "wears": Dye.NONE, "load": false, "held": true, "once": true, "pace": WALKS,
		"path": way + [Vector3(67.0, 0, -48.6), Vector3(73.6, 0, -49.6), Vector3(74.0, 0, -52.4), Vector3(74.2, 0, -57.6), Vector3(75.4, 0, -58.4)]}


static func _follow(on: int, where: String, say: String) -> Dictionary:
	return {"id": "follow", "days": [on], "type": "tail", "party": "mordant", "near": 6.0, "far": 32.0, "turn": "Is somebody treading on my shadow?", "title": "A walk with Mordant",
		"text": "Follow Mordant to the glasshouse without being noticed. He comes %s" % where, "hint": "Mordant", "say": [["Ilo", say]],
		"nudges": [["Ilo", "Not on his heels. He turns round. People like that always turn round."], ["Ilo", "When he stops, I stop. Or I go by the roofs, where he never looks."]]}


static func _label(id: String, on: int, at: Vector3, stand: Variant = null) -> Dictionary:
	var d := {"id": id, "days": [on], "at": at, "look": "seed_label", "scale": 1.5, "text": "Read the seed label", "stage": "labels", "lines": LABELS[id]}
	if stand != null:
		d.stand = stand
	return d


static func _labels(on: int, where: String, say: String) -> Dictionary:
	return {"id": "labels", "days": [on], "type": "gather", "of": ["label_a", "label_b", "label_c"], "title": "Item two", "text": "Read the three seed labels: %s." % where, "hint": "A seed label",
		"say": [["Ilo", "\"Item two: my copyists. Names and addresses, see seed labels.\" He filed them under vegetables."], ["Ilo", say]],
		"nudges": [["Ilo", "A label wants a planter. A planter wants light."], ["Ilo", "White paper, in a box of earth, sticking up like a very small sail."]]}


static func _mordant(r: MissionRunner) -> MissionCast.Party:
	return r.cast.parties["mordant"]


static func half_way(r: MissionRunner) -> bool:
	return _mordant(r).gone > _mordant(r).length * 0.6 or seated(r)


static func seated(r: MissionRunner) -> bool:
	return r.cast.resting("mordant") == 1


## On his way he stops and looks back. Standing still is as good as not being there.
static func tick(r: MissionRunner, dt: float) -> void:
	if r.stage().get("id", "") != "follow":
		return
	var p := _mordant(r)
	var n := p.folk[0]
	var k: int = r.flags.get("looked", 0)
	var left: float = r.flags.get("looks", 0.0)
	if left > 0.0:
		left -= dt
		r.flags["looks"] = left
		n.yaw = lerp_angle(n.yaw, float(r.flags["back"]), minf(1.0, dt * 6.0))
		n.gesture = &"look_around"
		n.transform = Transform3D(Basis(Vector3.UP, n.yaw), n.position)
		var q := r.player
		if left < BACK_FOR - 1.0 and not r.flags.has("caught_out") and q.speed() > 0.6 and not q.is_blending() and n.position.distance_to(q.global_position) < TOO_NEAR and r.crowd.sight.can_see(n, q.global_position) > 0:
			r.flags["caught_out"] = true
			Events.bark.emit(n, "You there. Were you walking when I was walking?", "talk")
			Game.suspicion.notice = minf(0.95, Game.suspicion.notice + 0.35)
		if left <= 0.0:
			p.pace = WALKS
	elif k < LOOKS_BACK.size() and p.gone > p.length * float(LOOKS_BACK[k]) and not p.held and p.rest <= 0.0:
		p.pace = 0.0
		r.flags["looked"] = k + 1
		r.flags["looks"] = BACK_FOR
		r.flags["back"] = n.yaw + PI
		r.flags.erase("caught_out")
		r.signs.say("He looks back. Stand still" if k == 0 else "He looks back again", "danger", 2.0)


## The meeting is over: they walk him to the back door and look at nothing else.
static func entered(r: MissionRunner, id: String) -> void:
	if id == "follow":
		for f: String in ["looked", "looks", "back", "caught_out"]: # from a safe point he sets out afresh
			r.flags.erase(f)
		_mordant(r).pace = WALKS
		return
	var cans: MissionCast.Party = r.cast.parties["waterers"]
	if cans.held:
		cans.held = false
		cans.rest = 32.0
	if id == "hat":
		_mordant(r).held = true
		r.cast.person("mordant").clear_script()
		r.cast.person("mordant").hold_script().goto("glasshouse_door", 2.2)
		return
	if id in ["labels", "home"]:
		_mordant(r).held = true
		r.cast.person("mordant").clear_script()
		r.cast.person("mordant").hold_script().goto("green_edge")
		return
	if id != "minutes":
		return
	r.calm_until = r.crowd.now + 30.0
	_mordant(r).held = true
	for who: String in ["mordant", "forger"]:
		var n := r.cast.person(who)
		if n != null:
			n.gesture = &""
			n.goto(Vector3(74.2 + (0.7 if who == "forger" else -0.7), 0, -50.0)).goto("green_edge")
	var f := r.cast.person("fern")
	r.cast.face(f, "glasshouse_door")
	r.cast.blind(f, 25.0)
