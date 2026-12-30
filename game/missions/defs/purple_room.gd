extends RefCounted
## 9. The sealed letter on the judges' round table. Walking in, bowing and
## swapping it is the easy part: then it rains.

const P := Dye.PURPLE
const O := Dye.ORANGE


static func data() -> Dictionary:
	return {
		"id": "purple_room", "title": "The Purple Room", "quarter": Quarter.RED,
		"blurb": "The last real letter is under seal on the round table in the Red Dome. Only purple may walk in there. Purple does not hang on any line.",
		"start": "home_red",
		"brief": [["Oda", "Purple never hangs on a line. The judges wouldn't like you to know it's a mixture."], ["Ilo", "Of what?"],
			["Oda", "You've ruined enough of my sheets to work that out."],
			["Oda", "And bow properly. They notice bowing. They never notice faces."], ["Ilo", "It looks like rain."], ["Oda", "Then be quick, or be good at getting wet."]],
		"closing": [["Oda", "\"To the courts, from the gardens: seed for spring, for nothing.\" They thought it was a bill."], ["Ilo", "That's all four letters."],
			["Oda", "Four quarters who were never angry at each other. Somebody ought to tell them."], ["Ilo", "Out loud?"], ["Oda", "Very."]],
		"days": [
			{"name": "Council day", "wet": [Dye.RED, Dye.BLUE], "weather": "Overcast", "wind": 0.35, "wardens": 9, "patrols": "Three judges at the table"},
			{"name": "Portrait day", "wet": [Dye.BLUE, Dye.RED, Dye.YELLOW], "weather": "Clear", "wind": 0.5, "wardens": 11, "patrols": "The judges admire a portrait"},
			{"name": "Night sitting", "wet": [Dye.RED, Dye.BLUE, Dye.YELLOW], "weather": "Dusk", "wind": 0.4, "wardens": 12, "patrols": "Two judges, one of them asleep"},
		],
		"people": [
			{"id": "doorman", "model": "judge", "name": "Usher Glove", "at": Vector3(-5.2, 0, 21.0), "face": Vector3(-8, 0, 26), "wears": P},
			{"id": "judge0", "model": "judge", "name": "Judge Harrow", "at": "purple_guest_0", "wears": P, "turns": [["purple_letter", 10.0], [Vector3(-20, 9.6, 3), 11.0]]},
			{"id": "judge1", "model": "judge", "name": "Judge Pell", "at": "purple_guest_1", "wears": P, "days": [0, 1], "turns": [["purple_letter", 10.0], [Vector3(-20, 9.6, 0), 11.0]]},
			{"id": "judge2", "model": "judge", "name": "Judge Dozer", "at": "purple_guest_2", "wears": P, "turns": [["purple_letter", 10.0], [Vector3(-20, 9.6, 4), 11.0]]},
			{"id": "oda", "model": "oda", "name": "Oda", "at": Vector3(30.4, 6.4, 12.4), "face": Vector3(34, 6.4, 8), "wears": Dye.NONE},
			{"id": "cook", "model": "folk_e", "name": "Cook Bramble", "at": Vector3(-26.4, 0, 16.6), "face": Vector3(-20, 0, 16), "wears": Dye.RED},
		],
		"zones": [
			{"id": "door", "guard": "doorman", "boxes": [[Vector3(-8, 1.6, 18.4), Vector3(3.0, 3.4, 4.0)]], "pass": [{"dye": P, "walk": true}],
				"warn": "Purple only, and slowly.", "patience": 1.6},
			{"id": "table", "guard": "judge0", "boxes": [[Vector3(-8, 11.2, 8), Vector3(10.0, 3.6, 10.0)]], "pass": [{"dye": P, "bow": true}],
				"warn": "One bows, in here.", "patience": 5.0},
		],
		"things": [
			{"id": "seal", "at": "purple_letter", "look": "letter", "scale": 1.5, "text": "Swap the sealed letter", "stand": "letter_side", "from": "seal",
				"lines": [["Ilo", "One real letter out, one shopping list in."]]},
			{"id": "cook", "on": "cook", "text": "Ask about lunch", "moment": true, "found": "Kitchen talk",
				"lines": [["Cook Bramble", "Turnips. Again. We asked the gardens for seed once. Never heard back."], ["Ilo", "What if they did answer?"], ["Cook Bramble", "Then I owe somebody an apology and a soup."]]},
			{"id": "portrait", "at": Vector3(-13.2, 11.0, 4.6), "look": "", "reach": 1.0, "text": "Look at the portrait", "moment": true, "found": "A good likeness",
				"lines": [["Ilo", "Mordant, by Mordant. He gave himself a chin."]]},
			{"id": "view", "at": Vector3(-10.0, 10.6, 41.0), "look": "", "reach": 1.4, "text": "Look at the dome", "moment": true, "found": "The view of the dome",
				"lines": [["Ilo", "It's only a big bowl, upside down."]]},
			{"id": "home", "on": "oda", "text": "Give Oda the last letter", "from": "home"},
		],
		"stages": [
			{"id": "look", "type": "reach", "title": "The Purple Room", "text": "Look the Red Dome over from the roofs to the south", "at": [Vector3(-10.0, 9.6, 37.0), Vector3(-32.5, 9.6, 6.0)], "r": 4.5, "hint": "A view of the dome"},
			{"id": "seal", "type": "swap", "main": true, "thing": "seal", "title": "Under seal", "text": "Swap the sealed letter on the round table", "hint": "The round table",
				"nudges": [["Ilo", "What sort of cloth would a judge be made of?"], ["Oda", "Two sheets, one coat, and don't dawdle between them."], {"mix": P}],
				"say": [["Ilo", "Judges at the front, a ladder at the side, and nobody at all who expects me."]],
				"done": [{"weather": "rain", "seconds": 7.0, "wind": 0.7}, {"music": "rain_escape"}, {"say": [["Judge Dozer", "Hm? Is it raining?"], ["Ilo", "Oh no."]]}]},
			{"id": "out", "type": "escape", "title": "Rain", "text": "Get away from the dome before the rain takes the colour", "at": "edge_yellow", "r": 6.0, "hint": "The market side"},
			{"id": "home", "type": "deliver", "thing": "home", "title": "The long way home", "text": "Bring the last letter home to Oda", "hint": "Oda",
				"done": [{"event": "letter_delivered", "data": {"quarter": Quarter.GREEN}}]},
		],
		"routes": [
			{"id": "purple", "name": "In purple, with a bow", "plain": false, "hint": "Red, then blue while it's wet. Walk in. Bow", "gate": [{"at": "dome_door", "r": 3.0}, {"dye": P}],
				"bot": {"seal": [{"dye": P, "left": 60.0}, {"to": Vector3(-8.0, 0, 21.5)}, {"to": "letter_side", "pace": "walk"}, {"bow": true}, {"use": "*", "pace": "walk"}]}},
			{"id": "balcony", "name": "Over the balcony", "plain": true, "hint": "A ladder on the east side, and judges who admire a portrait", "gate": [{"at": "dome_ladder_top", "r": 3.0}],
				"bot": {"seal": [{"to": "dome_ladder"}, {"to": "dome_ladder_top"}, {"until": "backs_turned", "limit": 150.0}, {"use": "*"}]}},
			{"id": "loud", "name": "At a run, in orange", "plain": false, "hint": "Through the front door, before anybody has finished gasping", "gate": [{"at": "dome_door", "r": 3.0}, {"dye": O}],
				"bot": {"seal": [{"dye": O, "left": 60.0}, {"use": "*", "pace": "sprint"}]}},
		],
		"exit": Vector3(-26, 0, 2), "letter": Quarter.GREEN, "tool": "", "reward": "",
	}


static func setup(r: MissionRunner) -> void:
	for id: String in ["judge0", "judge1", "judge2"]:
		var n := r.cast.person(id)
		if n != null:
			n.sight_range = 9.0


## Everybody at the table has just turned to the portrait.
static func backs_turned(r: MissionRunner) -> bool:
	var n := r.cast.person("judge0")
	return n.gaze.is_finite() and n.gaze.distance_to(r.place("purple_letter")) > 4.0 and float(r.cast._turn["judge0"][1]) > 9.0


static func entered(_r: MissionRunner, id: String) -> void:
	if id == "seal":
		Audio.music("purple_room")
	elif id in ["out", "home"]:
		Audio.music("rain_escape")
