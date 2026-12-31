extends RefCounted
## 10. The last job, in three acts, out of what the other nine taught.
## One: friends are asked to come, each in another street every day, and Oda's
## big cloth gets its six colours, one coat after the other. Two: four letters
## read aloud; each brings a quarter out of its doors and opens one side of the
## square, while the captain shuts another. Three: the cloth is not allowed, so
## it runs: across the town with every warden after it, and up the dome.

const JOBS := preload("res://world/layouts/jobs.gd")
const QUARTERS := {"yellow": Quarter.YELLOW, "red": Quarter.RED, "blue": Quarter.BLUE, "green": Quarter.GREEN}
const CROWDED := 28.0 ## metres round the big cloth in which nobody minds a change of coat
const CLOSES := 16.0 ## seconds in which no warden gets through the people
const HEAD_START := 60.0 ## how long they run after Tamsin
const LONGER := 9.0 ## and with a friend among them
const PLACES := {"red": "court", "blue": "harbour", "green": "garden"}
const SHUT := ["green", "red", "blue"] ## the side the captain shuts first, by day
const FRIENDS := {"greta": ["step_yellow", Vector3(7.8, 0, 16.6)], "cook": ["step_red", Vector3(-20.0, 0, 16.0)], "joss": ["step_blue", Vector3(-11.6, 0, -11.4)], "fern": ["step_green", Vector3(3.4, 0, -10.4)]}

const STEPS := ["step_yellow", "step_red", "step_blue", "step_green", "mordant_end"]
const MIDDLE := Vector3(-4, 0, 6)
const PEOPLE := 120 ## who only stand and listen, besides those who can see
const PATCHES := {"red": Dye.RED, "orange": Dye.ORANGE, "yellow": Dye.YELLOW, "green": Dye.GREEN, "blue": Dye.BLUE, "purple": Dye.PURPLE}
const ROOFS := ["yellow_roof", "blue_loft", "red_lookout"] ## where Tamsin waits, by day
## where the warden stands who minds the painters' things, by day: at, turns, what he keeps
const DOBBS := [
	[Vector3(-21.8, 0, 10.4), [[Vector3(-34, 0, 22), 8.0], ["painters_foot", 5.0]], [Vector3(-19.9, 1.6, 8.0), Vector3(3.6, 3.4, 5.0)], "Painters only. Are you paint?"],
	[Vector3(-17.0, 9.6, 10.6), [[Vector3(-30, 9.6, 0), 8.0], [Vector3(-15.6, 9.6, 13.2), 5.0]], [Vector3(-15.6, 11.2, 12.8), Vector3(3.4, 3.4, 3.0)], "Balcony's shut. The paint is thinking."],
	[Vector3(0.4, 18.5, 14.9), [[Vector3(20, 18, -10), 8.0], ["tower_west", 5.0]], [Vector3(-8.0, 20.0, 17.2), Vector3(12.0, 3.4, 3.0)], "One at a time on the plank! And no times for you!"],
]
const FRONT := {"id": "front", "guard": "captain", "boxes": [[Vector3(3.6, 1.6, 19.6), Vector3(6.4, 3.4, 6.0)]], "pass": [{"party": "walkers"}, {"blend": true}],
	"warn": "Nobody stands alone on the Chancellor's step!", "patience": 4.5}
const PRINT := [{"dye": Dye.RED}, {"use": "patch_red"}, {"dye": Dye.YELLOW}, {"use": "patch_yellow"}, {"dye": Dye.ORANGE}, {"use": "patch_orange"}, {"dye": Dye.BLUE}, {"use": "patch_blue"}, {"dye": Dye.GREEN}, {"use": "patch_green"}, {"dye": Dye.PURPLE}, {"use": "patch_purple"}]
const CLIMB := [{"to": "painters_foot", "days": [0], "skip": "up_there"}, {"until": "dobbs_away", "limit": 40.0, "days": [0], "skip": "up_there"}, {"to": Vector3(-17.4, 9.6, 8.0), "days": [1], "skip": "up_there"}, {"until": "dobbs_away", "limit": 40.0, "days": [1], "skip": "up_there"}]
const TIE := [{"use": "tie_west"}, {"until": "dobbs_away", "limit": 40.0, "days": [2]}, {"use": "tie_east"}]
const SWAPS := {"yellow": Dye.BLUE, "red": Dye.GREEN, "blue": Dye.ORANGE, "green": Dye.YELLOW} ## what a quarter puts on once it has heard its letter


static func data() -> Dictionary:
	return {
		"id": "everyones_colours", "title": "Everyone's colours", "quarter": Quarter.YELLOW,
		"blurb": "Four letters, one big cloth, one man on a balcony. Read them out loud.",
		"start": "home_yellow", "crowd": 110,
		"brief": [["Oda", "No swapping, no hiding. This time they have to hear you."], ["Ilo", "Every warden in town will be there."],
			["Oda", "Good. They've got quarters too."]],
		"closing": [["Mordant", "They will be at each other's throats by supper."], ["Oda", "They're sharing supper. That's what the tables are for."],
			["Mordant", "What colour is that coat? Tell me what colour it is!"], ["Ilo", "Yours, if you like. It was made before anybody asked."], ["Oda", "Come home, Ilo. Bring your friends. All of them, apparently."]],
		"days": [
			{"name": "The day", "wet": [Dye.RED, Dye.BLUE, Dye.YELLOW], "weather": "Clear", "wind": 0.35, "wardens": 12, "patrols": "Every warden there is"},
			{"name": "The day, windy", "wet": [Dye.BLUE, Dye.YELLOW, Dye.RED], "weather": "Overcast", "wind": 0.7, "wardens": 12, "patrols": "Hats in the air"},
			{"name": "The evening", "wet": [Dye.YELLOW, Dye.RED, Dye.BLUE], "weather": "Dusk", "wind": 0.25, "wardens": 11, "patrols": "Lanterns, and wardens under them"},
		],
		"people": [
			{"id": "mordant", "model": "mordant", "name": "Mordant", "at": "dome_balcony_door", "face": Vector3(8, 0, 24), "wears": Dye.PURPLE},
			{"id": "captain", "model": "warden", "name": "Captain Stitch", "at": Vector3(6.6, 0, 21.4), "days": [0, 2], "turns": [["step_yellow", 8.0], [Vector3(20, 0, 26), 9.0]]},
			{"id": "captain", "model": "warden", "name": "Captain Stitch", "at": Vector3(1.4, 0, 22.0), "days": [1], "turns": [[Vector3(-8, 0, 30), 8.0], ["step_yellow", 6.0], [Vector3(6, 0, 34), 5.0]]},
			{"id": "oda", "model": "oda", "name": "Oda", "mood": "pleased", "at": Vector3(-10.4, 0, 22.4), "face": "big_cloth", "wears": Dye.NONE, "sight": 0.0, "days": [0]},
			{"id": "oda", "model": "oda", "name": "Oda", "mood": "pleased", "at": Vector3(5.8, 0, 25.4), "face": "big_cloth", "wears": Dye.NONE, "sight": 0.0, "days": [1]},
			{"id": "oda", "model": "oda", "name": "Oda", "mood": "pleased", "at": Vector3(-8.0, 0, -19.4), "face": "big_cloth", "wears": Dye.NONE, "sight": 0.0, "days": [2]},
		] + _friends() + _helpers(),
		"parties": [
			{"id": "walkers", "name": "Local", "count": 4, "wears": Dye.YELLOW, "wait": 12.0, "path": [Vector3(25.8, 0, 34.4), Vector3(25.6, 0, 30.6), Vector3(18.0, 0, 26.0), Vector3(10.0, 0, 22.6), Vector3(4.4, 0, 21.0)]},
		],
		"zones": [], # each act brings its own, see entered()
		"things": _patches() + [
			{"id": "cloth", "at": "big_cloth", "look": "", "reach": 1.6, "text": "Take the big cloth down", "stage": "rag", "seconds": 1.4, "sound": "dry_flap",
				"lines": [["Ilo", "It's heavier than it looks. Six colours. That'll be it."], ["Oda", "Tamsin is up on a roof with a plan. Run, child!"]]},
			{"id": "double", "on": "tamsin", "text": "Swap hats with Tamsin", "stage": "chase", "seconds": 1.0, "reach": 0.8,
				"lines": [["Tamsin", "I've written a hundred lies about you. Let me run one."], ["Ilo", "They're fast."], ["Tamsin", "They stop for commas."]]},
			{"id": "tie_west", "at": Vector3(-15.4, 19.3, 17.3), "look": "", "reach": 0.9, "text": "Tie the first end", "stage": "tie", "seconds": 1.6, "sound": "rope_creak", "stand": "tower_west",
				"lines": [["Ilo", "One end. Now all I need is the rest of the dome."]]},
			{"id": "tie_east", "at": Vector3(-0.6, 19.3, 17.3), "look": "", "reach": 0.9, "text": "Tie the other end", "stage": "tie", "seconds": 1.6, "sound": "rope_creak", "stand": "tower_east",
				"lines": [["Ilo", "There. Now everybody's looking up."], ["Marguerite", "That's my yellow! Next to your blue, Joss!"], ["Joss", "And there's a bit in the middle that's both!"]]},
			{"id": "read_yellow", "at": "step_yellow", "look": "", "reach": 1.0, "text": "Read Marguerite's letter", "from": "first", "seconds": 2.6, "stand": "step_yellow",
				"lines": [["Ilo", "\"Dear Joss. I am sorry about the boat. I never wrote the other one. Your sister.\""], ["Joss", "That's my sister!"]]},
			{"id": "read_balcony", "at": "read_balcony", "look": "", "reach": 1.0, "text": "Read Marguerite's letter from up here", "from": "first", "seconds": 2.6, "stand": "read_balcony",
				"lines": [["Ilo", "\"Dear Joss. I am sorry about the boat. I never wrote the other one. Your sister.\""], ["Mordant", "Who let that coat onto my balcony?"]]},
			{"id": "read_red", "at": "step_red", "look": "", "reach": 1.0, "text": "Read the clerks' letter", "stage": "rest", "seconds": 2.2, "stand": "step_red",
				"lines": [["Ilo", "\"We, the clerks of the courts, will not sort our neighbours. Nineteen names.\""], ["Justice Corvin", "Twenty. Give me that pen."]]},
			{"id": "read_blue", "at": "step_blue", "look": "", "reach": 1.0, "text": "Read the pilots' letter", "stage": "rest", "seconds": 2.2, "stand": "step_blue",
				"lines": [["Ilo", "\"To the gardens, in the dry year: any boat, any day, no charge.\""], ["Pilot Wren", "And we meant it!"]]},
			{"id": "read_green", "at": "step_green", "look": "", "reach": 1.0, "text": "Read the gardeners' letter", "stage": "rest", "seconds": 2.2, "stand": "step_green",
				"lines": [["Ilo", "\"To the courts, from the gardens: seed for spring. It isn't a bill.\""], ["Cook Bramble", "Soup! Soup for everybody!"]]},
			{"id": "greta", "on": "greta", "text": "Ask Marguerite to come", "stage": "ask",
				"lines": [["Ilo", "I'm reading out your letter. In the square. Today."], ["Marguerite", "Out loud? With the spelling?"], ["Marguerite", "I'll bring pears. People listen better with pears."]]},
			{"id": "joss", "on": "joss", "text": "Ask Joss to come", "stage": "ask",
				"lines": [["Joss", "Me, in a square, with yellow people? ...Is my sister coming?"], ["Ilo", "I'm asking everybody."], ["Joss", "I'll get my good hat."]]},
			{"id": "cook", "on": "cook", "text": "Ask Cook Bramble to come", "stage": "ask",
				"lines": [["Cook Bramble", "Read what you like, love. I'll be the one with the soup."], ["Ilo", "What colour soup?"], ["Cook Bramble", "Soup colour."]]},
			{"id": "fern", "on": "fern", "text": "Ask Gardener Fern to come", "stage": "ask",
				"lines": [["Gardener Fern", "We don't go to the square. There's a hedge."], ["Ilo", "You could walk round the hedge."], ["Gardener Fern", "Huh. So you could."]]},
			{"id": "nerves", "on": "oda", "text": "Ask Oda if she's nervous", "from": "first", "moment": true, "found": "Old friends",
				"lines": [["Oda", "I've been nervous for twenty years. Today I'm only busy."]]},
			{"id": "goose", "at": Vector3(16.0, 6.5, 40.0), "look": "basket_goose", "text": "Look in the basket", "moment": true, "found": "Bernard, again",
				"lines": [["Ilo", "You have the best seat in the house."]]},
			{"id": "coat", "at": Vector3(16.6, 0.8, -1.4), "look": "", "reach": 1.0, "text": "Read the stone by the fountain", "from": "first", "moment": true, "found": "A small old thing",
				"lines": [["Ilo", "\"Selvedge: the edge that keeps a cloth from coming apart.\" Huh."]]},
		],
		"sights": [
			{"id": "captain", "at": Vector3(6.6, 0, 21.4), "days": [0, 2], "note": "Captain Stitch, minding a step", "say": [["Ilo", "He minds that step as if it might get up and leave."]]},
			{"id": "captain", "at": Vector3(1.4, 0, 22.0), "days": [1], "note": "Captain Stitch, minding a step", "say": [["Ilo", "He looks round three ways today. Somebody's told him about corners."]]},
			{"id": "walkers", "at": Vector3(25.8, 0, 34.4), "note": "People, walking in together", "say": [["Ilo", "Four of them, arm in arm, right up to the step. Nobody stops a crowd for being one."]]},
			{"id": "stair", "at": "dome_door", "note": "The dome door, wide open", "say": [["Ilo", "Every judge is out here to be looked at. So who's in there?"]]},
			{"id": "balcony", "at": "read_balcony", "note": "Mordant's balcony", "say": [["Ilo", "He's waving. Nobody's waving back. He's pretending it was a fly."]]},
		],
		"stages": [
			{"id": "look", "type": "scout", "title": "Everyone's colours", "text": "Look down on the square from the roofs round it.", "at": [Vector3(19.0, 6.4, 33.4), Vector3(-14.7, 9.6, 33.9)], "sights": ["captain", "walkers", "stair", "balcony"], "need": 3, "hint": "A view of the square",
				"nudges": [["Ilo", "The flat roofs to the south. Best seats, no ticket."], ["Ilo", "Who is standing, who is walking, and who thinks he owns it?"]]},
			{"id": "ask", "type": "gather", "of": ["greta", "cook", "fern", "joss"], "need": 3, "title": "Old friends", "text": "Ask friends from the four quarters to come to the square.", "hint": "A friend",
				"say": [["Ilo", "It's a long way across that square on my own. I know four people who owe each other a visit."]],
				"nudges": [["Ilo", "Marguerite in the market, the cook by the courts, Fern by the gardens, Joss by the harbour."], ["Ilo", "None of them is far from the square. Nobody ever is. That's the joke."],
					["Ilo", "There's one coat that is let in everywhere. The judges wear it."]]},
			{"id": "print", "type": "gather", "of": ["patch_red", "patch_orange", "patch_yellow", "patch_green", "patch_blue", "patch_purple"], "title": "The big cloth", "text": "Press a coat of each colour on Oda's cloth in the square, in any order.", "hint": "The big cloth",
				"say": [["Oda", "One more thing, now they're coming. My big cloth: six squares, one of everything."], ["Ilo", "I've only got the one coat."], ["Oda", "You've got the only coat."]],
				"nudges": [["Ilo", "Each square has a scrap pinned to it. That's what it wants to be."], ["Ilo", "Three of them hang on lines about town. The other three nobody hangs out. I make them."], ["Ilo", "What I've pressed is still dripping. So it's as good as washing."]]},
			{"id": "first", "type": "take", "main": true, "thing": "read_yellow", "or": "read_balcony", "title": "The first letter", "text": "Read the yellow letter under Mordant's balcony, or from it", "hint": "The step",
				"say": [["Ilo", "Four letters in my bag, and every one of them is shaking. No, that's me."]],
				"nudges": [["Ilo", "One step, one captain, one balcony. And more people walking in every minute."], ["Ilo", "In step with them I'm nobody. From the roof I'm quick. And judges use the stairs."], {"mix": Dye.PURPLE}]},
			{"id": "rest", "type": "gather", "of": ["read_red", "read_blue", "read_green"], "need": 3, "title": "Three more letters", "text": "Read the others on the court, harbour and garden sides of the square, in any order.", "hint": "A step",
				"nudges": [["Ilo", "Where they've heard their letter, they stand close. No warden gets through that."], ["Ilo", "He can only stand on one side. So I'll have the other two."]]},
			{"id": "rag", "type": "take", "thing": "cloth", "title": "Six colours too many", "text": "Get to Oda's cloth before the wardens do", "hint": "The big cloth",
				"say": [["Mordant", "Four letters! Ink! Ink washes out! ...What is that on the line?"], ["Oda", "A tablecloth, Chancellor."], ["Mordant", "It has ALL of them on it! Burn it! Fold it! Fold it and burn it!"]],
				"nudges": [["Ilo", "It's where I left it. It's hard to miss, that's rather the point."]]},
			_chase(0, "over the market"),
			_chase(1, "over the harbour"),
			_chase(2, "over the courts"),
			{"id": "climb", "type": "reach", "at": "tower_west", "r": 1.8, "dy": 1.8, "title": "Somewhere they can all see it", "text": "Carry the cloth up the dome: the painters have left ladders on the court side", "hint": "The painters' plank",
				"say": [["Ilo", "Where do you hang a cloth so nobody can say he hasn't seen it?"], ["Tamsin", "Over his head, dear. In one sentence."]],
				"nudges": [["Ilo", "West side of the dome. A ladder to the balcony, and another up the tower."], ["Ilo", "Somebody's minding the paint. He likes the view one way more than the other."], ["Ilo", "There's always the stair inside. It comes out on the same balcony."]]},
			{"id": "tie", "type": "gather", "of": ["tie_west", "tie_east"], "title": "The big cloth", "text": "Tie it between the two towers, one end and then the other", "hint": "A place to tie it",
				"nudges": [["Ilo", "A plank, a tower, a very small wind."], ["Ilo", "Slowly. The plank is as wide as my foot and that's all it needs."]]},
			{"id": "end", "type": "reach", "at": "mordant_end", "r": 4.0, "title": "Everyone", "text": "Come down to the dome door. Nobody is chasing you", "hint": "Mordant",
				"nudges": [["Ilo", "The painters' dust sheet hangs all the way down. That's a slide, if you squint."]]},
		],
		"routes": [
			{"id": "crowd", "name": "Through the crowd", "plain": true, "hint": "People are walking to the step already. Walk with them", "gate": [{"party": "walkers"}, {"at": Vector3(21.0, 0, 28.0), "r": 5.0, "weight": 90.0}, {"used": "read_yellow"}],
				"bot": {"look": [{"dye": Dye.YELLOW}], "ask": [{"to": Vector3(-10.0, 9.6, 36.2), "by": "roof"}, {"dye": Dye.PURPLE, "left": 80.0}, {"use": "cook", "pace": "walk", "by": "street"}, {"use": "joss", "pace": "walk", "by": "street"}, {"use": "greta", "pace": "walk", "by": "street"}], "print": PRINT, "climb": CLIMB, "tie": TIE, "first": [{"to": Vector3(22.4, 6.4, 35.6), "by": "roof", "skip": "party:walkers"}, {"until": "party:walkers", "limit": 120.0}, {"to": Vector3(25.8, 0, 35.4)}, {"follow": "walkers", "limit": 90.0}, {"use": "*", "pace": "walk"}]}},
			{"id": "roofs", "name": "Over the roofs", "plain": true, "hint": "From the south roof it's one drop and a short run", "gate": [{"at": Vector3(-8.0, 9.6, 35.0), "r": 6.0, "dy": 2.0, "weight": 90.0}, {"used": "read_yellow"}],
				"bot": {"look": [{"dye": Dye.YELLOW}], "ask": [{"to": Vector3(-10.0, 9.6, 36.2), "by": "roof"}, {"dye": Dye.PURPLE, "left": 80.0}, {"use": "greta", "pace": "walk", "by": "street"}, {"use": "fern", "pace": "walk", "by": "street"}, {"use": "cook", "pace": "walk", "by": "street"}], "print": PRINT, "climb": CLIMB, "tie": TIE, "first": [{"to": Vector3(-9.0, 9.6, 36.4), "by": "roof"}, {"until": "captain_away", "limit": 60.0}, {"use": "read_yellow"}]}},
			{"id": "stair", "name": "By the dome stair", "plain": false, "hint": "In purple, up the stair and out onto the balcony", "gate": [{"used": "read_balcony"}],
				"bot": {"look": [{"dye": Dye.YELLOW}], "ask": [{"to": Vector3(-10.0, 9.6, 36.2), "by": "roof"}, {"dye": Dye.PURPLE, "left": 80.0}, {"use": "fern", "pace": "walk", "by": "street"}, {"use": "joss", "pace": "walk", "by": "street"}, {"use": "cook", "pace": "walk", "by": "street"}], "print": PRINT, "climb": CLIMB, "tie": TIE, "first": [{"dye": Dye.PURPLE, "left": 60.0}, {"use": "read_balcony"}]}},
		],
		"exit": Vector3(33.0, 0, 16.4), "letter": -1, "tool": "", "reward": "",
	}


static func _chase(day: int, where: String) -> Dictionary:
	return {"id": "chase", "days": [day], "type": "take", "thing": "double", "title": "Run", "text": "Every warden wants that cloth. Run it to Tamsin, on the lookout roof %s" % where, "hint": "Tamsin",
		"say": [["Captain Stitch", "After that... what do we call it? After THAT!"]],
		"nudges": [["Ilo", "Corners. Crowds. Another coat. I know how this goes."], ["Ilo", "There's a ladder up to her. There's always a ladder."]]}


## One thing to press for each square of the cloth.
static func _patches() -> Array:
	var out := []
	for i in BigCloth.ORDER.size():
		var word: String = PATCHES.find_key(BigCloth.ORDER[i])
		for day in 3:
			out.append({"id": "patch_" + word, "days": [day], "at": JOBS.CLOTH_AT[day][0] + BigCloth.spot(i).rotated(Vector3.UP, JOBS.CLOTH_AT[day][1]) + Vector3(0, 1.2, 0), "look": "", "reach": 0.5,
				"text": "Press your coat on the %s square" % word, "stage": "print", "seconds": 0.7, "sound": "slosh", "needs": {"dye": BigCloth.ORDER[i]}, "fits": true})
	return out


## Who comes in for the last act.
static func _helpers() -> Array:
	var out := []
	for day in 3:
		out.append({"id": "tamsin", "model": "folk_a", "name": "Tamsin", "at": ROOFS[day], "face": "big_cloth", "wears": Dye.NONE, "sight": 0.0, "days": [day]})
		out.append({"id": "dobbs", "model": "warden", "name": "Warden Dobbs", "at": DOBBS[day][0], "turns": DOBBS[day][1], "days": [day]})
	return out


## Where each friend is to be found, by day.
static func _friends() -> Array:
	var out := []
	for e: Array in [["greta", "folk_e", "Marguerite", Dye.YELLOW, [Vector3(48.4, 0, 16.8), Vector3(31.6, 0, 30.2), Vector3(26.0, 0, 48.4)]],
			["joss", "folk_b", "Joss", Dye.BLUE, [Vector3(-28.4, 0, -16.6), Vector3(-28.4, 0, -24.0), Vector3(-13.0, 0, -27.0)]],
			["cook", "folk_e", "Cook Bramble", Dye.RED, [Vector3(-26.6, 0, 16.6), Vector3(-33.0, 0, 47.4), Vector3(-48.0, 0, 21.6)]],
			["fern", "folk_d", "Gardener Fern", Dye.GREEN, [Vector3(26.0, 0, -17.4), Vector3(14.8, 0, -27.0), Vector3(48.6, 0, -16.4)]]]:
		for day in 3:
			out.append({"id": e[0], "model": e[1], "name": e[2], "wears": e[3], "at": e[4][day], "face": Vector3(-8, 0, 8), "sight": 0.0, "days": [day]})
	return out


## The square is full before the first word is read: a knot of people from each
## quarter by its own step, and the curious in front of the dome.
static func setup(r: MissionRunner) -> void:
	var at := r.city.marker("big_cloth")
	var cloth := BigCloth.make(r.city, at.origin, at.basis.get_euler().y)
	r.city.add_child(cloth)
	r.flags_node["cloth"] = cloth
	r.crowd.mass.keep_clear = STEPS.map(func(step: String) -> Array: return [r.place(step), 2.2]) \
			+ (r.def.parties[0].path as Array).map(func(p: Vector3) -> Array: return [p, 1.6])
	r.crowd.gather(MIDDLE, 27.0, PEOPLE, QUARTERS.values())
	r.crowd.part_for_player = true
	for step: String in STEPS:
		_gather(r, r.place(step) * Vector3(1, 0, 1), 9.0, 13, [QUARTERS[step.trim_prefix("step_")]] if step != "mordant_end" else [], true)


## All that this job asks of the crowd: `count` people of these quarters (none:
## any) round a place, already there or walking up, looking at it. Gives back who.
static func _gather(r: MissionRunner, centre: Vector3, radius: float, count: int, quarters: Array, there: bool) -> Array[Npc]:
	var dyes := quarters.map(func(q: int) -> int: return Quarter.dye(q))
	var folk := r.crowd.people.filter(func(n: Npc) -> bool: return n is Townsfolk and n.position.y < 1.0 and (dyes.is_empty() or n.wears in dyes) and not (there and n.has_meta(&"placed")))
	if not there:
		folk.sort_custom(func(a: Npc, b: Npc) -> bool: return a.position.distance_squared_to(centre) < b.position.distance_squared_to(centre))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + Game.day_index + roundi(centre.x)
	var out: Array[Npc] = []
	var taken := PackedVector3Array()
	for k in count * 5:
		if out.size() >= count or folk.is_empty():
			break
		var p := centre + Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU) * rng.randf_range(4.2 if there else 2.4, radius)
		if r.city.occupied(p, 0.7) or not r.crowd.refill.is_free(p) or Array(taken).any(func(q: Vector3) -> bool: return q.distance_to(p) < 0.9) or Vector2(p.x + 8.0, p.z - 8.0).length() < 12.5:
			continue
		var n: Npc = folk.pop_front()
		taken.append(p)
		out.append(n)
		n.clear_script()
		if there:
			n.set_meta(&"placed", true)
			n.place(p)
			r.cast.face(n, centre, true)
		else:
			n.goto(p)
		n.face(centre).hold_script()
	return out


static func captain_away(r: MissionRunner) -> bool:
	return _looks_away(r, "captain", r.place("step_yellow"))


static func entered(r: MissionRunner, id: String) -> void:
	var i := r.stage_index(id)
	if i >= r.stage_index("first"):
		_friends_come(r)
	_dress_cloth(r, i)
	match id:
		"first":
			r.zones.clear()
			r.zones.append(MissionZone.new(FRONT.duplicate(true)))
			Audio.finale_reset()
			Audio.music("finale")
		"rest":
			r.crowd.raise_hunt(r.cast.person("captain"), r.player.coat.dye)
			_heard(r, "yellow")
			for side: String in SWAPS: # what was read before stays read, also after loading
				if r.got.has("read_" + side):
					r.crowd.mass.recolour(QUARTERS[side], SWAPS[side])
			var shut: String = r.flags.get("shut", SHUT[Game.day_index])
			if r.flags.get("gave_up", false):
				_heard_all(r) # he gave up already
			else:
				_shut(r, shut)
			r.speak([["Mordant", "Stop that coat! Any coat! That one!"]])
		"rag":
			_heard_all(r)
		"chase":
			r.crowd.immune_until = r.crowd.now + 4.0 # a start is a start
			r.crowd.raise_hunt(r.crowd.nearest_warden(r.player.global_position), r.player.coat.dye)
		"climb", "tie":
			r.zones.clear()
			var d: Array = DOBBS[Game.day_index]
			r.zones.append(MissionZone.new({"id": "paint", "guard": "dobbs", "boxes": [d[2]], "pass": [], "warn": d[3], "patience": 11.0}))
		"end":
			r.zones.clear()
			r.crowd.hunt.give_up()
			Game.suspicion.reset()
			r.crowd.immune_until = INF
			for w in r.crowd.wardens:
				if w.look != null:
					w.look.helmet_off()
			var m := r.cast.person("mordant")
			m.look.mood(&"worried")
			m.place(r.place("mordant_end") + Vector3(0.6, 0, -2.2))
			r.cast.face(m, "mordant_end", true)
			r.speak([["Captain Stitch", "Hats off, lads. It's a warm day."], ["Mordant", "Arrest them! Arrest... which ones?"]])


## What the big cloth looks like at this point of the job, also after loading.
static func _dress_cloth(r: MissionRunner, i: int) -> void:
	var cloth: BigCloth = r.flags_node["cloth"]
	for word: String in PATCHES:
		if r.got.has("patch_" + word):
			cloth.colour(PATCHES[word])
	if i > r.stage_index("rag"):
		cloth.take_down()
	for n in 2:
		if r.got.has(["tie_west", "tie_east"][n]):
			_hang(r, n)


static func _hang(r: MissionRunner, half: int) -> void:
	(r.flags_node["cloth"] as BigCloth).hang(Vector3(-14.4, 18.3, 17.7), Vector3(-1.6, 18.3, 17.7), half)


static func _unread(r: MissionRunner) -> Array:
	return ["red", "blue", "green"].filter(func(q: String) -> bool: return not r.got.has("read_" + q))


## The captain has given up: no side is shut.
static func _heard_all(r: MissionRunner) -> void:
	r.zones.clear()
	_captain_turns(r, [["mordant_end", 60.0]])


static func up_there(r: MissionRunner) -> bool:
	return r.player.global_position.y > 8.0


static func dobbs_away(r: MissionRunner) -> bool:
	return _looks_away(r, "dobbs", (DOBBS[Game.day_index][2] as Array)[0])


static func _looks_away(r: MissionRunner, id: String, at: Vector3) -> bool:
	var n := r.cast.person(id)
	var to := (at - n.position) * Vector3(1, 0, 1)
	return n.gaze.is_finite() and to.normalized().dot(((n.gaze - n.position) * Vector3(1, 0, 1)).normalized()) < 0.3


## Nobody interrupts a letter, not even a warden: whoever has begun may finish.
static func tick(r: MissionRunner, _dt: float) -> void:
	if r.stage().get("id", "") == "print" and r.player.global_position.distance_to(r.place("big_cloth")) < CROWDED:
		_say_whats_left(r)
		r.crowd.immune_until = maxf(r.crowd.immune_until, r.crowd.now + 0.3) # so many people round Oda's cloth that nobody sees in
	if r._holding != null and r._holding.id.begins_with("read_"):
		r.crowd.immune_until = maxf(r.crowd.immune_until, r.crowd.now + 0.3)


## In front of the cloth in a coat it has already, or none: what is still white?
static func _say_whats_left(r: MissionRunner) -> void:
	var left := PATCHES.keys().filter(func(w: String) -> bool: return not r.got.has("patch_" + w))
	var near: bool = r.player.global_position.distance_to(r.place("big_cloth")) < 5.0
	if not near or left.any(func(w: String) -> bool: return PATCHES[w] == r.player.coat.dye):
		return
	if r.time - float(r.flags.get("told_left", -99.0)) > 12.0 and not r.talking():
		r.flags["told_left"] = r.time
		r.signs.say("Still white: %s" % ", ".join(left), "info", 4.0)


## A letter was read: its side opens. The captain shuts another, until there is
## only the one he stands on.
static func used(r: MissionRunner, id: String) -> void:
	if id.begins_with("patch_"):
		(r.flags_node["cloth"] as BigCloth).colour(PATCHES[id.trim_prefix("patch_")])
		if PATCHES.keys().all(func(w: String) -> bool: return not r.got.has("patch_" + w) or id == "patch_" + w):
			r.speak([["Oda", "Lovely. Mind it now, it'll drip till supper."]])
	elif id.begins_with("tie_"):
		_hang(r, int(id == "tie_east"))
		if r.got.has("tie_west") or r.got.has("tie_east"): # both ends: the whole square changes its mind
			for q: int in QUARTERS.values():
				r.crowd.mass.recolour(q, (BigCloth.ORDER as Array)[(q * 2 + 3) % 6])
	elif id == "double":
		_off_she_goes(r)
	if r.stage().id != "rest" or not id.begins_with("read_"):
		return
	var side := id.trim_prefix("read_")
	_heard(r, side)
	var left := _unread(r).filter(func(q: String) -> bool: return q != side)
	if left == [r.flags.get("shut", "")]:
		r.flags["gave_up"] = true
		_heard_all(r)
		r.speak([["Captain Stitch", "Oh, go on, then. My mum's from the harbour, you know."]])
	elif side == r.flags.get("shut", "") and not left.is_empty():
		_shut(r, left[0])


## Tamsin runs off as Ilo, with everybody after her.
static func _off_she_goes(r: MissionRunner) -> void:
	r.crowd.hunt.give_up()
	Game.suspicion.reset()
	r.crowd.net.forget_all()
	r.crowd.immune_until = r.crowd.now + HEAD_START
	var t := r.cast.person("tamsin")
	if t.look != null and t.look.actor != null:
		t.look.actor.call(&"set_dye", Dye.NONE, maxi(r.player.coat.dye, 0), 0.6)
	r.signs.say("They run after Tamsin", "gold", 3.0)


## The captain goes and stands by a step. He looks away now and then, and he
## can't tell one face in a crowd from another.
static func _shut(r: MissionRunner, side: String) -> void:
	r.flags["shut"] = side
	r.zones.clear()
	if r.got.has("read_" + side):
		return
	var at := r.place("step_" + side) * Vector3(1, 0, 1)
	var away := (at - Vector3(-8, 0, 8)).normalized()
	r.zones.append(MissionZone.new({"id": "side", "guard": "captain", "boxes": [[at + Vector3(0, 1.6, 0), Vector3(5.0, 3.4, 5.0)]], "pass": [{"blend": true}], "warn": "No standing about on your own! This side is shut!", "patience": 3.0}))
	_captain_turns(r, [[at + away * 20.0, 9.0], [at, 7.0]])
	var n := r.cast.person("captain")
	n.clear_script()
	n.goto(at + away * 3.4, 3.2).hold_script()
	r.speak([["Captain Stitch", "Shut the %s side! Nobody reads on the %s side!" % [PLACES[side], PLACES[side]]]])


## On a copy: the definition itself is there for the next day too.
static func _captain_turns(r: MissionRunner, turns: Array) -> void:
	r.cast.info["captain"] = (r.cast.info["captain"] as Dictionary).merged({"turns": turns}, true)
	r.cast._turn["captain"] = [0, 0.0]


## Whoever was asked walks to their own quarter's step, or is there already.
static func _friends_come(r: MissionRunner) -> void:
	for id: String in FRIENDS:
		var n := r.cast.person(id)
		if not r.got.has(id) or n.has_meta(&"came"):
			continue
		n.set_meta(&"came", true)
		n.clear_script()
		if n.position.distance_to(r.player.global_position) > 25.0:
			n.place(FRIENDS[id][1])
			r.cast.face(n, FRIENDS[id][0], true)
		else:
			n.goto(FRIENDS[id][1], 2.2).face(r.place(FRIENDS[id][0]))
		n.hold_script()


## A quarter has heard its own letter: people come out and stand together, the
## longer if one of them was asked by name.
static func _heard(r: MissionRunner, side: String) -> void:
	Events.mission_event.emit(&"letter_delivered", {"quarter": QUARTERS[side]})
	r.crowd.mass.recolour(QUARTERS[side], SWAPS[side]) # the square changes coats, too, from Ilo outward
	var friend := FRIENDS.keys().any(func(id: String) -> bool: return FRIENDS[id][0] == "step_" + side and r.got.has(id))
	r.crowd.immune_until = r.crowd.now + CLOSES + (LONGER if friend else 0.0)
	r.signs.say("Friends hold the crowd together" if friend else "The crowd closes behind you", "gold", 3.0)
	var who := _gather(r, r.place("step_" + side) * Vector3(1, 0, 1), 4.6, 12, [], false)
	for i in who.size(): # coats are swapped: nobody keeps to a colour he was given
		var other: int = [Dye.RED, Dye.YELLOW, Dye.BLUE, Dye.GREEN, Dye.ORANGE, Dye.PURPLE][(i * 5 + side.length()) % 6]
		if who[i].look != null and who[i].look.actor != null:
			who[i].look.actor.call(&"set_dye", maxi(who[i].wears, 0), other, 1.0)
		who[i].wears = other
