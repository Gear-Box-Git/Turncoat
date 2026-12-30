extends RefCounted
## 4. Captain Vane's mail hangs up the far ship's mast. The wind comes in gusts
## that push whoever is in the air; it can be heard a second before.

const B := Dye.BLUE
const Y := Dye.YELLOW
const EVERY := 14.0
const WARN := 1.4
const LASTS := 2.4
const PUSH := [2.2, 3.0, 3.8] ## metres per second squared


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
			{"id": "trader", "model": "folk_e", "name": "Trader Imre", "at": Vector3(-78.6, -0.4, -49.0), "face": Vector3(-70, 0, -48), "wears": Y},
			{"id": "moss", "model": "folk_c", "name": "Moss", "at": Vector3(6.6, 0, -26.4), "face": Vector3(0, 0, -20), "wears": Dye.GREEN},
			{"id": "keeper", "model": "folk_b", "name": "Lamp keeper", "at": Vector3(-59.4, 0, -84.6), "face": Vector3(-66, 0, -80), "wears": B},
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
			{"id": "bottle", "at": Vector3(-88.0, 0.25, -47.0), "look": "jug", "text": "Pick up the bottle", "moment": true, "found": "Letter scrap",
				"lines": [["Ilo", "A message in a bottle. \"Please send more bottles.\""]]},
			{"id": "view", "at": Vector3(-62.9, 17.2, -88.9), "look": "", "reach": 1.4, "text": "Look out from the lighthouse", "moment": true, "found": "The view from the light",
				"lines": [["Ilo", "From up here the walls between the quarters are about as thick as a thread."]]},
			{"id": "moss", "on": "moss", "text": "Give Moss the pilots' letter", "from": "letter"},
		],
		"stages": [
			{"id": "look", "type": "reach", "title": "High wind", "text": "Find a roof with a view of the far ship", "at": [Vector3(-52.0, 9.6, -71.0), Vector3(-37.0, 6.4, -70.0)], "r": 5.0, "hint": "A view of Vane's ship", "dy": 3.4},
			{"id": "mail", "type": "take", "main": true, "thing": "mail", "title": "Vane's mail", "text": "Take the mailbag from the mast of the far ship", "hint": "The mailbag",
				"say": [["Ilo", "Up the net, or over from the crane. Listen for the wind."]]},
			{"id": "away", "type": "escape", "title": "Dry land", "text": "Get off the ships and out of sight", "at": Vector3(-30.0, 0, -47.5), "r": 6.0, "hint": "The rope street"},
			{"id": "letter", "type": "deliver", "thing": "moss", "title": "Free passage", "text": "Bring the pilots' letter to Moss at the garden gate", "hint": "Moss",
				"done": [{"event": "letter_delivered", "data": {"quarter": Quarter.BLUE}}]},
		],
		"routes": [
			{"id": "gangplank", "name": "Up the gangplank", "plain": false, "hint": "Blue is crew", "gate": [{"at": "vane_gang", "r": 4.0}, {"dye": B}],
				"bot": {"mail": [{"dye": B, "left": 60.0}, {"to": Vector3(-70.0, 0.05, -74.0)}, {"to": "vane_gang"}, {"use": "*"}]}},
			{"id": "masts", "name": "Through the rigging", "plain": true, "hint": "A spar runs from the north crane to the mast", "gate": [{"at": Vector3(-72.3, 9.2, -61.4), "r": 2.4}],
				"bot": {"mail": [{"to": "mail_spar", "by": "roof"}, {"until": "calm_air", "limit": 40.0}, {"use": "*", "by": "roof"}]}},
			{"id": "traders", "name": "With the traders", "plain": false, "hint": "Yellow or green, with a basket, over the near ship", "gate": [{"at": "trader_deck", "r": 3.5}, {"used": "goods"}],
				"bot": {"mail": [{"dye": Y, "left": 60.0}, {"use": "goods"}, {"to": "vane_deck"}, {"use": "*"}]}},
		],
		"letter": Quarter.BLUE, "tool": "hook", "reward": "Line hook: catch lines from further off, and ride them faster",
	}


## Seconds until the next gust begins; negative while it blows.
static func until_gust(r: MissionRunner) -> float:
	var t := fposmod(r.time, EVERY)
	return EVERY - LASTS - t if t < EVERY - LASTS else -(t - (EVERY - LASTS))


static func calm_air(r: MissionRunner) -> bool:
	return until_gust(r) > 7.0


static func tick(r: MissionRunner, dt: float) -> void:
	if r.player.global_position.x > -46.0:
		return # only out by the water
	var left := until_gust(r)
	if left < WARN and left + dt >= WARN:
		Events.mission_event.emit(&"sound", {"name": "sheet_wind", "pos": r.player.global_position + Vector3(-6, 3, 0)})
		if r.player.global_position.y > 3.0 or not r.player.is_on_floor():
			Events.callout.emit(r.player, "Gust coming", "info", 1.6)
	if left < 0.0 and r.player.state in [&"air", &"swing"]:
		r.player.velocity += Vector3(1.0, 0.0, 0.35).normalized() * float(PUSH[Game.day_index]) * dt
