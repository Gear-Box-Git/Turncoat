extends RefCounted
## 7. The clerks refused to sign the sorting law. Their refusal is filed in the
## registry, where only running people are left alone. First two dispatches for a
## messenger with sore feet, afterwards three smudged clerks, at lunch somewhere.

const R := Dye.RED
const O := Dye.ORANGE
const BAG := [["Ilo", "Two letters, one biscuit, and a list of every step in the courts. Nine hundred and four."]]


static func data() -> Dictionary:
	return {
		"id": "running_orange", "title": "Running orange", "quarter": Quarter.RED,
		"blurb": "Messengers wear orange, and nobody stops a messenger. The clerks' refusal is on the registrar's desk. Run.",
		"start": "home_red", "exit": "edge_red",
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
			{"id": "registrar", "model": "judge", "name": "Registrar Pine", "mood": "stern", "at": "registrar", "wears": R, "days": [0, 2], "turns": [["registry_in", 8.0], [Vector3(-58.5, 0, 20.4), 7.0]]},
			{"id": "registrar", "model": "judge", "name": "Registrar Pine", "mood": "stern", "at": Vector3(-61.0, 0, 26.9), "wears": R, "days": [1], "turns": [["registry_in", 6.0], [Vector3(-59.5, 0, 20.4), 7.0], ["refusal", 3.0]]},
			{"id": "shelfwarden", "model": "warden", "name": "Warden", "at": Vector3(-61.6, 0, 21.8), "days": [1], "turns": [["registry_door", 9.0], [Vector3(-60, 0, 20), 8.0]]},
			{"id": "corvin", "model": "judge", "name": "Justice Corvin", "mood": "worried", "at": Vector3(-28.0, 0, -0.6), "face": "edge_red", "wears": Dye.NONE},
			{"id": "tilly", "model": "folk_d", "name": "Messenger Tilly", "at": Vector3(-74.4, 0, 72.2), "face": Vector3(-72, 0, 74), "wears": O},
			{"id": "cook", "model": "folk_e", "name": "Cook Marl", "at": Vector3(-25.0, 0, 47.4), "face": Vector3(-30, 0, 50), "wears": R, "days": [0, 2]},
			{"id": "usher", "model": "folk_c", "name": "Usher Finch", "at": Vector3(-52.6, 0, 15.0), "face": Vector3(-49, 0, 15), "wears": R, "days": [0, 1]},
			{"id": "binder", "model": "folk_a", "name": "Binder Rook", "at": Vector3(-34.6, 0, 79.6), "face": Vector3(-38, 0, 81), "wears": R, "days": [1, 2]},
			{"id": "bram", "model": "folk_f", "name": "Clerk Bram", "at": Vector3(-15.0, 0, 51.6), "face": Vector3(-12, 0, 50), "wears": R, "days": [0]},
			{"id": "ivy", "model": "folk_d", "name": "Clerk Ivy", "at": Vector3(-24.6, 0, 26.6), "face": Vector3(-20, 0, 24), "wears": R, "days": [0]},
			{"id": "bram", "model": "folk_f", "name": "Clerk Bram", "at": Vector3(-25.0, 9.6, 57.6), "face": Vector3(-25, 9.6, 50), "wears": R, "days": [1]},
			{"id": "ivy", "model": "folk_d", "name": "Clerk Ivy", "at": Vector3(-39.6, 0, 16.8), "face": Vector3(-46, 0, 17), "wears": R, "days": [1]},
			{"id": "bram", "model": "folk_f", "name": "Clerk Bram", "at": Vector3(-68.6, 9.6, 11.8), "face": Vector3(-70, 9.6, 20), "wears": R, "days": [2]},
			{"id": "ivy", "model": "folk_d", "name": "Clerk Ivy", "at": Vector3(-31.0, 9.6, 20.4), "face": Vector3(-24, 9.6, 16), "wears": R, "days": [2]},
			{"id": "odo", "model": "folk_c", "name": "Clerk Odo", "at": Vector3(-87.4, 0, 48.2), "face": Vector3(-84, 0, 50), "wears": R, "days": [0]},
			{"id": "odo", "model": "folk_c", "name": "Clerk Odo", "at": Vector3(-69.6, 0, 71.6), "face": Vector3(-72, 0, 74), "wears": R, "days": [1]},
			{"id": "odo", "model": "folk_c", "name": "Clerk Odo", "at": Vector3(-52.6, 0, 80.4), "face": Vector3(-49, 0, 80), "wears": R, "days": [2]},
			{"id": "ada", "model": "folk_a", "name": "Clerk Ada", "at": Vector3(-72.4, 0, 33.4), "face": "red_court", "wears": R},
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
			{"id": "papers", "at": Vector3(-71.2, 0.6, 34.2), "look": "file_tray", "text": "Pick up the file tray", "carry": "papers", "again": true},
			{"id": "ada", "on": "ada", "stand": Vector3(-71.0, 0, 32.0), "text": "Ask who signed", "moment": true, "found": "A new friend",
				"lines": [["Clerk Ada", "Nobody. We all went home and baked instead."], ["Ilo", "The law says you all signed."], ["Clerk Ada", "The law can't bake, either."]]},
			{"id": "bell", "at": Vector3(-59.0, 16.7, 25.5), "look": "", "reach": 1.8, "text": "Look over the courts", "moment": true, "found": "The view from the red tower",
				"lines": [["Ilo", "Red roofs, red banners, red flowerpots. Somebody bought a lot of paint."]]},
			{"id": "scrap", "at": Vector3(-41.0, 9.8, 73.0), "look": "letter", "text": "Read the scrap", "moment": true, "found": "Letter scrap",
				"lines": [["Ilo", "\"Dear gardens, thank you for the seed, which we did not get.\" Never sent."]]},
			{"id": "tilly", "on": "tilly", "text": "Ask about the bag", "stage": "bag",
				"lines": [["Messenger Tilly", "Two dispatches left, and my feet have handed in their notice."], ["Ilo", "I could take them. I'm going that way. Any way."],
					["Messenger Tilly", "I put the bag down somewhere. Nobody would touch it. They'd have to run."]]},
			{"id": "bag", "at": Vector3(-76.0, 0.6, 18.9), "days": [0], "look": "sack", "scale": 0.7, "text": "Take the messenger's bag", "stage": "sack", "lines": BAG},
			{"id": "bag", "at": Vector3(-33.6, 0.9, 65.4), "days": [1], "look": "sack", "scale": 0.7, "text": "Take the messenger's bag", "stage": "sack", "lines": BAG},
			{"id": "bag", "at": Vector3(-80.4, 0.9, 51.6), "days": [2], "look": "sack", "scale": 0.7, "text": "Take the messenger's bag", "stage": "sack", "lines": BAG},
			{"id": "cook", "on": "cook", "text": "Hand over the dispatch", "stage": "run", "stays": true, "days": [0, 2],
				"lines": [["Cook Marl", "From the gardens? No. They'd never write to us. It's a recipe for soup."], ["Ilo", "Is it a good one?"], ["Cook Marl", "It says it wants our peppers."]]},
			{"id": "usher", "on": "usher", "text": "Hand over the dispatch", "stage": "run", "stays": true, "days": [0, 1],
				"lines": [["Usher Finch", "My hat size. Finally. They've been arguing since spring."], ["Ilo", "Who has?"], ["Usher Finch", "The hats."]]},
			{"id": "binder", "on": "binder", "text": "Hand over the dispatch", "stage": "run", "stays": true, "days": [1, 2],
				"lines": [["Binder Rook", "\"Bind the new law in red, all copies.\" It's a very thin law, for so much leather."]]},
			{"id": "bram", "on": "bram", "text": "Ask him to sign again", "stage": "names", "stays": true,
				"lines": [["Clerk Bram", "Again? Gladly. I've been practising. I do it on napkins."], ["Ilo", "Aren't you afraid of him?"], ["Clerk Bram", "Terribly. Mind the gravy."]]},
			{"id": "ivy", "on": "ivy", "text": "Ask her to sign again", "stage": "names", "stays": true,
				"lines": [["Clerk Ivy", "My sister married a blue. We wave, across the square. Give me the pen."]]},
			{"id": "odo", "on": "odo", "text": "Ask him to sign again", "stage": "names", "stays": true,
				"lines": [["Clerk Odo", "He asked who'd refuse. I put my hand up to ask what the question was."], ["Ilo", "And then?"], ["Clerk Odo", "Then I liked it up there. Where do I sign?"]]},
			_bell("a", Vector3(-45.4, 12.8, 35.0), [["Ilo", "One sock, up the bell. It says \"dunk\" now."]]),
			_bell("b", Vector3(-72.0, 9.8, 36.2), [["Ilo", "Three scarves and a glove. Sleep well, bell."]]),
			_bell("c", Vector3(-62.0, 15.0, 72.0), [["Ilo", "This one I've only turned round. It'll ring at the harbour."]]),
			{"id": "corvin", "on": "corvin", "text": "Give the judge the clerks' letter", "from": "letter"},
		],
		"sights": [
			{"id": "door", "at": "registry_door", "note": "The registry. People walk in slowly and run out", "say": [["Ilo", "Some of them run in, too. Those he doesn't even look at."]]},
			{"id": "balcony", "at": Vector3(-64.8, 9.6, 28.9), "note": "A balcony, and a beam boarded in on both sides", "say": [["Ilo", "Boards on both sides. Somebody was afraid of heights. Bless them."]]},
			{"id": "clerks", "at": Vector3(-73.6, 0, 30.8), "note": "Four clerks, crossing the court in step", "say": [["Ilo", "Left, right, left, sigh. In at the door, and out again."]]},
			{"id": "tilly", "at": Vector3(-74.4, 0, 72.2), "note": "A messenger, sitting down"},
			{"id": "queue", "at": Vector3(-50.6, 0, 24.0), "note": "The tax queue. It has a queue of its own", "days": [2]},
		],
		"stages": [
			{"id": "look", "type": "scout", "title": "Running orange", "text": "Look the courts over from the roofs round the red tower.", "at": [Vector3(-45.4, 12.8, 35.0), Vector3(-72.0, 9.8, 36.2), Vector3(-62.0, 15.0, 72.0)], "sights": ["door", "balcony", "clerks", "tilly", "queue"], "need": 3, "hint": "A view of the red tower",
				"nudges": [["Ilo", "The red tower's west of here. Every path in the courts ends at its door."], ["Ilo", "One roof shows the front, another shows the side. I've got all these roofs."]]},
			{"id": "bag", "type": "deliver", "thing": "tilly", "title": "Sore feet", "text": "Talk to the messenger resting by the fountain, in the yard south of the jail", "hint": "Messenger Tilly",
				"say": [["Ilo", "A messenger, sitting down. That's like seeing a fish on a bench."]],
				"nudges": [["Ilo", "South. There's a fountain, and somebody's shoes next to it."]]},
			_sack(0, "the bench in the great court, west of the red tower"),
			_sack(1, "the crates in the lane behind the south-east houses"),
			_sack(2, "the cart at the west end of the cross street"),
			_run(0, "to the cook by the stalls in the cross street, and to the usher on the wide street in the north"),
			_run(1, "to the usher on the wide street in the north, and to the binder in the lanes in the south-east"),
			_run(2, "to the cook by the stalls in the cross street, and to the binder in the lanes in the south-east"),
			{"id": "bells", "type": "gather", "of": ["bell_a", "bell_b", "bell_c"], "need": 2, "title": "Quiet, please", "text": "Muffle two of the three alarm bells on the roofs round the red tower. Which way will you be running?", "hint": "An alarm bell",
				"say": [["Ilo", "Everybody in there has a bell to pull. Three bells, up on the roofs. I've got two socks."], ["Ilo", "Best to do the ones I'd be running towards."]],
				"nudges": [["Ilo", "They're where I looked the place over from. I should have brought the socks then."], ["Ilo", "Two will do. The third can have its fun."]]},
			{"id": "refusal", "type": "take", "main": true, "thing": "refusal", "title": "The registry", "text": "Take the clerks' refusal from the desk in the red tower", "hint": "Registrar's desk",
				"nudges": [["Ilo", "Messengers run in and out of there like it's their kitchen."], ["Oda", "Two wet colours will get along, if neither has time to dry."], {"mix": O}],
				"say": [["Ilo", "Nobody hangs messengers out to dry. I'll have to make my own."]]},
			{"id": "bell", "type": "shake", "lead": 6.5, "person": "registrar", "shout": "The refusal! Ring the bell! Ring all of them!", "at": Vector3(-59.5, 12.8, 42.5), "title": "The bell", "text": "They are ringing for a coat. Lose them, or lose the colour", "hint": "Out of sight",
				"say": [["Ilo", "Underlined, twice, and out. Nobody has even..."]],
				"nudges": [["Ilo", "A bell can't describe a face. It can only just manage a colour."], ["Ilo", "There's red in every lane here. For once I'd like to look like everybody."]]},
			_names(0, "Bram: the stalls in the cross street. Odo: its far west end. Ivy: the corner of the square", "Filing day. They get a whole hour, and they walk as far as it goes."),
			_names(1, "Bram: a flat roof in the south-east. Odo: the jail yard fountain. Ivy: the lane east of the wide street", "Hearing day. Bram takes his sandwich where no judge can find him."),
			_names(2, "Bram: the flat roof north of the great court. Odo: the south end of the wide street. Ivy: the roof where the day began", "Tax day. Nobody eats in sight of the queue. They go upstairs."),
			{"id": "letter", "type": "deliver", "thing": "corvin", "title": "Nineteen names", "text": "Give the refusal to Justice Corvin on the square", "hint": "Justice Corvin",
				"done": [{"event": "letter_delivered", "data": {"quarter": Quarter.RED}}]},
		],
		"routes": [
			{"id": "messenger", "name": "As a messenger", "plain": false, "hint": "Orange runs in and runs out. It never stands still", "gate": [{"at": Vector3(-59, 0, 25.5), "r": 6.5, "dy": 2.0}, {"dye": O}],
				"bot": {"bag": [{"dye": R, "left": 40.0}], "run": [{"dye": R, "skip": "dressed"}, {"dye": O, "left": 60.0}], "names": [{"dye": R, "left": 60.0}], "refusal": [{"dye": R, "skip": "dressed"}, {"dye": O, "left": 60.0}, {"use": "*"}]}},
			{"id": "banners", "name": "By the balcony", "plain": true, "hint": "A beam runs from the court roof to a balcony", "gate": [{"used": "sill"}],
				"bot": {"bag": [{"dye": R, "left": 40.0}], "run": [{"dye": R, "left": 60.0}], "names": [{"dye": R, "left": 60.0}], "refusal": [{"use": "sill", "by": "roof"}, {"use": "*"}]}},
			{"id": "clerk", "name": "With the clerks", "plain": true, "hint": "Four clerks cross the court with nothing to say", "gate": [{"party": "clerks"}],
				"bot": {"bag": [{"dye": R, "left": 40.0}], "run": [{"dye": R, "left": 60.0}], "names": [{"dye": R, "left": 60.0}], 
					"refusal": [{"to": Vector3(-72.0, 11.1, 43.0), "by": "roof", "skip": "party:clerks"}, {"until": "party:clerks", "limit": 120.0}, {"to": Vector3(-74.6, 0, 31.0)}, {"follow": "clerks", "limit": 90.0}, {"use": "*", "pace": "walk"}]}},
		],
		"letter": Quarter.RED, "tool": "", "reward": "",
	}


static func _sack(on: int, where: String) -> Dictionary:
	return {"id": "sack", "days": [on], "type": "take", "thing": "bag", "title": "Tilly's bag", "text": "Fetch the bag from where Tilly sat down last: %s" % where, "hint": "A messenger's bag",
		"nudges": [["Ilo", "She sits down a lot, for a messenger. Something flat, about knee height."]]}


static func _bell(which: String, at: Vector3, lines: Array) -> Dictionary:
	return {"id": "bell_" + which, "at": at + Vector3(0, 0.6, 0), "look": "alarm_bell", "after": "alarm_bell_muffled", "upright": true, "stand": at, "reach": 1.2, "text": "Muffle the bell", "sound": "bow_rustle", "stage": "bells", "seconds": 1.0, "stays": true, "lines": lines}


static func _run(on: int, where: String) -> Dictionary:
	return {"id": "run", "days": [on], "type": "gather", "of": ["cook", "usher", "binder"], "need": 2, "title": "Two dispatches", "text": "Run Tilly's dispatches before the bell: %s." % where, "hint": "A dispatch",
		"clock": {"seconds": 80.0, "say": [["Ilo", "That's the bell. Tilly said it's mostly recipes. They'll keep."]], "text": "The bell has gone. Deliver them all the same: %s." % where},
		"nudges": [["Ilo", "In this coat they'd ask me why I'm running. In hers they'd ask why I'm not."], ["Oda", "Messengers don't buy that colour. They've no time. They catch it on the way."]]}


static func _names(on: int, where: String, say: String) -> Dictionary:
	return {"id": "names", "days": [on], "type": "gather", "of": ["bram", "ivy", "odo"], "title": "Three smudges", "text": "Three clerks must sign again. %s." % where, "hint": "A clerk at lunch",
		"say": [["Ilo", "Nineteen names, and I've had my thumb on three of them."], ["Ilo", say]],
		"nudges": [["Ilo", "Red coat, inky cuffs, a sandwich. That's a clerk at lunch."]]}


static func dressed(r: MissionRunner) -> bool:
	return r.player.coat.dye in [R, O]


static func used(r: MissionRunner, id: String) -> void:
	if r.stage().get("id", "") == "run" and id in r.stage().of and r.gathered() == r.need() - 1 and not r.late:
		r.signs.say("Both before the bell", "gold", 3.0)


static func entered(r: MissionRunner, id: String) -> void:
	if id == "bell":
		Events.mission_event.emit(&"sound", {"name": "noon_bell", "pos": r.place("refusal")})
