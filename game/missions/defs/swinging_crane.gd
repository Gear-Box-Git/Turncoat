extends RefCounted
## 3. The manifest is nailed in a crate, and the crate is on a crane that will
## not stop. It hangs at the loft roof, over the water by the arm, and low at
## the quay, always in that order and back. Three dockers know why; each of the
## two that Ilo asks makes one of those stops longer. Then the manifest's marks
## have to be found on three real crates, which stand elsewhere each day. A clerk
## takes the receipts for them somewhere, and he is worth following. Last,
## the crate needs a chalk mark, and it no longer stops where it was robbed: one of
## the other two stops it is.

const B := Dye.BLUE
const LOFT := Vector3(-59.3, 6.25, -26.0)
const TIP := Vector3(-74.1, 8.2, -33.0)
const QUAY := Vector3(-62.2, 0.75, -41.6)
const STAY := [6.0, 5.0, 4.5] ## seconds at each stop, by day
const LINGER := 3.5 ## seconds a docker can win
const FAVOUR := {"sal": [0], "pim": [1, 3], "kees": [2]} ## the stops each has a say in

const PERCHES := [Vector3(-57.0, 10.3, -38.0), Vector3(-54.0, 8.6, -53.0), Vector3(-57.0, 7.1, -59.0)]
const INSIDE := {
	"a": [["Ilo", "Paper. A whole crate of it, with a little anchor in every sheet."]],
	"b": [["Ilo", "Ink. \"Garden green, best.\" That's where the good ink went."]],
	"c": [["Ilo", "Wax in four colours. And four seals. He's bought everybody."]],
}


static func data() -> Dictionary:
	return {
		"id": "swinging_crane", "title": "The swinging crane", "quarter": Quarter.BLUE,
		"blurb": "The forged letters come in by sea. The shipping manifest says for whom. It is nailed inside a crate that hasn't stood still all week.",
		"start": "home_blue", "start_at": [Vector3(-35.0, 6.45, -40.5), Vector3(-51.0, 6.45, -23.0)], # clear of the drying posts
		"brief": [["Oda", "The manifest is in the crate on the big crane."], ["Ilo", "Which crate?"], ["Oda", "The one that's moving."],
			["Ilo", "Of course it is."]],
		"closing": [["Oda", "Two hundred reams of paper, four colours of wax."], ["Ilo", "Four? That's one for each quarter."],
			["Oda", "Read who signed for it."], ["Ilo", "\"M.\" He didn't even try."]],
		"days": [
			{"name": "Low tide", "wet": [B], "weather": "Clear", "wind": 0.35, "wardens": 8, "patrols": "The foreman counts everybody"},
			{"name": "Fog lifting", "wet": [B, Dye.YELLOW], "weather": "Overcast", "wind": 0.6, "wardens": 10, "patrols": "Two men on the quay"},
			{"name": "Evening shift", "wet": [B, Dye.RED], "weather": "Dusk", "wind": 0.5, "wardens": 12, "patrols": "A warden under the crane"},
		],
		"people": [
			{"id": "foreman", "model": "folk_c", "name": "Foreman Hobb", "at": "foreman", "wears": B, "days": [0, 1], "turns": [[Vector3(-62, 0, -40), 9.0], [Vector3(-60, 0, -52), 6.0], [Vector3(-72, 0, -44), 5.0]]},
			{"id": "foreman", "model": "folk_c", "name": "Foreman Hobb", "at": Vector3(-60.4, 0, -37.4), "wears": B, "days": [2], "turns": [[Vector3(-62, 0, -42), 8.0], [Vector3(-64, 0, -30), 7.0]]},
			{"id": "mate", "model": "folk_a", "name": "Docker", "at": Vector3(-63.4, 0, -45.2), "wears": B, "days": [1], "turns": [[Vector3(-62, 0, -41), 7.0], [Vector3(-70, 0, -47), 7.0]]},
			{"id": "under", "model": "warden", "name": "Warden", "at": Vector3(-62.6, 0, -30.6), "days": [2], "turns": [[Vector3(-60, 0, -36), 8.0], [Vector3(-60, 0, -20), 8.0]]},
			{"id": "oda", "model": "oda", "name": "Oda", "at": Vector3(-30.6, 0, -10.6), "face": "blue_start", "wears": Dye.NONE},
			{"id": "wren", "model": "folk_c", "name": "Pilot Wren", "at": Vector3(-61.4, 0, -52.2), "face": Vector3(-72, 0, -52), "wears": B},
			_docker("sal", "folk_b", "Netmaker Sal", 0, Vector3(-60.0, 0, -58.6), Vector3(-64, 0, -58)),
			_docker("sal", "folk_b", "Netmaker Sal", 1, Vector3(-52.0, 6.4, -20.6), Vector3(-56, 6.4, -25)),
			_docker("sal", "folk_b", "Netmaker Sal", 2, Vector3(-45.2, 0, -57.6), Vector3(-44, 0, -52)),
			_docker("pim", "folk_e", "Hoister Pim", 0, Vector3(-73.4, 0.05, -20.6), Vector3(-66, 0, -20)),
			_docker("pim", "folk_e", "Hoister Pim", 1, Vector3(-59.6, 0, -27.0), Vector3(-63, 0, -28)),
			_docker("pim", "folk_e", "Hoister Pim", 2, Vector3(-78.0, 0.05, -47.6), Vector3(-70, 0, -47)),
			_docker("kees", "folk_c", "Old Kees", 0, Vector3(-72.4, 0.05, -47.6), Vector3(-66, 0, -47)),
			_docker("kees", "folk_c", "Old Kees", 1, Vector3(-59.8, 0, -67.6), Vector3(-64, 0, -68)),
			_docker("kees", "folk_c", "Old Kees", 2, Vector3(-59.6, 0, -10.0), Vector3(-63, 0, -11)),
		],
		"parties": [
			_clerk(0, [Vector3(-61.6, 0, -55.2), Vector3(-58.4, 0, -62.8), Vector3(-45.2, 0, -62.8), Vector3(-42.8, 0, -45.6), Vector3(-44.4, 0, -40.4), Vector3(-46.4, 0, -32.4), Vector3(-56.0, 0, -30.8)]),
			_clerk(1, [Vector3(-58.0, 0, -48.4), Vector3(-40.4, 0, -48.4), Vector3(-30.0, 0, -42.8), Vector3(-30.4, 0, -31.2), Vector3(-48.0, 0, -30.8), Vector3(-56.0, 0, -30.8)]),
			_clerk(2, [Vector3(-61.6, 0, -55.2), Vector3(-61.2, 0, -57.2), Vector3(-62.4, 0, -74.8), Vector3(-57.6, 0, -78.0), Vector3(-46.0, 0, -78.0), Vector3(-45.2, 0, -60.4), Vector3(-45.2, 0, -49.2), Vector3(-55.2, 0, -48.8)]),
		],
		"zones": [
			{"id": "quay", "guard": "foreman", "boxes": [[Vector3(-62.4, 1.5, -41.2), Vector3(6.4, 3.4, 5.6)]], "pass": [{"dye": B, "walk": true}],
				"warn": "Blue coats only, friend. And nobody runs under my crane."},
		],
		"things": [
			{"id": "manifest", "at": LOFT + Vector3(0, 0.85, 0), "look": "letter", "scale": 1.6, "text": "Take the manifest", "from": "manifest", "reach": 0.7,
				"lines": [["Ilo", "One manifest. Thank you, crane."]]},
			{"id": "sal", "on": "sal", "text": "Ask about the crane", "stage": "ask", "stays": true,
				"lines": [["Netmaker Sal", "That's Jop, winding. He stops by the loft to wave at my cat."], ["Ilo", "How long does he wave?"], ["Netmaker Sal", "Till she looks up. I'll take her fish away. Give it a while."]]},
			{"id": "pim", "on": "pim", "text": "Ask about the crane", "stage": "ask", "stays": true,
				"lines": [["Hoister Pim", "He stops over the water to eat. Says the soup tastes better with nobody under it."], ["Ilo", "Big bowl?"], ["Hoister Pim", "Bigger, if I send up bread. You look like you'd want him fed."]]},
			{"id": "kees", "on": "kees", "text": "Ask about the crane", "stage": "ask", "stays": true,
				"lines": [["Old Kees", "At the quay he waits for the foreman's whistle."], ["Ilo", "And who has the whistle?"], ["Old Kees", "Nobody's found it yet. Mind my soup, there's something in it."]]},
			{"id": "wren", "on": "wren", "text": "Ask about the weather", "moment": true, "found": "Harbour talk",
				"lines": [["Pilot Wren", "Dry year, we offered the gardens a free crossing. Not one word back."], ["Ilo", "Maybe they never heard."], ["Pilot Wren", "Hm. Maybe nobody told them."]]},
			{"id": "gull", "at": Vector3(-56.4, 10.3, -74.6), "look": "", "reach": 1.4, "text": "Look out to sea", "moment": true, "found": "The view over the ships",
				"lines": [["Ilo", "Three ships, one crane, eleven thousand gulls."], ["Ilo", "You can see all four quarters from here. They look like one town."]]},
			{"id": "net", "at": Vector3(-49.0, 8.2, -58.6), "look": "basket", "text": "Read the label on the basket", "moment": true, "found": "Letter scrap",
				"lines": [["Ilo", "\"Return to sender. Contents: pears. Sender: Marguerite.\" Seven years of pears?"]]},
			_mark("a", 0, Vector3(-74.0, -0.6, -40.8)), _mark("a", 1, Vector3(-87.6, 0.05, -47.0)), _mark("a", 2, Vector3(-86.4, 0.25, -91.2)),
			_mark("b", 0, Vector3(-54.0, 8.6, -88.0)), _mark("b", 1, Vector3(-37.6, 6.4, -71.6)), _mark("b", 2, Vector3(-37.6, 6.4, -9.4)),
			_mark("c", 0, Vector3(-80.6, -0.4, -24.2)), _mark("c", 1, Vector3(-78.9, -0.4, -51.2)), _mark("c", 2, Vector3(-83.0, 0.05, -74.2)),
			{"id": "proof", "on": "wren", "text": "Show Wren the paper", "stage": "proof",
				"lines": [["Pilot Wren", "That's our paper. Harbour paper. I've a drawer full."], ["Ilo", "Somebody has two hundred reams, and writes to your neighbours on it."],
					["Pilot Wren", "Signed as us? ...Then what have they been getting in OUR name?"], ["Ilo", "Fish jokes, mostly. Not good ones."]]},
			{"id": "chalk", "at": LOFT + Vector3(0.45, 0.85, 0), "look": "", "after": "chalk_mark", "scale": 1.6, "text": "Chalk the pilots' mark on the crate", "sound": "scrape", "stage": "fate", "reach": 0.9, "seconds": 0.5,
				"lines": [["Ilo", "One little anchor. Return to sender, and the sender is on the quay with folded arms."]]},
			{"id": "home", "on": "oda", "text": "Give Oda the manifest", "from": "home"},
		],
		"sights": [
			{"id": "loft", "at": LOFT, "note": "The crate, close by the loft roof", "say": [["Ilo", "It leans in at that roof like somebody with gossip."]]},
			{"id": "arm", "at": Vector3(-72.0, 9.4, -33.0), "note": "The crane's arm, out over the water", "say": [["Ilo", "There are boards along the top. For whoever oils it. Or whoever doesn't."]]},
			{"id": "barge", "at": Vector3(-75.8, 1.6, -39.6), "note": "The dyers' barge, washing out", "say": [["Ilo", "Wet every day of the week. Somebody has to keep the sea blue."]]},
			{"id": "foreman", "at": "foreman", "note": "A foreman, counting blue coats", "say": [["Ilo", "He counts coats. Then he counts them again, in case one was a barrel."]], "days": [0]},
			{"id": "foreman", "at": Vector3(-61.6, 0, -44.0), "note": "Two of them on the quay, back to back", "say": [["Ilo", "One counts the coats. The other counts the foreman."]], "days": [1]},
			{"id": "foreman", "at": Vector3(-62.6, 0, -30.6), "note": "A warden, right under the crane", "say": [["Ilo", "Guarding the crate by standing where it would land. That's loyalty."]], "days": [2]},
		],
		"stages": [
			{"id": "look", "type": "scout", "title": "The harbour", "text": "Look the big crane over from a roof near the quay.", "at": PERCHES, "sights": ["loft", "arm", "barge", "foreman"], "need": 3, "hint": "A view of the crane",
				"nudges": [["Ilo", "West. Follow the gulls, they know where lunch is."], ["Ilo", "Any roof along the quay will do. Stand still and look closer."]]},
			_ask(0, "one mends nets on the quay, one is out on each of the two nearest piers"),
			_ask(1, "one has gone up to the loft roof, two are on the quay, north and south"),
			_ask(2, "one keeps to the lane behind the quay, one is out on the middle pier, one by the south end"),
			{"id": "manifest", "type": "take", "main": true, "thing": "manifest", "title": "The swinging crane", "text": "Take the manifest from the crate on the hook", "hint": "The crate",
				"say": [["Ilo", "Loft roof. Out over the water. Down to the quay. And round again."], ["Ilo", "It stops three times. I only need one."]],
				"nudges": [["Ilo", "It always comes back. I could simply be there first."], ["Ilo", "The roof, the arm, the quay. Only one of those has a foreman."],
					["Ilo", "On the loft roof, at the edge, facing the water. It stops within reach."]]},
			_marks(0, "the dyers' barge, the roof beside the lighthouse, the ship nearest the square"),
			_marks(1, "the end of the middle pier, the flat roof behind the high one, the ship by the middle pier"),
			_marks(2, "the end of the mole, the north pier, the flat roof by the harbour gate"),
			{"id": "proof", "type": "deliver", "thing": "proof", "title": "Whose paper?", "text": "Show a sheet of it to Pilot Wren, on the quay north of the middle pier", "hint": "Pilot Wren", "say": [["Ilo", "Fine paper, with a little anchor in it. A pilot would know that anchor."]],
				"nudges": [["Ilo", "Wren will be looking at the water. Wren is always looking at the water."]]},
			_receipt(0, "south along the quay and round by the back lane"), _receipt(1, "off east, down the wide street"), _receipt(2, "south along the quay, and further than you would think"),
			{"id": "fate", "type": "take", "thing": "chalk", "title": "Return to sender", "text": "Chalk Wren's mark on the crate. It no longer stops where you robbed it: pick another of its stops", "hint": "The crate",
				"say": [["Ilo", "Under a flowerpot. He files his receipts under a flowerpot. Now for that crate."], ["Ilo", "Jop has noticed, though. He won't stop there again. So: one of the other two."]],
				"nudges": [["Ilo", "Roof, arm, quay. Take away the one I know. What did the dockers say about the others?"], ["Ilo", "For the quay, the coat they count. For the arm, good shoes. For the roof, a cat's patience."]]},
			{"id": "shake", "type": "shake", "person": "foreman", "shout": "Forty-one coats! There should be forty! That one!", "at": "home_blue", "title": "Forty-one", "text": "The foreman has counted. Lose him, or lose the coat", "hint": "Out of sight",
				"say": [["Ilo", "Oh. He's counting out loud now."]],
				"nudges": [["Ilo", "He's one coat over. It needn't be this one."], ["Ilo", "Off the quay, through something wet, and be somebody else by the next corner."]]},
			{"id": "home", "type": "deliver", "thing": "home", "title": "Paper and wax", "text": "Show Oda the manifest at the harbour gate", "hint": "Oda"},
		],
		"routes": [
			{"id": "dockhand", "name": "As a dockhand", "plain": false, "hint": "In blue, wait for it at the quay", "gate": [{"at": "crane_quay", "r": 3.5}, {"dye": B}],
				"bot": {"ask": [{"dye": B}], "marks": [{"dye": B, "left": 60.0}], "proof": [{"dye": B, "left": 60.0}], "receipt": [{"dye": B, "left": 70.0}, {"tail": "clerk"}], "fate": [{"to": "crane_loft", "by": "roof"}, {"until": "at_loft", "limit": 80.0}, {"use": "*", "stand": "crane_loft"}], "manifest": [{"dye": B}, {"to": "crane_quay", "pace": "walk"}, {"until": "at_quay", "limit": 80.0}, {"use": "*", "stand": "crane_quay", "pace": "walk"}]}},
			{"id": "rigging", "name": "Out along the crane", "plain": true, "hint": "The arm reaches over the water, and so does the crate", "gate": [{"at": "crane_tip", "r": 2.0}],
				"bot": {"ask": [{"dye": B}], "marks": [{"dye": B, "left": 60.0}], "proof": [{"dye": B, "left": 60.0}], "receipt": [{"dye": B, "left": 70.0}, {"tail": "clerk"}], "fate": [{"to": "crane_loft", "by": "roof"}, {"until": "at_loft", "limit": 80.0}, {"use": "*", "stand": "crane_loft"}], "manifest": [{"to": "crane_tip", "by": "roof"}, {"until": "at_tip", "limit": 80.0}, {"use": "*", "stand": "crane_tip"}]}},
			{"id": "loft", "name": "From the net loft", "plain": true, "hint": "It swings right past the loft roof", "gate": [{"at": "crane_loft", "r": 3.2}],
				"bot": {"ask": [{"dye": B}], "marks": [{"dye": B, "left": 60.0}], "proof": [{"dye": B, "left": 60.0}], "receipt": [{"dye": B, "left": 70.0}, {"tail": "clerk"}], "fate": [{"dye": B}, {"to": "crane_quay", "pace": "walk"}, {"until": "at_quay", "limit": 80.0}, {"use": "*", "stand": "crane_quay", "pace": "walk"}], "manifest": [{"to": "crane_loft", "by": "roof"}, {"until": "at_loft", "limit": 80.0}, {"use": "*", "stand": "crane_loft"}]}},
		],
		"letter": -1, "tool": "", "reward": "",
	}


static func _docker(id: String, model: String, who: String, day: int, at: Vector3, face: Vector3) -> Dictionary:
	return {"id": id, "model": model, "name": who, "at": at, "face": face, "wears": B, "days": [day]}


## With the receipts for all that paper, on a way of his own every day.
static func _clerk(day: int, way: Array) -> Dictionary:
	return {"id": "clerk", "days": [day], "model": "folk_f", "name": "Tally clerk", "count": 1, "wears": B, "holds": "file_tray", "held": true, "once": true, "pace": 1.7, "path": way}


static func _receipt(day: int, where: String) -> Dictionary:
	return {"id": "receipt", "days": [day], "type": "tail", "party": "clerk", "near": 6.0, "far": 30.0, "turn": "I've counted my feet. There are too many.", "title": "Received with thanks",
		"text": "See where the tally clerk takes the receipts, without being noticed. He goes %s" % where, "hint": "The tally clerk",
		"say": [["Pilot Wren", "That's the tally clerk, with the receipts for it. I'd like to know who gets them."], ["Pilot Wren", "And when you're back at that crate, put our mark on it. Then it comes to me."]],
		"nudges": [["Ilo", "He counts everything he passes. I'd rather not be a number."], ["Ilo", "In blue I'm part of the harbour. On a roof I'm not even that."]]}


static func _mark(which: String, day: int, at: Vector3) -> Dictionary:
	return {"id": "mark_" + which, "days": [day], "at": at, "look": "crate_m", "scale": 0.8, "yaw": 24.0, "reach": 0.7, "text": "Lift the lid", "stage": "marks", "stays": true, "lines": INSIDE[which]}


static func _ask(day: int, where: String) -> Dictionary:
	return {"id": "ask", "days": [day], "type": "gather", "of": ["sal", "pim", "kees"], "need": 2, "title": "Who winds it?", "text": "Ask the dockers about the crane: %s." % where, "hint": "A docker",
		"say": [["Ilo", "Somebody is up there winding that thing. Somebody down here knows why."]],
		"nudges": [["Ilo", "Two will do. Everybody here has an opinion about everybody else's job."], ["Ilo", "Whoever stands still with a good view of the crane has been told to do something else."]]}


static func _marks(day: int, where: String) -> Dictionary:
	return {"id": "marks", "days": [day], "type": "gather", "of": ["mark_a", "mark_b", "mark_c"], "title": "Marked with an M", "text": "Find the crates on the list: %s." % where, "hint": "A crate",
		"say": [["Ilo", "Three crates, same mark, three different places. As if they'd quarrelled."]],
		"nudges": [["Ilo", "On water, on wood, on tiles. He has spread them like butter."], ["Ilo", "The list says where. It is a very tidy list, for a crook."]]}


## What a docker promised still holds after a rest.
static func entered(r: MissionRunner, id: String) -> void:
	if id == "fate" and r.flags.has("shut"):
		_shut(r, int(r.flags["shut"]))
	for who: String in FAVOUR:
		if r.flags.has("slow_" + who):
			_slow(r, who)


static func used(r: MissionRunner, id: String) -> void:
	if FAVOUR.has(id):
		r.flags["slow_" + id] = true
		_slow(r, id)
		r.signs.say(["The crane will linger at the loft", "The crane will linger over the water", "The crane will linger at the quay"][FAVOUR[id][0]], "gold", 3.5)
	elif id == "manifest":
		var l := _load(r)
		var at := r.thing("manifest").global_position
		var near: Array = [0, 1, 2].map(func(i: int) -> float: return (l.stops[i].at as Vector3).distance_to(at))
		r.flags["shut"] = near.find(near.min())


## Where it was robbed it doesn't stop again.
static func _shut(r: MissionRunner, at: int) -> void:
	for i: int in 4:
		if i == at or i == 3 and at == 1:
			_load(r).stops[i].seconds = 0.0
	r.signs.say(["It still stops over the water and at the quay", "It still stops at the loft and at the quay", "It still stops at the loft and over the water"][at], "info", 3.5)


static func _slow(r: MissionRunner, who: String) -> void:
	for i: int in FAVOUR[who]:
		if _load(r).stops[i].seconds == 0.0:
			continue
		_load(r).stops[i].seconds = STAY[Game.day_index] + LINGER


static func setup(r: MissionRunner) -> void:
	var l := SwingLoad.new()
	var stay: float = STAY[Game.day_index]
	l.setup([{"at": LOFT, "seconds": stay}, {"at": TIP, "seconds": stay}, {"at": QUAY, "seconds": stay}, {"at": TIP, "seconds": stay}], Vector3(-65.2, 12.2, -33.0))
	r.city.add_child(l)
	r.play.add_mover(l)
	r.flags_node["load"] = l
	for id: String in ["manifest", "chalk"]:
		var t := r.thing(id)
		t.reparent(l)
		t.position = Vector3(0.45, SwingLoad.SIZE.y * 0.5 + 0.005, 0) if id == "chalk" else Vector3(0.45, SwingLoad.SIZE.y * 0.5 + 0.005, -0.4) # beside the rope


static func _load(r: MissionRunner) -> SwingLoad:
	return r.flags_node["load"]


static func _waits(r: MissionRunner, stops: Array) -> bool:
	var l := _load(r)
	return l.still and l.stop in stops and l._t < 2.0


static func at_loft(r: MissionRunner) -> bool:
	return _waits(r, [0])


static func at_tip(r: MissionRunner) -> bool:
	return _waits(r, [1, 3])


static func at_quay(r: MissionRunner) -> bool:
	return _waits(r, [2])
