extends RefCounted
## 10. Four letters read aloud in the square. Each brings a quarter out of its
## doors and an instrument into the tune, until nobody is left to do the
## chasing.

const QUARTERS := {"yellow": Quarter.YELLOW, "red": Quarter.RED, "blue": Quarter.BLUE, "green": Quarter.GREEN}
const GATHER := 12
const CLOSES := 16.0 ## seconds in which no warden gets through the people


static func data() -> Dictionary:
	return {
		"id": "everyones_colours", "title": "Everyone's colours", "quarter": Quarter.YELLOW,
		"blurb": "Four letters, one square, one man on a balcony. Read them out loud.",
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
			{"id": "greta", "model": "folk_b", "name": "Marguerite", "at": Vector3(12.0, 0, 16.0), "face": "step_yellow", "wears": Dye.YELLOW},
			{"id": "joss", "model": "folk_d", "name": "Joss", "at": Vector3(13.0, 0, 16.9), "face": "step_yellow", "wears": Dye.BLUE},
			{"id": "oda", "model": "oda", "name": "Oda", "mood": "pleased", "at": Vector3(-3.6, 0, 26.4), "face": "mordant_end", "wears": Dye.NONE},
		],
		"parties": [
			{"id": "walkers", "name": "Local", "count": 4, "wears": Dye.YELLOW, "wait": 12.0, "path": [Vector3(26.0, 0, 37.4), Vector3(25.6, 0, 30.6), Vector3(18.0, 0, 26.0), Vector3(10.0, 0, 22.6), Vector3(4.4, 0, 21.0)]},
		],
		"zones": [
			{"id": "front", "guard": "captain", "boxes": [[Vector3(3.6, 1.6, 19.6), Vector3(6.4, 3.4, 6.0)]], "pass": [{"party": "walkers"}, {"blend": true}],
				"warn": "Nobody stands on the Chancellor's step today!", "patience": 3.0},
		],
		"things": [
			{"id": "read_yellow", "at": "step_yellow", "look": "", "reach": 1.0, "text": "Read Marguerite's letter", "from": "first", "seconds": 2.6, "stand": "step_yellow",
				"lines": [["Ilo", "\"Dear Joss. I am sorry about the boat. I never wrote the other one. Your sister.\""], ["Joss", "That's my sister!"]]},
			{"id": "read_balcony", "at": "read_balcony", "look": "", "reach": 1.0, "text": "Read Marguerite's letter from up here", "from": "first", "seconds": 2.6, "stand": "read_balcony",
				"lines": [["Ilo", "\"Dear Joss. I am sorry about the boat. I never wrote the other one. Your sister.\""], ["Mordant", "Who let that coat onto my balcony?"]]},
			{"id": "read_red", "at": "step_red", "look": "", "reach": 1.0, "text": "Read the clerks' letter", "stage": "red", "seconds": 2.2, "stand": "step_red",
				"lines": [["Ilo", "\"We, the clerks of the courts, will not sort our neighbours. Nineteen names.\""], ["Justice Corvin", "Twenty. Give me that pen."]]},
			{"id": "read_blue", "at": "step_blue", "look": "", "reach": 1.0, "text": "Read the pilots' letter", "stage": "blue", "seconds": 2.2, "stand": "step_blue",
				"lines": [["Ilo", "\"To the gardens, in the dry year: any boat, any day, no charge.\""], ["Pilot Wren", "And we meant it!"]]},
			{"id": "read_green", "at": "step_green", "look": "", "reach": 1.0, "text": "Read the gardeners' letter", "stage": "green", "seconds": 2.2, "stand": "step_green",
				"lines": [["Ilo", "\"To the courts, from the gardens: seed for spring. It isn't a bill.\""], ["Cook Bramble", "Soup! Soup for everybody!"]]},
			{"id": "greta", "on": "greta", "text": "Say good luck", "moment": true, "found": "Old friends",
				"lines": [["Marguerite", "He eats pears now. By the crate."], ["Joss", "They're good pears."]]},
			{"id": "goose", "at": Vector3(16.0, 6.5, 40.0), "look": "basket", "text": "Look in the basket", "moment": true, "found": "Bernard, again",
				"lines": [["Ilo", "You have the best seat in the house."]]},
			{"id": "coat", "at": Vector3(16.6, 0.8, -1.4), "look": "", "reach": 1.0, "text": "Read the stone by the fountain", "moment": true, "found": "A small old thing",
				"lines": [["Ilo", "\"Selvedge: the edge that keeps a cloth from coming apart.\" Huh."]]},
		],
		"stages": [
			{"id": "look", "type": "reach", "title": "Everyone's colours", "text": "Look down on the square from the roofs", "at": [Vector3(19.0, 6.4, 37.0), Vector3(-10.0, 9.6, 37.0)], "r": 4.5, "hint": "A view of the square"},
			{"id": "first", "type": "take", "main": true, "thing": "read_yellow", "or": "read_balcony", "title": "The first letter", "text": "Read the yellow letter under Mordant's balcony, or from it", "hint": "The step",
				"say": [["Ilo", "Four letters in my bag, and every one of them is shaking. No, that's me."]]},
			{"id": "red", "type": "take", "thing": "read_red", "title": "The second letter", "text": "Read the red letter on the court side of the square", "hint": "The red step"},
			{"id": "blue", "type": "take", "thing": "read_blue", "title": "The third letter", "text": "Read the blue letter on the harbour side", "hint": "The blue step"},
			{"id": "green", "type": "take", "thing": "read_green", "title": "The last letter", "text": "Read the green letter on the garden side", "hint": "The green step"},
			{"id": "end", "type": "reach", "at": "mordant_end", "r": 4.0, "title": "Everyone", "text": "Walk back to the dome. Nobody is chasing you", "hint": "Mordant"},
		],
		"routes": [
			{"id": "crowd", "name": "Through the crowd", "plain": true, "hint": "People are walking to the step already. Walk with them", "gate": [{"party": "walkers"}, {"used": "read_yellow"}],
				"bot": {"first": [{"to": Vector3(22.4, 6.4, 38.0), "by": "roof", "skip": "party:walkers"}, {"until": "party:walkers", "limit": 120.0}, {"to": Vector3(26.0, 0, 38.2)}, {"follow": "walkers", "limit": 90.0}, {"use": "*", "pace": "walk"}]}},
			{"id": "roofs", "name": "Over the roofs", "plain": true, "hint": "From the south roof it's one drop and a short run", "gate": [{"at": Vector3(-8.0, 9.6, 35.0), "r": 6.0, "dy": 2.0, "weight": 30.0}, {"used": "read_yellow"}],
				"bot": {"first": [{"to": Vector3(-6.0, 9.6, 35.0), "by": "roof"}, {"until": "captain_away", "limit": 60.0}, {"use": "read_yellow"}]}},
			{"id": "stair", "name": "By the dome stair", "plain": false, "hint": "In purple, up the stair and out onto the balcony", "gate": [{"used": "read_balcony"}],
				"bot": {"first": [{"dye": Dye.PURPLE, "left": 60.0}, {"use": "read_balcony"}]}},
		],
		"letter": -1, "tool": "", "reward": "",
	}


## The square is full before the first word is read: a knot of people from each
## quarter by its own step, and the curious in front of the dome.
static func setup(r: MissionRunner) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + Game.day_index
	var folk: Array = r.crowd.people.filter(func(n: Npc) -> bool: return n is Townsfolk)
	var wait := {}
	for step: String in ["step_yellow", "step_red", "step_blue", "step_green", "mordant_end"]:
		var at := r.place(step) * Vector3(1, 0, 1)
		var dye: int = Quarter.dye(QUARTERS[step.trim_prefix("step_")]) if step.begins_with("step_") else -1
		var here := 0
		for k in 60:
			if here >= 13:
				break
			var a := rng.randf() * TAU
			var p := at + Vector3(cos(a), 0, sin(a)) * rng.randf_range(4.2, 9.0)
			if r.city.occupied(p, 0.7) or wait.keys().any(func(q: Vector3) -> bool: return q.distance_to(p) < 0.9) or Vector2(p.x + 8.0, p.z - 8.0).length() < 12.5:
				continue
			var i := folk.find_custom(func(n: Npc) -> bool: return dye < 0 or n.wears == dye)
			if i < 0:
				break
			var n: Npc = folk.pop_at(i)
			wait[p] = true
			n.clear_script()
			n.place(p)
			r.cast.face(n, at, true)
			n.face(at).hold_script()
			here += 1


static func captain_away(r: MissionRunner) -> bool:
	var n := r.cast.person("captain")
	var to := (r.place("step_yellow") - n.position) * Vector3(1, 0, 1)
	return n.gaze.is_finite() and to.normalized().dot(((n.gaze - n.position) * Vector3(1, 0, 1)).normalized()) < 0.3


static func entered(r: MissionRunner, id: String) -> void:
	match id:
		"first":
			Audio.finale_reset()
			Audio.music("finale")
		"red":
			r.zones.clear()
			r.crowd.raise_hunt(r.cast.person("captain"), r.player.coat.dye)
			_heard(r, "yellow", "step_yellow")
			r.speak([["Mordant", "Stop that coat! Any coat! That one!"]])
		"blue":
			_heard(r, "red", "step_red")
		"green":
			_heard(r, "blue", "step_blue")
			r.speak([["Captain Stitch", "My mum's from the harbour, you know."]])
		"end":
			_heard(r, "green", "step_green")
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


## A quarter has heard its own letter: people come out and stand together.
static func _heard(r: MissionRunner, quarter: String, step: String) -> void:
	Events.mission_event.emit(&"letter_delivered", {"quarter": QUARTERS[quarter]})
	r.crowd.immune_until = r.crowd.now + CLOSES
	Events.callout.emit(r.player, "The crowd closes behind you", "gold", 3.0)
	var at := r.place(step)
	var near: Array[Npc] = []
	for n in r.crowd.people:
		if n is Townsfolk and n.position.y < 1.0:
			near.append(n)
	near.sort_custom(func(a: Npc, b: Npc) -> bool: return a.position.distance_squared_to(at) < b.position.distance_squared_to(at))
	for i in mini(GATHER, near.size()):
		var n := near[i]
		var a := TAU * i / GATHER
		n.clear_script()
		n.goto(at + Vector3(cos(a), 0, sin(a)) * (2.6 + (i % 3) * 0.9)).face(at).hold_script()
		## coats are swapped: nobody keeps to a colour he was given
		var other: int = [Dye.RED, Dye.YELLOW, Dye.BLUE, Dye.GREEN, Dye.ORANGE, Dye.PURPLE][(i * 5 + quarter.length()) % 6]
		if n.look != null and n.look.actor != null:
			n.look.actor.call(&"set_dye", maxi(n.wears, 0), other, 1.0)
		n.wears = other
