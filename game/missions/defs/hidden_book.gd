extends RefCounted
## 6. Night in the gardens. Lanterns show you up, the dark hides you. Put out two
## lamps of three, which differ each night, take the book, lose the neighbour in
## his slippers, find the three things Oda hid when she had to go, and choose who
## is to have her ribbons.

const G := Dye.GREEN
const DARK := 0.45 ## how far people see somebody who is out of the light
const LIT := 7.5
const LAMPS := ["lamp_a", "lamp_b", "lamp_c"]
const SNUFFER := [["Ilo", "A lamp snuffer, all on its own. Somebody is standing in the light and missing it."]]
const FOUND := {
	"tree": [["Ilo", "A tin of wax. And a note. \"For rain. For people it only rains on.\""]],
	"tower": [["Ilo", "A reel of thread, still white. It has been up here longer than I've been anywhere."]],
	"well": [["Ilo", "Four ribbons, one of each colour, in one knot. Somebody pulled it very tight."]],
}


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
			{"id": "hale", "model": "folk_c", "name": "Neighbour Hale", "at": "hale", "wears": G, "days": [0, 2], "turns": [[Vector3(26, 0, -62), 7.0], [Vector3(36, 0, -64), 9.0]]},
			{"id": "hale", "model": "folk_c", "name": "Neighbour Hale", "at": Vector3(20.6, 0, -63.0), "wears": G, "days": [1], "turns": [[Vector3(26, 0, -61), 6.0], [Vector3(14, 0, -63), 8.0], [Vector3(20, 0, -72), 5.0]]},
			{"id": "posy", "model": "folk_e", "name": "Neighbour Posy", "at": Vector3(33.4, 0, -62.6), "face": "hale", "wears": G, "sight": 0.0, "days": [0, 2]},
			{"id": "posy", "model": "folk_e", "name": "Neighbour Posy", "at": Vector3(18.4, 0, -62.4), "face": Vector3(20.6, 0, -63.0), "wears": G, "sight": 0.0, "days": [1]},
			{"id": "wick", "model": "folk_b", "name": "Lamplighter Wick", "at": "lamp_lane", "face": Vector3(17, 0, -50), "wears": G},
			{"id": "oda", "model": "oda", "name": "Oda", "at": Vector3(35.4, 6.4, -39.4), "face": "home_green", "wears": Dye.NONE},
		],
		"zones": [
			{"id": "yard", "guard": "hale", "boxes": [[Vector3(25.5, 1.5, -61.6), Vector3(8.0, 3.4, 3.6)]], "pass": [{"dye": G, "walk": true}],
				"warn": "Is somebody in that garden? I'll fetch my slippers!", "patience": 3.0},
		],
		"things": [
			{"id": "bricks", "at": Vector3(24.3, 1.25, -60.4), "look": "loose_brick", "pin": 0.0, "text": "The wall by the window", "from": "never"},
			{"id": "book", "at": "brick", "look": "brick", "hangs": true, "text": "Pull out the loose brick", "stand": "brick_front", "from": "book", "seconds": 0.8, "reach": 0.6,
				"lines": [["Ilo", "It does wobble. Hello, book."]]},
			{"id": "snuffer", "at": Vector3(66.0, 0.2, -70.4), "look": "snuffer", "text": "Pick up the lamp snuffer", "carry": "snuffer", "again": true, "stage": "wick", "days": [0], "lines": SNUFFER},
			{"id": "snuffer", "at": Vector3(50.6, 0.2, -84.0), "look": "snuffer", "text": "Pick up the lamp snuffer", "carry": "snuffer", "again": true, "stage": "wick", "days": [1], "lines": SNUFFER},
			{"id": "snuffer", "at": Vector3(64.6, 0.2, -48.0), "look": "snuffer", "text": "Pick up the lamp snuffer", "carry": "snuffer", "again": true, "stage": "wick", "days": [2], "lines": SNUFFER},
			{"id": "wick", "on": "wick", "text": "Give him his snuffer", "stage": "wick", "needs": {"carry": "snuffer"}, "refuse": [["Lamplighter Wick", "Can't stop. Can't start, either. I've put my snuffer down somewhere."]],
				"lines": [["Lamplighter Wick", "There she is! I'd have had to blow. At my age."], ["Ilo", "Do you mind if a few of them go out by themselves?"],
					["Lamplighter Wick", "I leave every fourth one dark. For the moths."], ["Ilo", "Only the moths?"], ["Lamplighter Wick", "Moths of all sizes. There used to be more of us out at night. From all over."]]},
			{"id": "goose", "at": Vector3(22.9, 1.0, -75.8), "look": "", "reach": 1.0, "text": "Look up at the hedge", "moment": true, "found": "A goose in the dark",
				"lines": [["Ilo", "By day it's a hedge that looks like a goose. By night it's the other way round."]]},
			{"id": "swing", "at": Vector3(17.6, 0.8, -73.6), "look": "", "reach": 1.0, "text": "Look at the initials on the tree", "moment": true, "found": "A small old thing",
				"lines": [["Ilo", "\"O + T.\" Oda, you never said."]]},
			{"id": "stars", "at": Vector3(9.5, 7.2, -55.0), "look": "", "reach": 1.4, "text": "Look at the stars", "moment": true, "found": "The view at night",
				"lines": [["Ilo", "At night the whole town is one colour. Blue-ish. Don't tell the harbour."]]},
			_lamp("lamp_a", 0, Vector3(20.6, 1.8, -62.6), Vector3(20.6, 0, -61.6)), _lamp("lamp_b", 0, Vector3(28.4, 1.8, -62.8)), _lamp("lamp_c", 0, Vector3(16.2, 1.8, -60.6), Vector3(17.2, 0, -60.6)),
			_lamp("lamp_a", 1, Vector3(23.4, 1.8, -65.2)), _lamp("lamp_b", 1, Vector3(16.4, 1.8, -57.0), Vector3(17.4, 0, -57.0)), _lamp("lamp_c", 1, Vector3(33.0, 1.8, -58.4)),
			_lamp("lamp_a", 2, Vector3(28.4, 1.8, -62.8)), _lamp("lamp_b", 2, Vector3(23.4, 1.8, -65.2)), _lamp("lamp_c", 2, Vector3(33.0, 1.8, -58.4)),
			_hidden("tree", 0, Vector3(42.0, 1.1, -25.7)), _hidden("tower", 0, Vector3(43.0, 13.5, -84.6)), _hidden("well", 0, Vector3(15.0, 1.3, -74.05)),
			_hidden("tree", 1, Vector3(74.0, 1.1, -46.8)), _hidden("tower", 1, Vector3(84.0, 10.4, -58.6)), _hidden("well", 1, Vector3(82.6, 1.0, -23.4)),
			_hidden("tree", 2, Vector3(9.0, 1.1, -74.8)), _hidden("tower", 2, Vector3(19.0, 10.4, -32.6)), _hidden("well", 2, Vector3(32.6, 1.1, -52.4)),
			{"id": "rib_wick", "on": "wick", "text": "Tie them to his snuffer", "stage": "ribbons",
				"lines": [["Lamplighter Wick", "All four? On my snuffer? I go everywhere with that."], ["Ilo", "That's the idea."], ["Lamplighter Wick", "Every street, every night. Somebody will come out and ask. I'd like that."]]},
			{"id": "rib_brick", "at": "brick", "look": "", "stand": "brick_front", "reach": 0.6, "text": "Leave them behind the brick", "stage": "ribbons",
				"lines": [["Ilo", "One day he'll polish his way round to this wall, and it'll wobble."], ["Ilo", "Good morning, neighbour. Four colours. No note."]]},
			{"id": "rib_ridge", "at": "oda_ridge", "look": "", "reach": 1.2, "text": "Tie them to the ridge", "stage": "ribbons",
				"lines": [["Ilo", "There. By daylight you'll see that from all four sides of the square."], ["Ilo", "And nobody can say which quarter put it up."]]},
			{"id": "home", "on": "oda", "text": "Give Oda her book", "from": "home"},
		],
		"sights": [
			{"id": "hale", "at": Vector3(31.4, 0, -61.6), "note": "A neighbour who can't sleep, and his gate", "say": [["Ilo", "He's looking left. Now right. He's counting his cabbages."]]},
			{"id": "brick", "at": "brick_front", "note": "The back of Oda's old house", "say": [["Ilo", "Three bricks up. From here they all look perfectly loose."]]},
			{"id": "lamps", "at": Vector3(23.4, 0.6, -64.0), "note": "Lamps, wherever anybody might want to walk", "say": [["Ilo", "Where there's a lamp, people can see. Lamps have little doors in them."]]},
			{"id": "wick", "at": "lamp_lane", "note": "The lamplighter, off for the night", "days": [0, 1]},
			{"id": "feast", "at": Vector3(49.5, 0, -58.0), "note": "Lanterns down the wide lane, and everybody under them", "days": [2]},
		],
		"stages": [
			{"id": "look", "type": "scout", "title": "The hidden book", "text": "Look over the dark lanes behind Oda's old house, from the roofs near it.", "at": [Vector3(35.0, 9.8, -67.0), Vector3(36.0, 6.4, -59.0), Vector3(24.0, 6.4, -83.0)], "sights": ["hale", "brick", "lamps", "wick", "feast"], "need": 3, "hint": "A view of the old house",
				"nudges": [["Ilo", "South of here, a street away. The tall one, with a ridge like an eyebrow."], ["Ilo", "I need to see the back of it. So: a roof behind, or a roof beside."]]},
			_wick(0, "by the garden wall of the great glasshouse"),
			_wick(1, "at the south end of the wide lane"),
			_wick(2, "on the corner of the cross lane, north of the glasshouse"),
			_fence([0, 2], "hale"), _fence([1], Vector3(20.6, 0, -63.0)),
			{"id": "lamps", "type": "gather", "of": LAMPS, "need": 2, "title": "Good night, lamps", "text": "Put out two of the three lamps behind the old house.", "hint": "A lamp",
				"say": [["Ilo", "Three lamps. I only mind two of them. Which two is up to me."]],
				"nudges": [["Ilo", "They stand on short posts. Even a lamp doesn't want to be up all night."], ["Ilo", "One by the back wall, one by the neighbour. Quickly, and then out of the light."]]},
			{"id": "book", "type": "take", "main": true, "thing": "book", "title": "The loose brick", "text": "Take the dye book from the wall behind the old house", "hint": "The loose brick",
				"say": [["Ilo", "A lane, a wall in the dark, a roof with a very steep opinion of itself."]],
				"nudges": [["Ilo", "In the dark nobody has a colour. In the lane I'd still want one."], ["Ilo", "He turns his head. When he looks at his cabbages, he isn't looking at bricks."], ["Ilo", "Green, and at a stroll. Or the wall tops. Or over the roof and down the back."]]},
			{"id": "slippers", "type": "shake", "person": "hale", "shout": "Thief! In my hedge! In my slippers! No, those are mine!", "at": Vector3(40.0, 6.4, -55.0), "title": "Slippers", "text": "The neighbour has found his slippers. Lose him, or lose the colour", "hint": "A dark roof",
				"say": [["Ilo", "A light upstairs. That's a man looking for his slippers."]],
				"nudges": [["Ilo", "He saw a coat. In a bad light. It could have been any coat."], ["Ilo", "Up, and sit still. Nobody looks at a roof at night, except for burglars."]]},
			_places(0, "an oak in the first walled garden, the highest roof in the south, the old well", [["Ilo", "\"One is up where the goose looks small.\" She's written directions in the margin."], ["Ilo", "\"One where nobody winds the rope. One under my first oak, behind a wall.\""]]),
			_places(1, "an oak with two benches, the flat roof just east of the glasshouse, a fountain in the long garden", [["Ilo", "\"One where two benches don't speak.\" That'll be people she knew."], ["Ilo", "\"One above all that glass. One where water goes up for no reason.\""]]),
			_places(2, "the oak in the wild garden, the tall flat roof north of here, a rain barrel close by", [["Ilo", "\"One is with the rain, at the corner, in a barrel.\" She can't have had long."], ["Ilo", "\"One in the wild garden, in the oak's lap. One on the roof with the wall round it.\""]]),
			{"id": "ribbons", "type": "gather", "of": ["rib_wick", "rib_brick", "rib_ridge"], "need": 1, "title": "Four in one knot", "text": "Oda's ribbons want a place: with the lamplighter, behind the neighbour's brick, or up on her old ridge?", "hint": "A place for the ribbons",
				"say": [["Ilo", "\"Four ribbons. Put them where somebody will wonder.\" That's all it says."], ["Ilo", "He walks about. He's awake. And that is very high up. Hm."]],
				"nudges": [["Ilo", "Wick gets round. The neighbour gets up early. The ridge gets the sun."], ["Ilo", "One knot, one place. There isn't a wrong one, there's only one with a neighbour in it."]]},
			{"id": "home", "type": "deliver", "thing": "home", "title": "Home", "text": "Bring Oda her book", "hint": "Oda"},
		],
		"routes": [
			{"id": "lane", "name": "Along the lane", "plain": false, "hint": "In green, at a walk, like any neighbour", "gate": [{"at": "lamp_lane", "r": 4.5}, {"dye": G}],
				"bot": {"wick": [{"dye": G, "left": 60.0}, {"use": "snuffer"}, {"use": "wick", "pace": "walk", "by": "street"}], "lamps": [{"dye": G, "left": 60.0}], "book": [{"dye": G, "left": 70.0}, {"to": Vector3(17.6, 0, -60.0)}, {"use": "*", "pace": "walk"}]}},
			{"id": "walls", "name": "Along the garden walls", "plain": true, "hint": "Wall tops are dark, and nobody looks at them", "gate": [{"at": "wall_top", "r": 3.0, "dy": 1.2}],
				"bot": {"fence": [{"to": Vector3(36.0, 6.4, -59.0), "by": "roof", "days": [0, 2]}, {"to": Vector3(20.6, 0, -63.0), "days": [1]}], "ribbons": [{"use": "rib_wick", "by": "street"}], "wick": [{"use": "snuffer"}, {"use": "wick", "pace": "walk", "by": "street"}], "book": [{"to": "wall_top", "by": "roof"}, {"until": "looks_away", "limit": 60.0}, {"use": "*"}]}},
			{"id": "ridge", "name": "Over the old roof", "plain": true, "hint": "Over the ridge and down the back", "gate": [{"at": "oda_ridge", "r": 3.5, "dy": 2.5, "weight": 15.0}],
				"bot": {"fence": [{"to": Vector3(36.0, 6.4, -59.0), "by": "roof", "days": [0, 2]}, {"to": Vector3(20.6, 0, -63.0), "days": [1]}], "ribbons": [{"to": "oda_ridge", "by": "roof"}, {"use": "rib_ridge", "by": "roof"}], "wick": [{"use": "snuffer"}, {"use": "wick", "pace": "walk", "by": "street"}], "book": [{"to": "oda_ridge", "by": "roof"}, {"until": "looks_away", "limit": 60.0}, {"use": "*"}]}},
		],
		"letter": -1, "tool": "wax", "reward": "Rain wax: for a minute the coat sheds water",
	}


static func looks_away(r: MissionRunner) -> bool:
	var n := r.cast.person("hale")
	var to := (r.place("brick_front") - n.position) * Vector3(1, 0, 1)
	return n.gaze.is_finite() and to.normalized().dot(((n.gaze - n.position) * Vector3(1, 0, 1)).normalized()) < 0.2


static func _lamp(id: String, on: int, at: Vector3, stand: Variant = null) -> Dictionary:
	var d := {"id": id, "days": [on], "at": at, "look": "lantern", "hangs": true, "reach": 0.75, "scale": 1.5, "text": "Put out the lamp", "stage": "lamps", "stays": true}
	if stand != null:
		d.stand = stand
	return d


static func _wick(on: int, where: String) -> Dictionary:
	return {"id": "wick", "days": [on], "type": "deliver", "thing": "wick", "title": "The lamplighter's snuffer", "text": "Find the lamplighter's snuffer, %s, and take it to him behind the old house" % where, "hint": "Lamplighter Wick",
		"say": [["Ilo", "The lamplighter is patting his pockets. All of them. Twice."], ["Ilo", "If he can't put lamps out, nobody can. Or everybody can."]],
		"nudges": [["Ilo", "A long stick with a small hat. It'll be leaning on something."], ["Ilo", "He stood somewhere and talked to somebody. It'll be there still."]]}


## Two people at a gate, at night, and who used to live here.
static func _fence(on: Array, at: Variant) -> Dictionary:
	return {"id": "fence", "days": on, "type": "listen", "at": at, "r": 11.0, "dy": 10.5, "title": "Over the gate", "text": "Hear what the two neighbours say about the house: from the dark, or from a wall or roof above them", "hint": "Two neighbours",
		"say": [["Ilo", "Two of them at the gate, whispering. About the house, by the pointing."]],
		"nudges": [["Ilo", "Close, and out of the light. Or right above them. Nobody looks up at night."], ["Ilo", "Too many people walk past that gate. From a roof I need only my ears."]],
		"lines": [["Neighbour Posy", "There was a light in that house once. All night. A woman with a sky full of thread."], ["Neighbour Hale", "Before my time. Somebody from the courts gave me a key, and a tin of gate polish."],
			["Neighbour Posy", "She went in one night. She left soup on my step. It was still warm."], ["Neighbour Hale", "Nobody told me there'd been a somebody."],
			["Neighbour Posy", "You never asked, Hale. None of us did. We drank the soup."], ["Neighbour Hale", "...Is that why the wall wobbles?"]]}


static func _hidden(id: String, on: int, at: Vector3) -> Dictionary:
	return {"id": id, "days": [on], "at": at, "hangs": id == "well" and on == 2, # on a barrel nobody bumps into
		 "look": "sack", "scale": 0.45, "text": "Take what Oda left here", "stage": "places", "lines": FOUND[id]}


static func _places(on: int, where: String, say: Array) -> Dictionary:
	return {"id": "places", "days": [on], "type": "gather", "of": ["tree", "tower", "well"], "title": "What Oda left", "text": "Find Oda's three hiding places: %s." % where, "hint": "A hiding place", "say": say,
		"nudges": [["Ilo", "She hid them in a hurry, somewhere she'd know again."], ["Ilo", "A small sack, each time. One low, one high, one wet."]]}


## Each lamp of the job gets a light of its own, like the ones in the streets.
static func setup(r: MissionRunner) -> void:
	var street := r.get_tree().get_nodes_in_group(&"city_lantern")
	for id: String in LAMPS:
		if street.is_empty():
			return
		var l: Node3D = street[0].duplicate()
		r.thing(id).add_child(l)
		l.position = Vector3(0, 0.1, 0)
		r.flags_node[id] = l


static func used(r: MissionRunner, id: String) -> void:
	if id in LAMPS:
		_out(r, id)
		r.signs.say("The dark is a little bigger now", "info", 3.0)


## What has been put out stays out when the job is taken up again.
static func entered(r: MissionRunner, id: String) -> void:
	_gossip(r, id == "fence")
	for lamp: String in LAMPS:
		if r.got.has(lamp):
			_out(r, lamp)


## Over the gate, Hale stands still and has eyes for nobody but Posy.
static func _gossip(r: MissionRunner, on: bool) -> void:
	r.flags["gossip"] = on
	var hale := r.cast.person("hale")
	if on:
		r.cast._turn.erase("hale")
		hale.clear_script()
		hale.goto(hale.get_meta(&"home"))
	elif not r.cast._turn.has("hale"):
		r.cast._turn["hale"] = [0, 0.0]


static func _out(r: MissionRunner, id: String) -> void:
	var l: Light3D = r.flags_node.get(id)
	if l == null:
		return
	l.remove_from_group(&"city_lantern") # or the weather lights it again
	l.visible = false
	l.queue_free()
	r.flags_node.erase(id)
	r.flags_node.erase("lamps") # counted afresh in tick()
	var look := r.thing(id).look as MultiMeshInstance3D
	look.multimesh.set_instance_custom_data(0, CityPalette.custom(Color(0.06, 0.06, 0.08), 0.4))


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
			r.signs.say("Lamplight shows you up", "info", 3.0)
	for n in r.crowd.people:
		if not n.has_meta(&"eyes"):
			n.set_meta(&"eyes", n.sight_range)
		n.sight_range = float(n.get_meta(&"eyes")) * (1.0 if lit else DARK)
	if r.flags.get("gossip", false):
		r.cast.person("hale").sight_range = 0.01
