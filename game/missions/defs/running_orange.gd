extends RefCounted
## 7. The clerks refused to sign the sorting law. Their refusal is filed in the
## registry, where only running people are left alone.

const R := Dye.RED
const O := Dye.ORANGE


static func data() -> Dictionary:
	return {
		"id": "running_orange", "title": "Running orange", "quarter": Quarter.RED,
		"blurb": "Messengers wear orange, and nobody stops a messenger. The clerks' refusal is on the registrar's desk. Run.",
		"start": "home_red",
		"brief": [["Oda", "Orange is for messengers. Orange may run."], ["Ilo", "And if I stop?"],
			["Oda", "Then you are a person in orange, standing about. Don't be that."]],
		"closing": [["Justice Corvin", "\"We, the clerks of the courts, will not sign.\" Nineteen names."], ["Ilo", "He told you they all had."],
			["Justice Corvin", "He told me a great many things. I have been bowing to the wrong hat."]],
		"days": [
			{"name": "Filing day", "wet": [R, Dye.YELLOW], "weather": "Clear", "wind": 0.3, "wardens": 9, "patrols": "The registrar looks up at every bell"},
			{"name": "Hearing day", "wet": [Dye.YELLOW, R], "weather": "Overcast", "wind": 0.55, "wardens": 11, "patrols": "A warden inside, by the shelves"},
			{"name": "Tax day", "wet": [R, Dye.YELLOW, Dye.BLUE], "weather": "Dusk", "wind": 0.25, "wardens": 12, "patrols": "Long queue, short tempers"},
		],
		"people": [
			{"id": "registrar", "model": "judge", "name": "Registrar Pine", "at": "registrar", "wears": R, "days": [0, 2], "turns": [["registry_in", 8.0], [Vector3(-58.5, 0, 20.4), 7.0]]},
			{"id": "registrar", "model": "judge", "name": "Registrar Pine", "at": Vector3(-59.6, 0, 28.8), "wears": R, "days": [1], "turns": [[Vector3(-58.5, 0, 31), 6.0], ["registry_in", 6.0], ["refusal", 4.0]]},
			{"id": "shelfwarden", "model": "warden", "name": "Warden", "at": Vector3(-61.6, 0, 21.8), "days": [1], "turns": [["registry_door", 9.0], [Vector3(-60, 0, 20), 8.0]]},
			{"id": "corvin", "model": "judge", "name": "Justice Corvin", "at": Vector3(-28.0, 0, -0.6), "face": "edge_red", "wears": Dye.NONE},
			{"id": "ada", "model": "folk_b", "name": "Clerk Ada", "at": Vector3(-72.4, 0, 33.4), "face": "red_court", "wears": R},
		],
		"parties": [
			{"id": "clerks", "name": "Clerk", "count": 4, "wears": R, "wait": 14.0, "path": [Vector3(-73.6, 0, 30.8), Vector3(-69.6, 0, 30.6), Vector3(-66.4, 0, 25.5), Vector3(-62.4, 0, 25.5), Vector3(-58.4, 0, 25.9)]},
		],
		"zones": [
			{"id": "registry", "guard": "registrar", "boxes": [[Vector3(-59.0, 1.5, 25.5), Vector3(9.4, 3.2, 10.4)]],
				"pass": [{"dye": O, "brisk": true}, {"party": "clerks"}, {"dye": R, "carry": "papers"}], "warn": "Have you got an appointment? Or an apron?", "patience": 2.6},
		],
		"things": [
			{"id": "refusal", "at": "refusal", "look": "letter", "scale": 1.5, "text": "Take the clerks' refusal", "stand": Vector3(-57.3, 0, 25.7), "from": "refusal",
				"lines": [["Ilo", "\"We will not sign.\" Underlined. Twice."]]},
			{"id": "sill", "at": Vector3(-64.3, 10.2, 28.8), "reach": 0.8, "text": "In through the balcony door", "passage": "registry_back", "again": true, "stand": "registry_sill"},
			{"id": "papers", "at": Vector3(-71.2, 0.6, 34.2), "look": "basket", "text": "Pick up the file tray", "carry": "papers", "again": true},
			{"id": "ada", "on": "ada", "text": "Ask who signed", "moment": true, "found": "A new friend",
				"lines": [["Clerk Ada", "Nobody. We all went home and baked instead."], ["Ilo", "The law says you all signed."], ["Clerk Ada", "The law can't bake, either."]]},
			{"id": "bell", "at": Vector3(-59.0, 16.7, 25.5), "look": "", "reach": 1.8, "text": "Look over the courts", "moment": true, "found": "The view from the red tower",
				"lines": [["Ilo", "Red roofs, red banners, red flowerpots. Somebody bought a lot of paint."]]},
			{"id": "scrap", "at": Vector3(-41.0, 9.8, 73.0), "look": "letter", "text": "Read the scrap", "moment": true, "found": "Letter scrap",
				"lines": [["Ilo", "\"Dear gardens, thank you for the seed, which we did not get.\" Never sent."]]},
			{"id": "corvin", "on": "corvin", "text": "Give the judge the clerks' letter", "from": "letter"},
		],
		"stages": [
			{"id": "look", "type": "reach", "title": "Running orange", "text": "Look the courts over from a roof", "at": [Vector3(-58.0, 12.8, 40.0), Vector3(-40.5, 12.8, 40.0)], "r": 4.5, "hint": "A view of the red tower"},
			{"id": "refusal", "type": "take", "main": true, "thing": "refusal", "title": "The registry", "text": "Take the clerks' refusal from the desk in the red tower", "hint": "Registrar's desk",
				"nudges": [["Ilo", "Messengers run in and out of there like it's their kitchen."], ["Oda", "Two wet colours will get along, if neither has time to dry."], {"mix": O}],
				"say": [["Ilo", "Nobody hangs messengers out to dry. I'll have to make my own."]]},
			{"id": "away", "type": "escape", "title": "Out of the courts", "text": "Get out of the courts and lose anybody who follows", "at": Vector3(-50.0, 0, 2.0), "r": 6.0, "hint": "The court gate"},
			{"id": "letter", "type": "deliver", "thing": "corvin", "title": "Nineteen names", "text": "Give the refusal to Justice Corvin on the square", "hint": "Justice Corvin",
				"done": [{"event": "letter_delivered", "data": {"quarter": Quarter.RED}}]},
		],
		"routes": [
			{"id": "messenger", "name": "As a messenger", "plain": false, "hint": "Orange runs in and runs out. It never stands still", "gate": [{"at": Vector3(-59, 0, 25.5), "r": 6.5, "dy": 2.0}, {"dye": O}],
				"bot": {"refusal": [{"dye": O, "left": 60.0}, {"use": "*"}]}},
			{"id": "banners", "name": "By the balcony", "plain": true, "hint": "A beam runs from the court roof to a balcony", "gate": [{"used": "sill"}],
				"bot": {"refusal": [{"use": "sill", "by": "roof"}, {"use": "*"}]}},
			{"id": "clerk", "name": "With the clerks", "plain": true, "hint": "Four clerks cross the court with nothing to say", "gate": [{"party": "clerks"}],
				"bot": {"refusal": [{"to": Vector3(-72.0, 11.1, 43.0), "by": "roof", "skip": "party:clerks"}, {"until": "party:clerks", "limit": 120.0}, {"to": Vector3(-74.6, 0, 31.0)}, {"follow": "clerks", "limit": 90.0}, {"use": "*", "pace": "walk"}]}},
		],
		"letter": Quarter.RED, "tool": "", "reward": "",
	}
