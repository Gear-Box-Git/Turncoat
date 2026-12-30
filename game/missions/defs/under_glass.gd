extends RefCounted
## 5. Mordant meets his forgers in the great glasshouse. Hear three lines, then
## take the minutes while everybody sees him to the door.

const G := Dye.GREEN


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
			{"id": "fern", "model": "folk_b", "name": "Gardener Fern", "at": Vector3(72.6, 0, -56.0), "wears": G, "days": [0, 2], "turns": [[Vector3(74, 0, -50), 8.0], [Vector3(74, 0, -66), 7.0]]},
			{"id": "fern", "model": "folk_b", "name": "Gardener Fern", "at": Vector3(75.6, 0, -65.6), "wears": G, "days": [1], "turns": [[Vector3(74, 0, -76), 7.0], [Vector3(74, 0, -56), 8.0], [Vector3(72, 0, -65), 4.0]]},
			{"id": "mordant", "model": "mordant", "name": "Mordant", "at": Vector3(75.4, 0, -58.4), "face": Vector3(72.4, 0, -59.0), "act": "talk", "mood": "sly", "sight": 5.0},
			{"id": "forger", "model": "judge", "name": "A judge", "at": Vector3(72.6, 0, -59.0), "face": Vector3(75.4, 0, -58.4), "act": "talk", "mood": "worried", "sight": 4.0},
			{"id": "oda", "model": "oda", "name": "Oda", "at": Vector3(35.4, 6.4, -39.4), "face": "home_green", "wears": Dye.NONE},
			{"id": "pim", "model": "folk_f", "name": "Pim", "at": Vector3(50.4, 0, -45.6), "face": Vector3(50, 0, -50), "wears": G},
		],
		"parties": [
			{"id": "waterers", "name": "Gardener", "count": 4, "wears": G, "wait": 26.0, "path": [Vector3(66.4, 0, -80.0), Vector3(74.2, 0, -80.0), Vector3(74.2, 0, -76.0), Vector3(74.2, 0, -70.0), Vector3(74.2, 0, -63.6)]},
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
			{"id": "home", "on": "oda", "text": "Give Oda the minutes", "from": "home"},
		],
		"stages": [
			{"id": "look", "type": "reach", "title": "Under glass", "text": "Find a roof with a view of the great glasshouse", "at": [Vector3(59.0, 6.4, -71.0), Vector3(59.0, 6.4, -38.0), Vector3(74.0, 6.4, -87.0)], "r": 5.0, "hint": "A view of the glasshouse"},
			{"id": "listen", "type": "listen", "at": "glass_talk", "r": 7.4, "dy": 7.0, "title": "Among the tomatoes", "text": "Get close enough to hear the meeting, and stay unnoticed", "hint": "The meeting",
				"say": [["Ilo", "Garden door, back door, and an open pane on the roof. He does like fresh air."]],
				"lines": [["Mordant", "The harbour must believe the gardens laughed at them. Laughing is what sticks."], ["A judge", "And if somebody finds the real letters?"],
					["Mordant", "They are under seal in the Purple Room. Nobody looks there, because everybody bows."]],
				"done": [{"say": [["Mordant", "That will be all. Mind the step. Mind the tomatoes."]]}]},
			{"id": "minutes", "type": "take", "main": true, "thing": "minutes", "title": "Item one", "text": "Take the minutes from the table while they see him out", "hint": "The minutes"},
			{"id": "away", "type": "escape", "title": "Out of the garden", "text": "Get away from the glasshouse", "at": Vector3(49.5, 0, -47.0), "r": 6.0, "hint": "Hedge lane"},
			{"id": "home", "type": "deliver", "thing": "home", "title": "Home", "text": "Bring the minutes to Oda on the roof of the green house", "hint": "Oda"},
		],
		"routes": [
			{"id": "door", "name": "By the garden door", "plain": false, "hint": "Yellow, then blue while it's wet: green", "gate": [{"at": "glasshouse_door", "r": 3.0, "weight": 40.0}, {"dye": G}],
				"bot": {"listen": [{"dye": G, "left": 70.0}, {"to": "glasshouse_door"}, {"to": Vector3(74.0, 0, -61.6), "pace": "walk"}], "minutes": [{"use": "*", "pace": "walk"}]}},
			{"id": "ribs", "name": "Along the roof", "plain": true, "hint": "Lie on the ridge, where a pane is open", "gate": [{"used": "pane"}],
				"bot": {"listen": [{"to": "glass_ridge", "by": "roof"}], "minutes": [{"use": "pane", "by": "roof"}, {"use": "*"}]}},
			{"id": "back", "name": "With the watering party", "plain": true, "hint": "Four people carry cans in by the back door", "gate": [{"party": "waterers"}],
				"bot": {"listen": [{"to": Vector3(74.0, 6.4, -87.0), "by": "roof", "skip": "party:waterers"}, {"until": "party:waterers", "limit": 120.0}, {"to": Vector3(65.4, 0, -80.0)}, {"follow": "waterers", "limit": 120.0}],
					"minutes": [{"use": "*", "pace": "walk"}]}},
		],
		"letter": -1, "tool": "", "reward": "",
	}


## The meeting is over: they walk him to the back door and look at nothing else.
static func entered(r: MissionRunner, id: String) -> void:
	if id != "minutes":
		return
	r.calm_until = r.crowd.now + 30.0
	for who: String in ["mordant", "forger"]:
		var n := r.cast.person(who)
		if n != null:
			n.gesture = &""
			n.goto(Vector3(74.2 + (0.7 if who == "forger" else -0.7), 0, -50.0)).goto("green_edge")
	var f := r.cast.person("fern")
	r.cast.face(f, "glasshouse_door")
	r.cast.blind(f, 25.0)
	r.cast.parties["waterers"].held = false
