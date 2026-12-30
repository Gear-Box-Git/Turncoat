extends RefCounted
## 9. The sealed letter on the judges' round table, in the order of the six
## panels: read the city, fit in behind a judge, turn red for the kitchens, mix
## purple, walk in and bow. Then it rains: one person may hear the letter first, and helps
## in a way of their own, and every dry doorway is a choice.

const P := Dye.PURPLE
const O := Dye.ORANGE
const R := Dye.RED
const WAX := [["Ilo", "Wax, one stick, blank. It smells of onions. So do I, now."]]
const DRY := {"court": Vector3(-9.0, 0, 32.3), "corner": Vector3(26.3, 0, 23.0), "garden": Vector3(32.5, 0, -3.3), "street": Vector3(58.0, 0, -3.3), "south": Vector3(33.0, 0, 46.7), "far": Vector3(46.7, 0, 24.2)}
const FAT := 45.0 ## seconds the cook's goose fat keeps rain off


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
			_judge(0, "Judge Harrow", [0], 10.0, 11.0), _judge(1, "Judge Pell", [0], 10.0, 11.0), _judge(2, "Judge Dozer", [0], 10.0, 11.0),
			_judge(0, "Judge Harrow", [1], 8.0, 17.0), _judge(1, "Judge Pell", [1], 8.0, 17.0), _judge(2, "Judge Dozer", [1], 8.0, 17.0),
			_judge(0, "Judge Harrow", [2], 11.0, 9.0), _judge(2, "Judge Dozer", [2], 1.0, 90.0),
			{"id": "damp_a", "model": "warden", "name": "Damp Warden", "at": Vector3(26.3, 0, 23.0), "face": Vector3(18, 0, 23), "days": [0], "sight": 12.0},
			{"id": "damp_b", "model": "warden", "name": "Damp Warden", "at": Vector3(58.0, 0, -3.3), "face": Vector3(58, 0, 6), "days": [0], "sight": 12.0},
			{"id": "damp_a", "model": "warden", "name": "Damp Warden", "at": Vector3(-9.0, 0, 32.3), "face": Vector3(-9, 0, 24), "days": [1], "sight": 12.0},
			{"id": "damp_b", "model": "warden", "name": "Damp Warden", "at": Vector3(46.7, 0, 24.2), "face": Vector3(54, 0, 24), "days": [1], "sight": 12.0},
			{"id": "damp_a", "model": "warden", "name": "Damp Warden", "at": Vector3(32.5, 0, -3.3), "face": Vector3(32, 0, 6), "days": [2], "sight": 12.0},
			{"id": "damp_b", "model": "warden", "name": "Damp Warden", "at": Vector3(33.0, 0, 46.7), "face": Vector3(33, 0, 54), "days": [2], "sight": 12.0},
			{"id": "oda", "model": "oda", "name": "Oda", "at": Vector3(70.0, 0, 38.0), "face": Vector3(60, 0, 41), "wears": Dye.NONE, "sight": 0.0},
			{"id": "moss", "model": "folk_c", "name": "Moss", "at": Vector3(6.6, 0, -26.4), "face": Vector3(0, 0, -20), "wears": Dye.GREEN},
			{"id": "cook", "model": "folk_e", "name": "Cook Bramble", "at": Vector3(-30.0, 0, 17.3), "wears": Dye.RED, "days": [0], "turns": [[Vector3(-33.6, 0, 15), 9.0], [Vector3(-22, 0, 17), 6.0]]},
			{"id": "cook", "model": "folk_e", "name": "Cook Bramble", "at": Vector3(-65.2, 0, 12.6), "wears": Dye.RED, "days": [1], "turns": [[Vector3(-64, 0, 7), 9.0], [Vector3(-68, 0, 20), 6.0]]},
			{"id": "cook", "model": "folk_e", "name": "Cook Bramble", "at": Vector3(-38.4, 0, 18.2), "wears": Dye.RED, "days": [2], "turns": [[Vector3(-42, 0, 16), 9.0], [Vector3(-33, 0, 17), 6.0]]},
		],
		"parties": [
			_late(0, [Vector3(-48.0, 0, 50.0), Vector3(-33.0, 0, 50.0), Vector3(-33.0, 0, 31.5), Vector3(-24.0, 0, 30.0), Vector3(-24.0, 0, 24.0), Vector3(-11.4, 0, 22.8)]),
			_late(1, [Vector3(-16.0, 0, 51.4), Vector3(-1.8, 0, 51.0), Vector3(-1.8, 0, 27.6), Vector3(-8.0, 0, 25.4), Vector3(-11.4, 0, 22.8)]),
			_late(2, [Vector3(-48.6, 0, 28.8), Vector3(-48.0, 0, 20.0), Vector3(-45.6, 0, 17.4), Vector3(-37.0, 0, 16.8), Vector3(-26.0, 0, 16.4), Vector3(-24.0, 0, 24.0), Vector3(-11.4, 0, 22.8)]),
		],
		"zones": [
			{"id": "door", "guard": "doorman", "boxes": [[Vector3(-8, 1.6, 18.4), Vector3(3.0, 3.4, 4.0)]], "pass": [{"dye": P, "walk": true}],
				"warn": "Purple only, and slowly.", "patience": 1.6},
			{"id": "table", "guard": "judge0", "boxes": [[Vector3(-8, 11.2, 8), Vector3(10.0, 3.6, 10.0)]], "pass": [{"dye": P, "bow": true}],
				"warn": "One bows, in here.", "patience": 5.0},
			_pantry(0, Vector3(-33.4, 1.5, 16.0), Vector3(4.8, 3.2, 4.2)), _pantry(1, Vector3(-64.0, 1.5, 8.0), Vector3(4.2, 3.2, 7.0)), _pantry(2, Vector3(-42.0, 1.5, 17.0), Vector3(6.0, 3.2, 4.2)),
		],
		"things": [
			{"id": "wax", "at": Vector3(-34.6, 0.1, 15.0), "look": "basket_cloth", "text": "Take a stick of blank wax", "stage": "wax", "days": [0], "stand": Vector3(-34.4, 0, 16.0), "lines": WAX},
			{"id": "wax", "at": Vector3(-65.0, 0.1, 6.2), "look": "basket_cloth", "text": "Take a stick of blank wax", "stage": "wax", "days": [1], "stand": Vector3(-64.0, 0, 6.0), "lines": WAX},
			{"id": "wax", "at": Vector3(-43.6, 0.1, 16.0), "look": "basket_cloth", "text": "Take a stick of blank wax", "stage": "wax", "days": [2], "stand": Vector3(-43.4, 0, 17.0), "lines": WAX},
			{"id": "seal", "at": "purple_letter", "look": "letter", "scale": 1.5, "text": "Swap the sealed letter", "stand": "letter_side", "from": "seal",
				"lines": [["Ilo", "One real letter out, one shopping list in. Sealed and everything."]]},
			{"id": "cook", "on": "cook", "text": "Ask about lunch", "moment": true, "found": "Kitchen talk",
				"lines": [["Cook Bramble", "Turnips. Again. We asked the gardens for seed once. Never heard back."], ["Ilo", "What if they did answer?"], ["Cook Bramble", "Then I owe somebody an apology and a soup."]]},
			{"id": "portrait", "at": Vector3(-13.2, 11.0, 4.6), "look": "", "reach": 1.0, "text": "Look at the portrait", "moment": true, "found": "A good likeness",
				"lines": [["Ilo", "Mordant, by Mordant. He gave himself a chin."]]},
			{"id": "view", "at": Vector3(-10.0, 10.6, 41.0), "look": "", "reach": 1.4, "text": "Look at the dome", "moment": true, "found": "The view of the dome",
				"lines": [["Ilo", "It's only a big bowl, upside down."]]},
			_dry("court", [0, 2], [["Behind the door", "Is that rain, or are you crying?"], ["Ilo", "Rain."], ["Behind the door", "Good. Stay till it's one or the other."]]),
			_dry("corner", [1, 2], [["Behind the door", "There's a towel on the nail."], ["Ilo", "It's yellow."], ["Behind the door", "It's a towel."]]),
			_dry("garden", [0, 1], [["Behind the door", "You're standing on my seedlings."], ["Ilo", "Sorry. Lovely seedlings."], ["Behind the door", "They're for the courts. If anybody ever asks."]]),
			_dry("street", [0, 2], [["Behind the door", "We're shut."], ["Ilo", "I'm only standing."], ["Behind the door", "Then we're open."]]),
			_dry("south", [0, 1], [["Behind the door", "Which colour are you?"], ["Ilo", "Ask me when I'm dry."], ["Behind the door", "Ha! There's soup if you want some."]]),
			_dry("far", [1, 2], [["Behind the door", "Two of you?"], ["Ilo", "One. And a puddle."], ["Behind the door", "Bring the puddle. The geraniums would love it."]]),
			{"id": "tell_usher", "on": "doorman", "text": "Show him the letter", "stage": "told", "needs": {"dye": P}, "refuse": [["Usher Glove", "I only hear purple. It's in my contract."]],
				"lines": [["Usher Glove", "\"Seed for spring, for nothing.\" I bowed that letter in myself. Nobody told me."], ["Ilo", "I'm dripping on your stairs."], ["Usher Glove", "Drips? I see no drips. Go on, before I do."]]},
			{"id": "tell_cook", "on": "cook", "text": "Show the letter", "stage": "told",
				"lines": [["Cook Bramble", "They DID answer? Seven years of turnips, and they answered!"], ["Ilo", "You owe somebody a soup."], ["Cook Bramble", "Come here, you're running. Goose fat. Now nothing will stick to you, rain included."]]},
			{"id": "tell_moss", "on": "moss", "text": "Show the letter", "stage": "told",
				"lines": [["Moss", "That's my hand! I wrote that! I thought it went into the soup."], ["Ilo", "It went under glass."], ["Moss", "Stand still. A good squeeze and a twist, and the colour holds. Gardeners know wet."]]},
			{"id": "home", "on": "oda", "text": "Give Oda the last letter", "from": "home"},
		],
		"sights": [
			{"id": "usher", "at": Vector3(-5.2, 0, 21.0), "note": "An usher in purple gloves", "say": [["Ilo", "He looks at the coat, then at how fast it's going. Then he bows, and they bow back."]]},
			{"id": "ladder", "at": Vector3(3.6, 0, 8.0), "note": "A ladder, and paint drying", "say": [["Ilo", "Somebody is painting up there. Or was, until lunch."]]},
			{"id": "porch", "at": "dry_court", "note": "A deep doorway, dry as a biscuit", "days": [0, 2], "say": [["Ilo", "That cloud has plans. It's worth knowing who has a porch."]]},
			{"id": "frame", "at": Vector3(-13.6, 0, 21.8), "note": "A gold frame, too wide for the door", "days": [1], "say": [["Ilo", "A portrait. That size takes a whole afternoon to admire."]]},
		],
		"stages": [
			{"id": "look", "type": "scout", "title": "The Purple Room", "text": "Look the Red Dome over from the roofs round the square.", "at": [Vector3(-30.0, 9.6, 23.0), Vector3(-14.7, 9.6, 33.9)], "sights": ["usher", "ladder", "porch", "frame"], "need": 3, "hint": "A view of the dome",
				"nudges": [["Ilo", "It's round. Every side of it has a roof looking at it."], ["Ilo", "Stand still, look down. Who goes in, and how?"]]},
			{"id": "bow", "type": "tail", "party": "late", "near": 5.0, "far": 30.0, "turn": "Hm? If that's the soup, I'm late already.", "title": "How it's done", "text": "Follow the late judge to the dome, without being noticed, and see how a judge walks in", "hint": "A judge, late",
				"say": [["Ilo", "There's one now. Late, and not running. Judges never run."]],
				"nudges": [["Ilo", "Not so near that he hears me. Not so far that I lose him."], ["Ilo", "In a red street a red coat is nobody. Walking, like everybody else."]]},
			_wax(0, "in the lane by the square, behind a wet sheet", [["Ilo", "Stop. Nose to the knee. Count two. Up. I can do that."], ["Ilo", "A seal wants wax, though. The dome's own, from the kitchens."]]),
			_wax(1, "behind the great court, where the banquet is cooking", [["Ilo", "Stop. Nose to the knee. Count two. Up. I can do that."], ["Ilo", "A seal wants wax. Portrait day: they're cooking for sixty, out behind the great court."]]),
			_wax(2, "in the lane by the long street, where the lamps are lit", [["Ilo", "Stop. Nose to the knee. Count two. Up. I can do that."], ["Ilo", "A seal wants wax. The night kitchen is off the long street. Follow the onions."]]),
			{"id": "seal", "type": "swap", "main": true, "thing": "seal", "title": "Under seal", "text": "Swap the sealed letter on the round table", "hint": "The round table",
				"nudges": [["Ilo", "What sort of cloth would a judge be made of?"], ["Oda", "Two sheets, one coat, and don't dawdle between them."], {"mix": P}],
				"say": [["Ilo", "Judges at the front, a ladder at the side, and nobody at all who expects me."]],
				"done": [{"weather": "rain", "seconds": 7.0, "wind": 0.7}, {"music": "rain_escape"}, {"say": [["Judge Dozer", "Hm? Is it raining?"], ["Ilo", "Oh no."]]}]},
			_told(0, "in the kitchen lane by the square"), _told(1, "behind the great court"), _told(2, "in the lane by the long street"),
			{"id": "dry", "type": "gather", "of": ["dry_court", "dry_corner", "dry_garden", "dry_south", "dry_street", "dry_far"], "need": 2, "title": "Rain", "text": "Go from doorway to doorway before the rain takes the colour.", "hint": "A dry doorway",
				"nudges": [["Ilo", "Under a porch nothing drips. Not even me."], ["Ilo", "South past the courts, straight to the market, or north by the gardens. Some are taken."]]},
			{"id": "home", "type": "deliver", "thing": "home", "title": "The long way home", "text": "Bring the last letter to Oda, in the dry under the market house roof", "hint": "Oda", "say": [["Ilo", "Oda will be where the roof is, and the soup."]],
				"done": [{"event": "letter_delivered", "data": {"quarter": Quarter.GREEN}}]},
		],
		"routes": [
			{"id": "purple", "name": "In purple, with a bow", "plain": false, "hint": "In the judges' colour, at a walk, and with a bow", "gate": [{"at": "dome_door", "r": 3.0}, {"dye": P}],
				"bot": {"bow": [{"to": Vector3(-10.0, 9.6, 36.2), "by": "roof"}, {"dye": R}], "wax": [{"dye": R, "left": 40.0}, {"use": "wax", "pace": "walk"}],
					"seal": [{"dye": P, "left": 60.0}, {"to": Vector3(-8.0, 0, 21.5)}, {"to": "letter_side", "pace": "walk"}, {"bow": true}, {"use": "*", "pace": "walk"}]}},
			{"id": "balcony", "name": "Over the balcony", "plain": true, "hint": "A ladder on the east side, and judges who admire a portrait", "gate": [{"at": "dome_ladder_top", "r": 3.0}],
				"bot": {"bow": [{"to": Vector3(-10.0, 9.6, 36.2), "by": "roof"}, {"dye": R}], "wax": [{"dye": R, "left": 40.0}, {"use": "wax", "pace": "walk"}],
					"seal": [{"to": "dome_ladder"}, {"to": "dome_ladder_top"}, {"until": "backs_turned", "limit": 150.0}, {"use": "*"}], "told": [{"use": "tell_moss"}], "dry": [{"use": "dry_south", "days": [0, 1]}, {"use": "dry_far", "days": [1, 2]}, {"use": "dry_corner", "days": [2]}]}},
			{"id": "loud", "name": "At a run, in orange", "plain": false, "hint": "Through the front door, before anybody has finished gasping", "gate": [{"at": "dome_door", "r": 3.0}, {"dye": O}],
				"bot": {"bow": [{"to": Vector3(-10.0, 9.6, 36.2), "by": "roof"}, {"dye": R}], "wax": [{"dye": R, "left": 40.0}, {"use": "wax", "pace": "walk"}],
					"seal": [{"dye": O, "left": 60.0}, {"to": Vector3(-8.0, 0, 21.5), "pace": "sprint"}, {"use": "*", "pace": "sprint"}], "told": [{"dye": R}, {"use": "tell_cook", "pace": "walk"}], "dry": [{"use": "dry_garden", "days": [0, 1]}, {"use": "dry_street", "days": [0, 2]}, {"use": "dry_corner", "days": [2]}]}},
		],
		"exit": Vector3(-26, 0, 2), "letter": Quarter.GREEN, "tool": "", "reward": "",
	}


## Looks at the letter for a while, then at the portrait for a while.
static func _judge(i: int, who: String, days: Array, letter: float, portrait: float) -> Dictionary:
	return {"id": "judge%d" % i, "model": "judge", "name": who, "at": "purple_guest_%d" % i, "wears": P, "mood": ["stern", "pleased", "drowsy"][i], "days": days, "sight": 9.0,
		"turns": [["purple_letter", letter], [Vector3(-20, 9.6, [3, 0, 4][i]), portrait]]}


static func _late(day: int, path: Array) -> Dictionary:
	return {"id": "late", "name": "Judge Linden", "model": "judge", "count": 1, "wears": P, "load": false, "held": true, "once": true, "pace": 1.5, "days": [day], "path": path}


static func _pantry(day: int, at: Vector3, size: Vector3) -> Dictionary:
	return {"id": "pantry", "guard": "cook", "days": [day], "boxes": [[at, size]], "pass": [{"dye": R}], "warn": "Kitchen's for the courts, love. You're not from the courts.", "patience": 3.5}


static func _told(day: int, where: String) -> Dictionary:
	return {"id": "told", "days": [day], "type": "gather", "of": ["tell_usher", "tell_cook", "tell_moss"], "need": 1, "title": "Read it to somebody", "text": "One person should hear it now: the usher at the door, Cook Bramble %s, or Moss at the garden gate." % where, "hint": "Somebody to tell",
		"say": [["Ilo", "\"Seed for spring, for nothing.\" Somebody ought to hear that before it gets wet."], ["Ilo", "One asked, one answered, and one held the door."]],
		"nudges": [["Ilo", "The usher only hears purple, and I'm losing mine. The others aren't so particular."], ["Ilo", "Each of them knows something about rain. One keeps stairs, one keeps fat, one keeps plants."]]}


static func _wax(day: int, where: String, say: Array) -> Dictionary:
	return {"id": "wax", "days": [day], "type": "take", "thing": "wax", "title": "Blank wax", "text": "Fetch a stick of blank wax from the dome's kitchen: %s" % where, "hint": "The kitchen", "say": say,
		"nudges": [["Ilo", "Cooks know their own. I should look like supper is my business."], ["Ilo", "There's a sheet hung across the way in. How tidy of them."]]}


## A doorway with a porch. On the days it isn't there, a warden has got there first.
static func _dry(id: String, days: Array, lines: Array) -> Dictionary:
	return {"id": "dry_" + id, "at": DRY[id] + Vector3(0, 1.2, 0), "look": "", "reach": 0.9, "text": "Stand in the dry", "stage": "dry", "seconds": 2.5, "stand": DRY[id], "days": days, "lines": lines}


## Everybody at the table has just turned to the portrait.
static func backs_turned(r: MissionRunner) -> bool:
	var n := r.cast.person("judge0")
	return n.gaze.is_finite() and n.gaze.distance_to(r.place("purple_letter")) > 4.0 and float(r.cast._turn["judge0"][1]) > 7.5


static func entered(r: MissionRunner, id: String) -> void:
	if id == "seal":
		Audio.music("purple_room")
	elif id in ["told", "dry", "home"]:
		Audio.music("rain_escape")
		for w in r.crowd.wardens: # rain runs down their helmets
			w.sight_range = 14.0


## The trail stops at a dry doorstep, and what is left of the dye settles.
static func used(r: MissionRunner, id: String) -> void:
	match id:
		"tell_usher":
			r.flags["trail"] = true # he will not look at his stairs
			r.signs.say("Nobody will ask about the drips", "gold", 3.5)
		"tell_cook":
			r.player.coat.wax_left = maxf(r.player.coat.wax_left, FAT)
			r.signs.say("The rain runs off you for a while", "gold", 3.5)
		"tell_moss":
			if r.player.coat.dye != Dye.NONE:
				r.player.coat.dye_left = CoatState.DYE_TIME
			r.signs.say("The colour is as good as new", "gold", 3.5)
	if not id.begins_with("dry_"):
		return
	r.player.coat.dye_left = minf(CoatState.DYE_TIME, r.player.coat.dye_left + (30.0 if r.player.coat.dye != Dye.NONE else 0.0))
	if Game.suspicion.level >= Suspicion.Level.WANTED and not r._anyone_looking():
		r.crowd.hunt.give_up()
		r.signs.say("The trail stops at the doorstep", "gold", 3.0)


static func in_the_dry(r: MissionRunner) -> bool:
	var p := r.player.global_position
	return r.city.indoors(p + Vector3.UP * 0.5) or DRY.values().any(func(q: Vector3) -> bool: return p.y < 2.0 and Vector2(p.x - q.x, p.z - q.z).length() < 1.3)


static func tick(r: MissionRunner, dt: float) -> void:
	var c := r.player.coat
	if Game.raining and c.dye != Dye.NONE and c.wax_left <= 0.0 and in_the_dry(r): # no rain in here: what it took is given back
		c.dye_left += dt * float(CoatState.DRAIN[r.player.pace()]) * c.drain_scale * (CoatState.RAIN_DRAIN - 1.0)
	if r.stage().get("id", "") == "home" and r.player.global_position.distance_to(r.cast.person("oda").position) < 9.0:
		r.crowd.immune_until = maxf(r.crowd.immune_until, r.crowd.now + 0.5) # wet people in a queue for soup are all one colour
	var out := (r.player.global_position - Vector3(-8, 0, 8)) * Vector3(1, 0, 1)
	if r.stage().get("id", "") == "dry" and not r.flags.has("trail") and out.length() > 14.0:
		r.flags["trail"] = true
		r.speak([["Usher Glove", "There are drips on my stairs. Whose drips are these?"]])
		r.crowd.raise_hunt(r.cast.person("doorman"), c.dye)
		r.crowd.immune_until = r.crowd.now + 4.0
