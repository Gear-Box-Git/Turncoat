extends RefCounted
## 4. Captain Vane's mail hangs up the far ship's mast. The wind comes in gusts
## that push whoever is in the air; it can be heard a second before. A storm flag
## keeps the ships in; then the bag splits, and three letters sit on masts, beams
## and ridges, elsewhere each day. The last of them flies once more. And whoever
## hoists a storm has to help to tie it down: two ropes of three, between gusts.

const B := Dye.BLUE
const Y := Dye.YELLOW
const EVERY := 14.0
const WARN := 1.4
const LASTS := 2.4
const PUSH := [2.2, 3.0, 3.8] ## metres per second squared
const FLAG := Vector3(-62.9, 16.0, -88.9)
const SHY := 6.5 ## metres at which the last letter takes off
const FLIGHT := 2.6 ## seconds
const THERE := [Vector3(-45.0, 7.5, -9.0), Vector3(-36.0, 6.7, -35.6), Vector3(-20.0, 7.5, -46.0)] ## where it comes down
const LINES := [
	[["Ilo", "\"Dear gardens: bring the seedlings. There is room between the herring.\""]],
	[["Ilo", "\"No charge.\" Signed by every pilot in the harbour. One of them signed twice."]],
	[["Ilo", "\"P.S. Mind the step.\" Seven years late, and still good advice."]],
]


static func data() -> Dictionary:
	return {
		"id": "high_wind", "title": "High wind", "quarter": Quarter.BLUE,
		"blurb": "Captain Vane was paid to lose a mailbag. Vane never threw it away, only hung it where nobody would climb.",
		"start": "home_blue", "start_at": [Vector3(-37.0, 6.45, -38.5), Vector3(-37.0, 6.45, -70.0)], # beside the wet blue sheet
		"brief": [["Oda", "Vane's ship is the far one. The mailbag is up the mast."], ["Ilo", "In this wind?"],
			["Oda", "Nobody else will be up there, then."]],
		"closing": [["Moss", "Free passage, all of us, in the dry year. Signed by every pilot."], ["Ilo", "They thought you were too proud to answer."],
			["Moss", "We thought they were too proud to ask."], ["Oda", "Here, Ilo. A hook. For lines that are nearly close enough."]],
		"days": [
			{"name": "Fresh breeze", "wet": [B, Y], "weather": "Clear", "wind": 0.6, "wardens": 8, "patrols": "The bosun keeps the plank"},
			{"name": "Half a gale", "wet": [Y, B, Dye.RED], "weather": "Overcast", "wind": 0.85, "wardens": 10, "patrols": "Vane's mate walks the pier"},
			{"name": "Storm lamps", "wet": [B, Y], "weather": "Dusk", "wind": 1.0, "wardens": 12, "patrols": "Everyone holds on to a hat"},
		],
		"people": [
			{"id": "bosun", "model": "folk_d", "name": "Bosun Tarr", "at": Vector3(-74.2, 0.05, -75.0), "wears": B, "days": [0, 2], "turns": [[Vector3(-66, 0, -74), 10.0], ["vane_deck", 6.0]]},
			{"id": "bosun", "model": "folk_d", "name": "Bosun Tarr", "at": Vector3(-79.6, -0.4, -71.4), "wears": B, "days": [1], "turns": [[Vector3(-72, 0, -74), 9.0], [Vector3(-79.4, 0, -60), 6.0]]},
			{"id": "trader", "model": "folk_f", "name": "Trader Imre", "at": Vector3(-78.6, -0.4, -49.0), "wears": Y, "turns": [["trader_deck", 6.0], [Vector3(-70, 0, -48), 7.0]]},
			{"id": "moss", "model": "folk_c", "name": "Moss", "at": Vector3(6.6, 0, -26.4), "face": Vector3(0, 0, -20), "wears": Dye.GREEN},
			{"id": "joss", "model": "folk_b", "name": "Joss", "at": Vector3(-30.2, 0, -8.6), "face": "blue_start", "wears": B},
			{"id": "keeper", "model": "folk_b", "name": "Lamp keeper", "at": Vector3(-59.4, 0, -84.6), "face": Vector3(-66, 0, -80), "wears": B},
			{"id": "vane", "model": "folk_a", "name": "Captain Vane", "at": Vector3(-83.0, 0.05, -73.6), "face": Vector3(-78, 6, -70), "wears": B, "days": [0]},
			{"id": "vane", "model": "folk_a", "name": "Captain Vane", "at": Vector3(-82.0, 0.25, -91.0), "face": Vector3(-78, 6, -70), "wears": B, "days": [1]},
			{"id": "vane", "model": "folk_a", "name": "Captain Vane", "at": Vector3(-86.6, 0.05, -47.4), "face": Vector3(-78, 6, -70), "wears": B, "days": [2]},
		],
		"zones": [
			{"id": "deck", "guard": "bosun", "boxes": [[Vector3(-78.5, 1.4, -70.4), Vector3(13.5, 4.2, 6.2)], [Vector3(-76.0, 1.4, -74.6), Vector3(9.0, 3.4, 2.4)]],
				"pass": [{"dye": B}, {"dye": Y, "carry": "basket"}, {"dye": Dye.GREEN, "carry": "basket"}],
				"warn": "Crew or cargo? You don't look like either.", "patience": 3.0},
			{"id": "trade", "guard": "trader", "boxes": [[Vector3(-80.5, 1.2, -51.2), Vector3(13.0, 3.6, 5.0)]], "pass": [{"dye": Y}, {"dye": Dye.GREEN}, {"dye": B}],
				"warn": "Buying, selling or trespassing?", "patience": 3.5},
		],
		"things": [
			{"id": "mail", "at": "vane_mail", "look": "sack", "scale": 0.6, "text": "Take the captain's mail", "stand": "vane_nest", "from": "mail", "reach": 0.7,
				"lines": [["Ilo", "Got it. Do not look down. I looked down."]]},
			{"id": "goods", "at": Vector3(-79.0, -0.1, -52.6), "look": "basket_cloth", "text": "Pick up a trader's basket", "carry": "basket", "again": true},
			{"id": "keeper", "on": "keeper", "text": "Hold the ladder a moment", "moment": true, "found": "A good turn",
				"lines": [["Lamp keeper", "The light is for everyone, you know. It hasn't got a colour."], ["Ilo", "Does Mordant know that?"], ["Lamp keeper", "I haven't troubled him with it."]]},
			{"id": "bottle", "at": Vector3(-61.4, 0.0, -82.6), "look": "fish_crate", "scale": 0.6, "text": "Look under the herring", "moment": true, "found": "Letter scrap",
				"lines": [["Ilo", "A letter, under the herring. \"Please send more herring.\""]]},
			{"id": "view", "at": Vector3(-86.6, 1.2, -91.0), "look": "", "reach": 1.4, "text": "Look back from the end of the mole", "moment": true, "found": "The town from outside",
				"lines": [["Ilo", "From out here the walls between the quarters are about as thick as a thread."]]},
			{"id": "flag", "at": FLAG + Vector3(0, 1.2, 0), "look": "", "reach": 1.4, "text": "Hoist the storm flag", "stage": "flag",
				"lines": [["Ilo", "There. Officially a storm."], ["Ilo", "...I only meant it as a suggestion, wind."]]},
			_loose("a", 0, Vector3(-64.8, 9.9, -47.08)), _loose("b", 0, Vector3(-64.6, 7.6, -32.6)), _loose("c", 0, Vector3(-37.0, 7.5, -47.0)),
			_loose("a", 1, Vector3(-66.0, 3.3, -69.0)), _loose("b", 1, Vector3(-61.4, 7.3, -58.3)), _loose("c", 1, Vector3(-37.0, 12.6, -55.6)),
			_loose("a", 2, Vector3(-36.6, 12.6, -86.0)), _loose("b", 2, Vector3(-28.5, 7.5, -70.0)), _loose("c", 2, Vector3(-66.0, 3.3, -28.0)),
			{"id": "vane", "on": "vane", "text": "Talk to Captain Vane", "stage": "vane",
				"lines": [["Captain Vane", "That was my mail you took down."], ["Ilo", "You were paid to lose it."], ["Captain Vane", "I'm a sailor. I don't lose things. I hung it where I'd see it."],
					["Ilo", "For seven years?"], ["Captain Vane", "Every morning. Here, the envelope. Tell the gardens it was never the weather."]]},
			_rope("near", "trader_deck", [["Ilo", "Round twice and under. It looks like a knot. It's behaving like a knot."]]),
			_rope("far", "vane_deck", [["Bosun Tarr", "Who taught you to tie that?"], ["Ilo", "A washing line."], ["Bosun Tarr", "Hm. It'll hold, then."]]),
			_rope("spar", "mail_spar", [["Ilo", "There. Now the crane has a ship again, and the ship has a crane."]]),
			{"id": "tray", "at": Vector3(7.8, 0.1, -25.2), "look": "seedlings", "text": "Pick up the seedlings", "carry": "seedlings", "again": true, "stage": "tray", "lines": [["Ilo", "Forty small beans, all leaning on each other."]]},
			{"id": "joss", "on": "joss", "text": "Hand over the seedlings", "stage": "tray", "needs": {"carry": "seedlings"}, "refuse": [["Joss", "Beans? Where? You've got soil on you, and no beans."]],
				"lines": [["Joss", "Seedlings, from the gardens? I sail past them every week. Nobody ever hands me anything."], ["Ilo", "There's room between the herring. It's in writing."], ["Joss", "Then they'll sit up front, with me."]]},
			{"id": "moss", "on": "moss", "text": "Give Moss the pilots' letter", "from": "letter"},
		],
		"sights": [
			{"id": "bag", "at": "vane_mail", "note": "A mailbag, up the far ship's mast", "say": [["Ilo", "Hung out like washing. Seven years, and nobody has brought it in."]]},
			{"id": "spar", "at": Vector3(-72.2, 9.4, -61.0), "note": "A spar, from the crane to the mast", "say": [["Ilo", "Somebody moored the ship to the crane. Or the crane to the ship."]]},
			{"id": "bosun", "at": Vector3(-74.2, 0.05, -75.0), "note": "A bosun, at the foot of the plank", "say": [["Ilo", "He salutes everything blue. He has just saluted a barrel."]], "days": [0, 2]},
			{"id": "bosun", "at": Vector3(-79.6, 0.4, -71.4), "note": "A bosun, up on deck today", "say": [["Ilo", "He's gone aboard to be sick in private. The plank is nobody's."]], "days": [1]},
			{"id": "traders", "at": Vector3(-79.0, 0.4, -50.6), "note": "Traders, waved across with baskets", "say": [["Ilo", "One ship to the next, over a plank. Nobody asks a basket where it's from."]]},
		],
		"stages": [
			{"id": "look", "type": "scout", "title": "High wind", "text": "Look the ships over from a roof on the north quay.", "at": [Vector3(-57.0, 9.6, -67.0), Vector3(-54.0, 8.6, -55.0)], "sights": ["bag", "spar", "bosun", "traders"], "need": 3, "hint": "A view of Vane's ship",
				"nudges": [["Ilo", "North along the roofs, then west till it smells of tar."], ["Ilo", "The high flat roof on the quay. Hold on to something and look closer."]]},
			{"id": "flag", "type": "take", "thing": "flag", "title": "Officially a storm", "text": "Hoist the storm flag at the top of the lighthouse, so that no ship casts off", "hint": "The flag",
				"say": [["Ilo", "If Vane's ship sails, the mail sails too."], ["Ilo", "Nobody sails under a storm flag. It's the law, or at least it's manners."]],
				"nudges": [["Ilo", "The lighthouse. The tall one. With the light."], ["Ilo", "Everything tall gets painted once a year. So there has to be a way up the side."]]},
			{"id": "mail", "type": "take", "main": true, "thing": "mail", "title": "Vane's mail", "text": "Take the mailbag from the mast of the far ship", "hint": "The mailbag",
				"say": [["Ilo", "Up the net, or over from the crane. Listen for the wind."]],
				"nudges": [["Ilo", "One plank with a bosun, one crane with a spar, one ship full of baskets."], ["Ilo", "Crew walks on. Cargo walks on. And nobody at all looks at the crane."],
					["Ilo", "Blue, up the plank, up the net. Or a trader's basket. Or the crane, and don't stop."]]},
			_letters(0, "the nest on the middle mast, the crane by the net loft, the beam over the wide street"),
			_letters(1, "the net rail by the north pier, the spar to the north crane, the ridge above the wide street"),
			_letters(2, "the tall ridge at the north end, a beam over the garden road, the net rail by the south pier"),
			_vane(0, "at the end of the north pier, beside the ship"),
			_vane(1, "out on the mole, past the lighthouse"),
			_vane(2, "at the end of the middle pier"),
			{"id": "ropes", "type": "gather", "of": ["rope_near", "rope_far", "rope_spar"], "need": 2, "title": "Somebody asked for a storm", "text": "Make fast two of three ropes, between the gusts: on the traders' ship, on Vane's own deck, or up by the north crane's spar.", "hint": "A loose rope",
				"say": [["Captain Vane", "That flag was you? Well, now there is a storm, and three ropes are off."], ["Ilo", "Three?"], ["Captain Vane", "Two would do. The traders mind what you wear, my bosun minds more, and the spar wants nerve."]],
				"nudges": [["Ilo", "It has to be still when I tie it. The wind takes a breath now and then."], ["Ilo", "Two decks and a spar. Dressed for the harbour, I could walk to both decks."]]},
			{"id": "away", "type": "escape", "title": "Dry land", "text": "Come down to the wide street with nobody looking", "at": Vector3(-30.0, 0, -47.5), "r": 6.0, "hint": "The rope street"},
			{"id": "letter", "type": "deliver", "thing": "moss", "title": "Free passage", "text": "Bring the pilots' letter to Moss at the garden gate", "hint": "Moss",
				"done": [{"event": "letter_delivered", "data": {"quarter": Quarter.BLUE}}]},
			{"id": "tray", "type": "deliver", "thing": "joss", "title": "Room between the herring", "text": "Pick up Moss's seedlings and carry them to Joss, who sails tonight, across the square at the harbour gate. No jumping, and mind whose side you are on", "hint": "Joss",
				"say": [["Moss", "Then somebody had better take them up on it. These have been ready for seven springs."], ["Ilo", "These ones?"], ["Moss", "Their great-great-grandchildren. Don't shake them. Nobody here will shake you."]],
				"nudges": [["Ilo", "The tray is by Moss's feet. If I jump, the beans go back to Moss."], ["Ilo", "Straight over the top of the square. Two quarters, one coat. Which side will mind it less?"]]},
		],
		"routes": [
			{"id": "gangplank", "name": "Up the gangplank", "plain": false, "hint": "Blue is crew", "gate": [{"at": "vane_gang", "r": 4.0}, {"dye": B}],
				"bot": {"tray": [{"dye": B, "left": 60.0}, {"use": "tray"}, {"use": "joss", "pace": "walk", "by": "street"}], "vane": [{"dye": B, "left": 40.0}], "mail": [{"dye": B, "left": 60.0}, {"to": Vector3(-70.0, 0.05, -74.0)}, {"to": "vane_gang"}, {"use": "*"}]}},
			{"id": "masts", "name": "Through the rigging", "plain": true, "hint": "A spar runs from the north crane to the mast", "gate": [{"at": Vector3(-72.3, 9.2, -61.4), "r": 2.4}],
				"bot": {"tray": [{"dye": B, "left": 60.0}, {"use": "tray"}, {"use": "joss", "pace": "walk", "by": "street"}], "vane": [{"dye": B, "left": 40.0}], "mail": [{"to": "mail_spar", "by": "roof"}, {"until": "calm_air", "limit": 40.0}, {"use": "*", "by": "roof"}]}},
			{"id": "traders", "name": "With the traders", "plain": false, "hint": "Yellow or green, with a basket, over the near ship", "gate": [{"at": "trader_deck", "r": 3.5}, {"used": "goods"}],
				"bot": {"tray": [{"dye": B, "left": 60.0}, {"use": "tray"}, {"use": "joss", "pace": "walk", "by": "street"}], "vane": [{"dye": B, "left": 40.0}], "mail": [{"dye": Y, "left": 60.0}, {"use": "goods"}, {"to": "vane_deck"}, {"use": "*"}]}},
		],
		"letter": Quarter.BLUE, "tool": "hook", "reward": "Line hook: catch lines from further off, and ride them faster",
	}


## Seconds until the next gust begins; negative while it blows.
static func until_gust(r: MissionRunner) -> float:
	var t := fposmod(r.time, EVERY)
	return EVERY - LASTS - t if t < EVERY - LASTS else -(t - (EVERY - LASTS))


static func calm_air(r: MissionRunner) -> bool:
	return until_gust(r) > 7.0


static func _loose(which: String, day: int, at: Vector3) -> Dictionary:
	return {"id": "loose_" + which, "days": [day], "at": at, "stand": at - Vector3(0, 0.3, 0), "look": "letter", "scale": 1.5, "reach": 0.7, "text": "Catch the letter", "stage": "loose", "lines": LINES["abc".find(which)]}


static func _rope(which: String, at: String, lines: Array) -> Dictionary:
	return {"id": "rope_" + which, "at": at, "stand": at, "look": "", "reach": 1.3, "text": "Make the rope fast", "sound": "rope_creak", "stage": "ropes", "seconds": 2.0, "lines": lines}


static func _letters(day: int, where: String) -> Dictionary:
	return {"id": "loose", "days": [day], "type": "gather", "of": ["loose_a", "loose_b", "loose_c"], "title": "Special delivery", "text": "The bag has split. Catch the letters: %s." % where, "hint": "A letter",
		"say": [["Ilo", "It's lighter than it was. Why is it lighter than it was?"], ["Ilo", "Oh, no. There goes the mail."]],
		"nudges": [["Ilo", "Paper lands where laundry lands. Up."], ["Ilo", "Spars, beams, ridges. If a gull would sit there, look there."], ["Ilo", "Up from the nearest roof, and out along the wood. Between two gusts."]]}


static func _vane(day: int, where: String) -> Dictionary:
	return {"id": "vane", "days": [day], "type": "deliver", "thing": "vane", "title": "Not lost", "text": "The captain has seen the empty mast. Find Vane: %s" % where, "hint": "Captain Vane",
		"say": [["Ilo", "Three letters, no envelope. And somebody out there is staring at a mast."]],
		"nudges": [["Ilo", "A captain with nothing to look at goes and stands by the water."], ["Ilo", "Nobody has shouted yet. I don't think anybody is going to."]]}


static func used(r: MissionRunner, id: String) -> void:
	if id == "flag":
		_fly_flag(r)
	elif id == "mail":
		_blow(r)
	elif id in ["moss", "tray"]: # by the garden gate nobody chases anybody who helps with the beans
		r.crowd.hunt.give_up()
		Game.suspicion.reset()
		r.crowd.immune_until = r.crowd.now + 12.0


## Now it does blow.
static func _blow(r: MissionRunner) -> void:
	r.city.weather.change(r.city.weather.look, 6.0, 1.0)


static func entered(r: MissionRunner, _id: String) -> void:
	if r.index > r.stage_index("flag") and not r.flags_node.has("flag"):
		_fly_flag(r)
	if r.index > r.stage_index("mail") and r.city.weather.wind < 1.0:
		_blow(r)


static func _fly_flag(r: MissionRunner) -> void:
	var cloth := KitNode.bar(1.0, Color(0.12, 0.13, 0.17))
	r.city.add_child(cloth)
	cloth.global_position = FLAG + Vector3(0.95, 7.2, 0.3)
	cloth.scale = Vector3(1.7, 1.1, 0.05)
	r.flags_node["flag"] = cloth


## The last letter waits until somebody is nearly there, and then goes.
static func _shy(r: MissionRunner, dt: float) -> void:
	if r.stage().get("id", "") != "loose" or r.gathered() != r.need() - 1:
		return
	var left := (r.stage().of as Array).filter(func(id: String) -> bool: return not r.got.has(id))
	var t := r.thing(left[0])
	if not r.flags_node.has("from"):
		if t.global_position.distance_to(r.player.global_position) > SHY:
			return
		r.flags_node["from"] = t.global_position
		r.flags_node["air"] = 0.0
		t.enabled = false
		t.data = t.data.merged({"stand": THERE[Game.day_index] - Vector3(0, 0.3, 0)}, true)
		Events.mission_event.emit(&"sound", {"name": "sheet_wind", "pos": t.global_position})
		r.speak([["Ilo", "No. No, no. Stay."], ["Ilo", ["It's off towards the square, over the last lane before the gate.", "Back over the wide street, on to a flat roof. Of course.", "East. It has gone east, over the street to the gardens."][Game.day_index]]])
		Events.objective_changed.emit(r.stage().title, "Catch the last letter: %s" % ["the beam over the lane by the harbour gate", "the flat roof south of the wide street", "the far beam over the wide street, towards the gardens"][Game.day_index])
	if t.enabled:
		return
	r.flags_node.air += dt
	var k := minf(r.flags_node.air / FLIGHT, 1.0)
	t.global_position = (r.flags_node["from"] as Vector3).lerp(THERE[Game.day_index], k) + Vector3.UP * sin(k * PI) * 7.0
	t.rotation.y = k * 9.0
	t.enabled = k >= 1.0
	if t.enabled:
		t.settle()
		r.nudge.moved()


static func tick(r: MissionRunner, dt: float) -> void:
	_shy(r, dt)
	if r.stage().get("id", "") == "ropes" and r._holding != null and until_gust(r) <= 0.0:
		r._hold = 2.0 # nobody ties a knot in that
	if r.player.global_position.x > -46.0:
		return # only out by the water
	var left := until_gust(r)
	if left < WARN and left + dt >= WARN:
		Events.mission_event.emit(&"sound", {"name": "gust", "pos": r.player.global_position + Vector3(-6, 3, 0)})
		if r.player.global_position.y > 3.0 or not r.player.is_on_floor():
			r.signs.say("Gust coming", "danger", 1.4)
	if left < 0.0 and r.player.state in [&"air", &"swing"]:
		r.player.velocity += Vector3(1.0, 0.0, 0.35).normalized() * float(PUSH[Game.day_index]) * dt
