extends RefCounted
## 6. Night in the gardens. Lanterns show you up, the dark hides you.

const G := Dye.GREEN
const DARK := 0.45 ## how far people see somebody who is out of the light
const LIT := 7.5


static func data() -> Dictionary:
	return {
		"id": "hidden_book", "title": "The hidden book", "quarter": Quarter.GREEN,
		"blurb": "Oda had a house in the gardens once. The house is somebody else's now. The dye book behind the loose brick is still hers.",
		"start": "home_green",
		"brief": [["Oda", "Third brick up, left of the back door. It wobbles."], ["Ilo", "Whose house is it now?"], ["Oda", "A man who polishes his gate."],
			["Oda", "Keep out of the lamplight, Ilo. In the dark nobody has a colour."]],
		"closing": [["Oda", "My book. He never even found it."], ["Ilo", "\"One coat of undyed thread, that holds no colour. For the day they need it.\""],
			["Oda", "I wove that the year before the sorting."], ["Ilo", "You wove this for me?"], ["Oda", "I wove it for whoever turned up. I'm glad it was you. Here: wax, against the rain."]],
		"days": [
			{"name": "New moon", "wet": [Dye.YELLOW, Dye.BLUE], "weather": "Night", "wind": 0.15, "wardens": 8, "patrols": "The neighbour can't sleep"},
			{"name": "Windy night", "wet": [Dye.BLUE, Dye.YELLOW, Dye.RED], "weather": "Night", "wind": 0.6, "wardens": 10, "patrols": "The neighbour walks his fence"},
			{"name": "Lamp feast", "wet": [Dye.YELLOW, Dye.BLUE], "weather": "Night", "wind": 0.3, "wardens": 12, "patrols": "Everyone is out with a lantern"},
		],
		"people": [
			{"id": "hale", "model": "folk_e", "name": "Neighbour Hale", "at": "hale", "wears": G, "days": [0, 2], "turns": [[Vector3(26, 0, -62), 7.0], [Vector3(36, 0, -64), 9.0]]},
			{"id": "hale", "model": "folk_e", "name": "Neighbour Hale", "at": Vector3(20.6, 0, -63.0), "wears": G, "days": [1], "turns": [[Vector3(26, 0, -61), 6.0], [Vector3(14, 0, -63), 8.0], [Vector3(20, 0, -72), 5.0]]},
			{"id": "wick", "model": "folk_a", "name": "Lamplighter Wick", "at": "lamp_lane", "face": Vector3(17, 0, -50), "wears": G},
			{"id": "oda", "model": "oda", "name": "Oda", "at": Vector3(35.4, 6.4, -39.4), "face": "home_green", "wears": Dye.NONE},
		],
		"zones": [
			{"id": "yard", "guard": "hale", "boxes": [[Vector3(25.5, 1.5, -61.6), Vector3(8.0, 3.4, 3.6)]], "pass": [{"dye": G, "walk": true}],
				"warn": "Is somebody in that garden? I'll fetch my slippers!", "patience": 3.0},
		],
		"things": [
			{"id": "book", "at": "brick", "look": "brick", "text": "Pull out the loose brick", "stand": "brick_front", "from": "book", "seconds": 0.8, "reach": 0.6,
				"lines": [["Ilo", "It does wobble. Hello, book."]]},
			{"id": "wick", "on": "wick", "text": "Wish him a good night", "moment": true, "found": "A new friend",
				"lines": [["Lamplighter Wick", "I leave every fourth lamp out. For the moths."], ["Ilo", "Only the moths?"], ["Lamplighter Wick", "Moths of all sizes."]]},
			{"id": "swing", "at": Vector3(17.6, 0.8, -73.6), "look": "", "reach": 1.0, "text": "Look at the initials on the tree", "moment": true, "found": "A small old thing",
				"lines": [["Ilo", "\"O + T.\" Oda, you never said."]]},
			{"id": "stars", "at": Vector3(9.5, 7.2, -55.0), "look": "", "reach": 1.4, "text": "Look at the stars", "moment": true, "found": "The view at night",
				"lines": [["Ilo", "At night the whole town is one colour. Blue-ish. Don't tell the harbour."]]},
			{"id": "home", "on": "oda", "text": "Give Oda her book", "from": "home"},
		],
		"stages": [
			{"id": "look", "type": "reach", "title": "The hidden book", "text": "Find a dark roof with a view of Oda's old house", "at": [Vector3(40.0, 6.4, -55.0), Vector3(9.5, 6.4, -55.0), Vector3(20.5, 9.6, -36.0)], "r": 5.0, "hint": "A view of the old house"},
			{"id": "book", "type": "take", "main": true, "thing": "book", "title": "The loose brick", "text": "Take the dye book from the wall behind the old house", "hint": "The loose brick",
				"say": [["Ilo", "Lamps in the lane, a wall in the dark, a roof with a very steep opinion of itself."]]},
			{"id": "away", "type": "escape", "title": "Good night", "text": "Slip away before anyone finds their slippers", "at": Vector3(32.0, 0, -47.0), "r": 5.0, "hint": "The lane home"},
			{"id": "home", "type": "deliver", "thing": "home", "title": "Home", "text": "Bring Oda her book", "hint": "Oda"},
		],
		"routes": [
			{"id": "lane", "name": "Along the lane", "plain": false, "hint": "In green, at a walk, like any neighbour", "gate": [{"at": "lamp_lane", "r": 4.5}, {"dye": G}],
				"bot": {"book": [{"dye": G, "left": 70.0}, {"to": Vector3(17.6, 0, -60.0)}, {"use": "*", "pace": "walk"}]}},
			{"id": "walls", "name": "Along the garden walls", "plain": true, "hint": "Wall tops are dark, and nobody looks at them", "gate": [{"at": "wall_top", "r": 3.0, "dy": 1.2}],
				"bot": {"book": [{"to": "wall_top", "by": "roof"}, {"until": "looks_away", "limit": 60.0}, {"use": "*"}]}},
			{"id": "ridge", "name": "Over the old roof", "plain": true, "hint": "Over the ridge and down the back", "gate": [{"at": "oda_ridge", "r": 3.5, "dy": 2.5, "weight": 15.0}],
				"bot": {"book": [{"to": "oda_ridge", "by": "roof"}, {"until": "looks_away", "limit": 60.0}, {"use": "*"}]}},
		],
		"letter": -1, "tool": "wax", "reward": "Rain wax: for a minute the coat sheds water",
	}


static func looks_away(r: MissionRunner) -> bool:
	var n := r.cast.person("hale")
	var to := (r.place("brick_front") - n.position) * Vector3(1, 0, 1)
	return n.gaze.is_finite() and to.normalized().dot(((n.gaze - n.position) * Vector3(1, 0, 1)).normalized()) < 0.2


## Out of the lamplight nobody sees far.
static func tick(r: MissionRunner, _dt: float) -> void:
	if Engine.get_physics_frames() % 10 != 0:
		return
	if not r.flags_node.has("lamps"):
		r.flags_node["lamps"] = r.get_tree().get_nodes_in_group(&"city_lantern").map(func(l: Node3D) -> Vector3: return l.global_position)
	var p := r.player.global_position
	var lit := false
	for l: Vector3 in r.flags_node["lamps"]:
		lit = lit or (absf(l.y - p.y) < 5.0 and Vector2(l.x - p.x, l.z - p.z).length() < LIT)
	if lit != r.flags.get("lit", not lit):
		r.flags["lit"] = lit
		if lit and r.time > 4.0 and not r.flags.has("lamp_told"):
			r.flags["lamp_told"] = true
			Events.callout.emit(r.player, "Lamplight shows you up", "info", 3.0)
	for n in r.crowd.people:
		if not n.has_meta(&"eyes"):
			n.set_meta(&"eyes", n.sight_range)
		n.sight_range = float(n.get_meta(&"eyes")) * (1.0 if lit else DARK)
