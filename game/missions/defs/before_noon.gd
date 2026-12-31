extends RefCounted
## 2. A forged notice to swap on the board by the well before the bell rings.
## Paper, paste and something that will pass for a seal come first, in no hurry:
## the finer the seal, the longer the crier waits; the bell starts with the swap. Late
## is not lost: then the crier has the notice in his hand. What he reads out
## afterwards sends the whole market after a goose, who is somewhere else each day:
## there are three baskets, and any two of three people know enough to rule out two.

const Y := Dye.YELLOW
const GOOSE := [["Ilo", "There is a goose in this basket. A grey one."], ["Ilo", "Bernard?"], ["Ilo", "Oh dear. Up you come. Don't tell anybody I made you up."]]
const NIB := [["Scribe Nib", "Blank? People generally want something on it."], ["Ilo", "I'll do that part myself."], ["Scribe Nib", "Hm. That's how it starts."]]
const PASTE := [["Ilo", "Flour, water, and a little of yesterday's bun. That will hold."]]
const HONK := 7.0
const BASKETS := [Vector3(72.6, 0.0, 38.0), Vector3(68.4, 0.0, 25.8), Vector3(33.4, 0.0, 85.0)] ## Bernard is in the one whose turn it is
const NO_GOOSE := [[["Ilo", "Onions. They aren't even grey."]], [["Ilo", "Somebody's lunch. Sorry, somebody."]], [["Ilo", "A cat. She says no."]]]
const PERCH := [Vector3(63.0, 8.6, 41.0), Vector3(36.0, 7.6, 41.0), Vector3(36.0, 8.1, 59.0)]
const SEALS := {"seal_button": 0.0, "seal_pear": 60.0, "seal_roof": 150.0} ## seconds more before the bell
## what the bot does in the parts that are the same by every way
const ERRANDS := {"errand": [{"dye": Y}, {"use": "sheet", "pace": "walk"}, {"use": "paste", "pace": "walk", "days": [1, 2]}], "reading": [{"dye": Y}, {"to": Vector3(50.0, 0, 61.0), "pace": "walk"}], "heard": [{"dye": Y}, {"use": "heard_nib", "pace": "walk"}, {"use": "heard_roofer", "by": "roof"}], "goose": [{"dye": Y, "left": 60.0}, {"use": "goose", "pace": "walk"}],
	"fenn": [{"use": "goose", "skip": "has_goose"}, {"use": "fenn", "pace": "walk"}], "away": [{"to": "edge_yellow", "pace": "walk", "end": true}], "letter": [{"use": "joss", "pace": "walk"}]}


static func data() -> Dictionary:
	return {
		"id": "before_noon", "title": "Before noon", "quarter": Quarter.YELLOW, "slips": 2,
		"blurb": "A notice by the well says the harbour calls the market thieves. The crier reads it out at noon. Swap it first.",
		"start": "home_yellow", "start_at": [Vector3(33.6, 6.45, 11.4), Vector3(44.0, 6.45, 68.0)],
		"brief": [["Oda", "At noon the crier reads that out loud. By one, nobody buys fish."], ["Ilo", "And what does ours say?"],
			["Oda", "Lost, one grey goose, answers to Bernard."], ["Ilo", "Have we lost a goose?"], ["Oda", "We have now."]],
		"closing": [["Joss", "Seven years I thought she was still angry."], ["Ilo", "She thought you were."],
			["Joss", "Then who wrote me the other one?"], ["Oda", "That is the question, Ilo. Take this flask. You'll be needing a splash of something."]],
		"days": [
			{"name": "Thursday", "wet": [Y], "weather": "Clear", "wind": 0.35, "wardens": 6, "patrols": "The crier minds the board"},
			{"name": "Friday", "wet": [Y, Dye.RED], "weather": "Overcast", "wind": 0.6, "wardens": 10, "patrols": "A warden stands by the well"},
			{"name": "Market day", "wet": [Y, Dye.BLUE], "weather": "Clear", "wind": 0.2, "wardens": 12, "patrols": "Everybody is here, wardens too"},
		],
		"people": [
			{"id": "crier", "model": "folk_e", "name": "Crier Bottom", "at": "crier_post", "wears": Y, "days": [0],
				"turns": [["notice", 6.0], [Vector3(50, 0, 66), 11.0], [Vector3(60, 0, 60), 6.0]]},
			{"id": "crier", "model": "folk_e", "name": "Crier Bottom", "at": "crier_post", "wears": Y, "days": [1],
				"turns": [["notice", 5.0], [Vector3(40, 0, 60), 7.0], ["notice", 3.0], [Vector3(50, 0, 66), 9.0]]},
			{"id": "crier", "model": "folk_e", "name": "Crier Bottom", "at": Vector3(48.4, 0, 57.0), "wears": Y, "days": [2],
				"turns": [[Vector3(50, 0, 66), 8.0], ["notice", 7.0], [Vector3(42, 0, 64), 7.0]]},
			{"id": "wellwarden", "model": "warden", "name": "Warden", "at": Vector3(53.6, 0, 48.6), "days": [1], "turns": [[Vector3(58, 0, 44), 9.0], ["yellow_well", 6.0]]},
			{"id": "nib", "model": "folk_a", "name": "Scribe Nib", "at": Vector3(29.5, 0, 52.8), "face": Vector3(30, 0, 49), "wears": Y, "days": [0]},
			{"id": "nib", "model": "folk_a", "name": "Scribe Nib", "at": Vector3(47.9, 0, 18.4), "face": Vector3(50, 0, 19), "wears": Y, "days": [1]},
			{"id": "nib", "model": "folk_a", "name": "Scribe Nib", "at": Vector3(75.0, 0, 53.0), "face": Vector3(74, 0, 50), "wears": Y, "days": [2]},
			{"id": "greta", "model": "folk_e", "name": "Marguerite", "at": Vector3(46.4, 0, 40.9), "face": Vector3(49, 0, 38), "wears": Y},
			_roofer(0), _roofer(1), _roofer(2),
			{"id": "joss", "model": "folk_b", "name": "Joss", "at": Vector3(-30.2, 0, -8.6), "face": "blue_start", "wears": Dye.BLUE},
			{"id": "goose_man", "model": "folk_c", "name": "Old Fenn", "at": Vector3(40.2, 0, 63.4), "face": Vector3(46, 0, 62), "wears": Y},
		],
		"zones": [
			{"id": "board", "guard": "crier", "boxes": [[Vector3(50, 1.6, 54.7), Vector3(5.6, 3.4, 2.6)]], "pass": [{"dye": Y, "walk": true}, {"dye": Y, "blend": true}],
				"warn": "Mind the paper! That's for market folk.", "patience": 2.2},
		],
		"things": [
			{"id": "sheet", "on": "nib", "text": "Ask for a blank sheet", "stage": "errand", "lines": NIB},
			{"id": "paste", "at": Vector3(22.0, 9.6, 60.6), "look": "vat", "scale": 0.45, "text": "Borrow some paste", "stage": "errand", "days": [0], "lines": PASTE},
			{"id": "paste", "at": Vector3(57.4, 6.4, 74.0), "look": "vat", "scale": 0.45, "text": "Borrow some paste", "stage": "errand", "days": [1], "lines": PASTE},
			{"id": "paste", "at": Vector3(85.6, 6.4, 61.4), "look": "vat", "scale": 0.45, "text": "Borrow some paste", "stage": "errand", "days": [2], "lines": PASTE},
			{"id": "seal_button", "at": "yellow_well", "look": "", "reach": 0.7, "text": "Fish out a button for a seal", "stage": "seal", "seconds": 1.0,
				"lines": [["Ilo", "One button, four holes. From far off, that's a crest."]]},
			{"id": "seal_pear", "on": "greta", "text": "Borrow the pear stamp", "stage": "seal",
				"lines": [["Marguerite", "My pear stamp? What for?"], ["Ilo", "Something official."], ["Marguerite", "Well, it's a very official pear."]]},
			_seal(0, Vector3(57.4, 6.4, 74.0)), _seal(1, Vector3(22.0, 9.6, 60.6)), _seal(2, Vector3(57.4, 6.4, 74.0)),
			{"id": "notice", "at": "notice", "look": "notice", "after": "notice", "pin": 0.05, "scale": 1.5, "text": "Swap the notice", "stand": "notice_front", "from": "swap",
				"lines": [["Ilo", "Lost, one goose. There. And what are you, tucked in behind?"], ["Ilo", "\"Dear Joss, I am sorry about the boat...\" This is the real one."]]},
			{"id": "copy", "on": "crier", "text": "Swap the crier's paper", "seconds": 0.8, "from": "never",
				"lines": [["Crier Bottom", "Ah! My glasses were on my head. Thank you, whoever you are."], ["Ilo", "Don't mention it. And this was folded up behind it: \"Dear Joss...\""]]},
			_bernard(0), _bernard(1), _bernard(2),
			_empty(0, 1), _empty(0, 2), _empty(1, 0), _empty(1, 2), _empty(2, 0), _empty(2, 1),
			_heard("greta", 0, [["Marguerite", "Not at the south end. My nephew has been under every step there. Twice."]]),
			_heard("greta", 1, [["Marguerite", "Not in the hall. The porters have turned it over. They found a porter."]]),
			_heard("greta", 2, [["Marguerite", "Not in the hall. I've sold pears in there all day, and nothing bit me."]]),
			_heard("nib", 0, [["Scribe Nib", "Not by the blue washing. I can see it from the corner. It hangs quite still. Would it, with a goose?"]]),
			_heard("nib", 1, [["Scribe Nib", "Not down in the south lane. Three people have been, and I wrote down all three complaints."]]),
			_heard("nib", 2, [["Scribe Nib", "Not by the blue washing. The washerwoman says so. She said other things too. I wrote them down."]]),
			_heard("roofer", 0, [["A roofer", "Heard him, yes. Every honk came twice. Honk, honk. Like in a church."], ["Ilo", "A big roof, then. And nothing under it."]]),
			_heard("roofer", 1, [["A roofer", "Heard him, yes. Honk. Drip, drip. Honk. Drip."], ["Ilo", "Something is drying out next to him."]]),
			_heard("roofer", 2, [["A roofer", "Heard him, yes. Ever so far off. No carts, no porters. Lucky goose."], ["Ilo", "Well away from the hall, then."]]),
			{"id": "fenn", "on": "goose_man", "text": "Hand over Bernard", "from": "fenn", "needs": {"carry": "goose"}, "refuse": [["Old Fenn", "You've got feathers on you. And no goose. That's worse than no feathers."]],
				"lines": [["Old Fenn", "Bernard! Where was he?"], ["Ilo", "Nowhere anybody was looking."], ["Old Fenn", "A lad from the courts helped me search. In red and all. Very thorough under carts."]]},
			{"id": "yard", "on": "goose_man", "text": "Ask about his empty yard", "moment": true, "found": "A good turn",
				"lines": [["Old Fenn", "I had a goose this morning. Grey. About so high. Bites."], ["Ilo", "What's he called?"], ["Old Fenn", "Bernard. Why?"], ["Ilo", "...No reason."]]},
			{"id": "greta", "on": "greta", "text": "Buy a pear", "moment": true, "found": "A pear",
				"lines": [["Marguerite", "No charge. You carried my basket."], ["Ilo", "Did you really call his boat a bathtub?"], ["Marguerite", "I said I was sorry I did!"]]},
			{"id": "wish", "at": "yellow_well", "look": "", "reach": 0.7, "text": "Look down the well", "moment": true, "found": "A blue button",
				"lines": [["Ilo", "Coins, a spoon, and one blue button."], ["Ilo", "Somebody from the harbour made a wish here. Nobody has said a word."]]},
			{"id": "joss", "on": "joss", "text": "Give Joss his sister's letter", "from": "letter"},
		],
		"sights": [
			{"id": "crier", "at": "crier_post", "note": "A crier, minding his board", "days": [0, 1], "say": [["Ilo", "He looks at the board, then at the crowd, then for his glasses. Then again."]]},
			{"id": "crier", "at": Vector3(48.4, 0, 57.0), "note": "A crier, on the other side today", "say": [["Ilo", "He has changed sides, to see what the board looks like from there."]], "days": [2]},
			{"id": "line", "at": Vector3(50, 2.6, 55.5), "note": "Washing, right above the board", "say": [["Ilo", "One line, two poles, and all that yellow over his head. Brave man."]]},
			{"id": "stand", "at": Vector3(54.5, 3.4, 54.9), "note": "A dyers' stand, and a plank up to it", "say": [["Ilo", "Whoever built that never expected anybody to come down it."]]},
			{"id": "readers", "at": Vector3(48.6, 0, 58.6), "note": "People reading, all in one colour", "say": [["Ilo", "Four people, one notice. Nobody minds one more. Not in that colour."]], "days": [0, 2]},
			{"id": "warden", "at": Vector3(53.6, 0, 48.6), "note": "A warden at the well", "say": [["Ilo", "She's guarding the water. From whom? From soup?"]], "days": [1]},
		],
		"stages": [
			{"id": "look", "type": "scout", "title": "Before noon", "text": "Find a roof by the market well and look the notice board over.", "at": [Vector3(36.0, 7.6, 41.0), Vector3(63.0, 8.6, 41.0), Vector3(36.0, 8.1, 59.0)], "sights": ["crier", "line", "stand", "readers", "warden"], "need": 3, "hint": "A view of the well",
				"nudges": [["Ilo", "The well is in the middle of everything. The board is just behind it."], ["Ilo", "The hall has the best seat in the house. On top of the house."]]},
			_errand(0, "a scribe by the west road, and paste cooling on the high roof behind him", [["Ilo", "Paper first. Then something to make it stay."]]),
			_errand(1, "a scribe up the market street, and paste cooling on the flat roof south-east of the well", [["Ilo", "Paper first. The scribe has moved up the street, away from the warden."]]),
			_errand(2, "a scribe by the east road, and paste cooling on the wide flat roof above her", [["Ilo", "Paper first. Everybody has moved east, to make room for everybody."]]),
			_stamp(0, "on the flat roof south-east of here"), _stamp(1, "on the high roof by the west road"), _stamp(2, "on the flat roof south-east of the well"),
			{"id": "swap", "type": "swap", "main": true, "thing": "notice", "title": "The notice", "text": "Swap the forged notice by the well before the bell", "hint": "Notice board",
				"say": [["Ilo", "One board, one crier, one line of washing right above it. Hello, washing."]],
				"nudges": [["Ilo", "He only minds people who don't look like readers. And only when he's looking."], ["Ilo", "He turns round, regularly. Or something could come down between us."],
					["Ilo", "Yellow, at a walk. Or down the plank from the south roof, and cut the line from the stand."]],
				"clock": {"seconds": 150.0, "thing": "copy", "text": "The crier has the notice. Swap the paper in his hand",
					"say": [["Crier Bottom", "Hear ye, hear ye! In a moment. Where are my glasses?"], ["Ilo", "Plan B, then."]]}},
			_reading(0, [["A reader", "Where's the bit about the harbour? There's always a bit about the harbour."], ["Crier Bottom", "There's a smudge. That may be the harbour. No. That's jam."]]),
			_reading(1, [["A reader", "Is the harbour behind it?"], ["Crier Bottom", "Behind a goose? You don't get behind a goose, madam. Not twice."]]),
			_reading(2, [["A reader", "I left my soup for this. Who do we blame?"], ["Crier Bottom", "It doesn't say. It always says. I've turned it over and everything."]]),
			{"id": "heard", "type": "gather", "of": ["heard_greta", "heard_nib", "heard_roofer"], "need": 2, "title": "Who heard him?", "text": "Ask two who may have heard a goose: Scribe Nib at his table, Marguerite, or the roofer up over the square", "hint": "Somebody with ears",
				"say": [["Ilo", "I made him up. I'm almost sure I made him up."], ["Ilo", "So who's honking?"]],
				"nudges": [["Ilo", "Everybody here has looked somewhere. That's worth knowing, even if it's nowhere."], ["Ilo", "From up on a roof you hear the whole market. Even the parts with feathers."]]},
			_goose(),
			{"id": "fenn", "type": "deliver", "thing": "fenn", "title": "Bernard goes home", "text": "Carry Bernard to Old Fenn, south-west of the well. No jumping", "hint": "Old Fenn",
				"nudges": [["Ilo", "If I jump, he goes back to his basket. He's that kind of goose."], ["Ilo", "Fenn stands where he always stands, by the square's south-west corner."]]},
			{"id": "away", "type": "escape", "title": "Away", "text": "Leave the market and cross the square to the harbour", "at": "edge_yellow", "r": 8.0, "hint": "The square", "say": [["Ilo", "One goose down. One letter to go."], ["Ilo", "At the harbour, yellow is a lemon among mackerel. I'll dress for it on the way."]]},
			{"id": "letter", "type": "deliver", "thing": "joss", "title": "Seven years late", "text": "Bring Marguerite's letter to her brother Joss at the harbour gate", "hint": "Joss",
				"done": [{"event": "letter_delivered", "data": {"quarter": Quarter.YELLOW}}]},
		],
		"routes": [
			{"id": "crowd", "name": "Through the crowd", "plain": false, "hint": "In yellow you are one of the readers", "gate": [{"dye": Y}],
				"bot": ERRANDS.merged({"swap": [{"dye": Y}, {"to": Vector3(49.0, 0, 60.0)}, {"use": "*", "pace": "walk"}]})},
			{"id": "over", "name": "Over the lines", "plain": true, "hint": "A plank runs from the south roof to the drying stand", "gate": [{"at": "notice_stand", "r": 1.6, "dy": 0.8}],
				"bot": ERRANDS.merged({"swap": [{"to": "notice_stand", "r": 0.4, "by": "roof"}, {"until": "looks_away", "limit": 60.0}, {"use": "*"}]})},
			{"id": "cut", "name": "Under the washing", "plain": true, "hint": "Cut the line over the board", "gate": [{"cut": "notice", "r": 5.0}],
				"bot": ERRANDS.merged({"swap": [{"cut": "notice_stand", "by": "roof", "skip": "is_cut"}, {"use": "*"}]})},
		],
		"letter": Quarter.YELLOW, "tool": "flask", "reward": "Flask: one splash of a dye you choose at home",
	}


static func _errand(day: int, where: String, say: Array) -> Dictionary:
	return {"id": "errand", "days": [day], "type": "gather", "of": ["sheet", "paste"], "title": "Paper and paste", "text": "Fetch what a notice needs: %s." % where, "hint": "Paper, or paste", "say": say,
		"nudges": [["Ilo", "Scribes sit where people have complaints. Bakers cool things where nobody can reach."], ["Ilo", "Paper down in the street, paste up on the roof. Two errands, any order."]]}


## The far one is the good one.
static func _seal(day: int, at: Vector3) -> Dictionary:
	return {"id": "seal_roof", "days": [day], "at": at, "look": "vat", "scale": 0.35, "text": "Press the baker's crest into some dough", "stage": "seal",
		"lines": [["Ilo", "A lion, a crown and a loaf. That's grander than the real one."]]}


static func _stamp(day: int, where: String) -> Dictionary:
	return {"id": "seal", "days": [day], "type": "gather", "of": ["seal_button", "seal_pear", "seal_roof"], "need": 1, "title": "It needs a seal", "text": "Pick a seal: a button out of the well, Marguerite's pear stamp, or the baker's crest %s. The bell starts after that" % where, "hint": "Something like a seal",
		"say": [["Ilo", "Anything from the Chancellor has a seal on it. Mine has a bun crumb."], ["Ilo", "Quick and shabby, or far and grand. He'd wait for his good hat, for grand."]],
		"nudges": [["Ilo", "Round, and flat, and pressed in hard. It needn't be a crest. It need only be a dent."], ["Ilo", "The finer the seal, the longer he'll fuss before he rings that bell."]]}


## Everybody has a line of their own on the day; the goose is always the goose.
static func _reading(day: int, bit: Array) -> Dictionary:
	return {"id": "reading", "days": [day], "type": "listen", "at": Vector3(49.5, 0, 60.5), "r": 8.5, "dy": 7.2, "title": "Hear ye", "text": "Hear the crier out: among the readers, or from the edge of a roof behind them", "hint": "The reading",
		"say": [["Ilo", "I could go. ...No. I want to hear him say \"goose\"."]],
		"lines": [["Crier Bottom", "Hear ye! From the Chancellor himself! Hats off, it has a seal!"], ["Crier Bottom", "\"Lost. One grey goose. Answers to Bernard.\" ...That's all of it."]] + bit
			+ [["Old Fenn", "Bernard? That's MY Bernard! I only turned round to salt the soup!"], ["A reader", "He'll be on the water. Somebody should ask at the harbour. Nicely."],
				["Crier Bottom", "Can we do that? It doesn't say we can't. Right! GOOSE! Everybody look under something!"]],
		"nudges": [["Ilo", "He won't start while people are staring at me instead of him."], ["Ilo", "Close enough to hear, and dressed like somebody who came to listen."]]}


static func _goose() -> Dictionary:
	return {"id": "goose", "type": "take", "thing": "goose", "among": ["goose", "empty_a", "empty_b"], "title": "Lost, one goose", "text": "Find Bernard before the whole market does. Three baskets: in the covered hall, by the blue washing north of it, and in the lane at the south end", "hint": "A basket",
		"say": [["Ilo", "Three baskets, one goose. Now, who said what?"]],
		"nudges": [["Ilo", "Two people told me something. Cross out what can't be, and go where that leaves me."], ["Ilo", "Stand still. Listen. He isn't a quiet goose."]]}


static func _bernard(day: int) -> Dictionary:
	return {"id": "goose", "at": BASKETS[day], "look": "basket_goose", "scale": 1.2, "text": "Look in the basket", "carry": "goose", "again": true, "from": "goose", "days": [day], "lines": GOOSE}


static func _empty(day: int, i: int) -> Dictionary:
	return {"id": "empty_a" if i == (1 if day == 0 else 0) else "empty_b", "at": BASKETS[i], "look": ["basket_onions", "basket_lunch", "basket_cat"][i], "scale": 1.2, "text": "Look in the basket", "stage": "goose", "stays": true, "days": [day], "lines": NO_GOOSE[i]}


static func _roofer(day: int) -> Dictionary:
	return {"id": "roofer", "model": "folk_d", "name": "A roofer", "at": PERCH[day] + Vector3(1.0, 0, 0.0), "face": Vector3(50, 6, 52), "wears": Dye.NONE, "sight": 0.0, "days": [day]}


static func _heard(who: String, day: int, lines: Array) -> Dictionary:
	return {"id": "heard_" + who, "on": who, "text": "Ask about the honking", "stage": "heard", "stays": true, "days": [day], "lines": lines}


static func tick(r: MissionRunner, dt: float) -> void:
	var id: String = r.stage().get("id", "")
	if id == "swap" and not r.late:
		_before_the_bell(r)
	if not id in ["goose", "fenn"]:
		return
	var g := r.thing("goose")
	var held := r.player.carrying == &"goose"
	g.look.visible = not held
	r.flags.honk = float(r.flags.get("honk", 3.0)) - dt
	if r.flags.honk > 0.0 or r.talking() or g.global_position.distance_to(r.player.global_position) > 45.0 and not held:
		return
	r.flags.honk = HONK * (2.0 if held else 1.0)
	Events.mission_event.emit(&"sound", {"name": "goose_honk", "pos": r.player.global_position if held else g.global_position})
	if held:
		r.signs.say("Honk", "info", 1.2)
		Game.suspicion.notice = minf(0.6, Game.suspicion.notice + 0.12)
	elif g.global_position.distance_to(r.player.global_position) < 11.0: # further off it is only a sound: no peeking
		Events.callout.emit(g, "Honk", "info", 1.6)


## How late it is, for those without a watch.
static func _before_the_bell(r: MissionRunner) -> void:
	var gone: float = r._stage_t / (float(r.stage().clock.seconds) * Game.tune("reaction"))
	for e: Array in [["half", 0.5, ["Crier Bottom", "Ten minutes, everybody! Or five! I'm not the bell!"]], ["soon", 0.82, ["Crier Bottom", "Ahem. Ahem! Has anybody seen my glasses?"]]]:
		if gone > e[1] and not r.flags.has(e[0]):
			r.flags[e[0]] = true
			r.speak([e[2]])


## Old Fenn has a yard to talk about until the market has a goose to look for.
static func entered(r: MissionRunner, id: String) -> void:
	if id == "swap":
		r._stage_t = -float(r.flags.get("wait", 0.0))
	if r.index >= r.stage_index("reading"):
		r.thing("yard").enabled = false
	else:
		r.thing("fenn").enabled = false


static func used(r: MissionRunner, id: String) -> void:
	if SEALS.has(id):
		r.flags["wait"] = SEALS[id]
		r.signs.say({"seal_button": "A button. The crier won't wait long", "seal_pear": "A pear. The crier will comb his hair first", "seal_roof": "A crest! The crier will send for his good hat"}[id], "gold", 3.5)


static func has_goose(r: MissionRunner) -> bool:
	return r.player.carrying == &"goose"


## The crier has just turned his back on the board.
static func looks_away(r: MissionRunner) -> bool:
	var n := r.cast.person("crier")
	var to := (r.place("notice") - n.position) * Vector3(1, 0, 1)
	return n.gaze.is_finite() and to.normalized().dot(((n.gaze - n.position) * Vector3(1, 0, 1)).normalized()) < -0.2


static func is_cut(r: MissionRunner) -> bool:
	return not r.city.cloths().any(func(c: Cloth) -> bool: return not c.gone and c.centre().distance_to(Vector3(50, 3, 55.5)) < 3.0)


## The bell: he takes the paper down and goes looking for his glasses.
static func rang(r: MissionRunner) -> void:
	var n := r.cast.person("crier")
	n.goto("yellow_well").wait(6.0).goto("crier_post").wait(8.0)
	n.look.carry(false)
