extends RefCounted
## 8. Tamsin Quill wrote every forgery, behind bars. The regulars at the jail
## know three ways in between them. She walks out by the streets while Ilo keeps
## the wardens looking up, and her pens are in another guard loft each day. With
## them she writes one true letter, and Ilo picks who gets it.

const R := Dye.RED
const O := Dye.ORANGE
const PENS := [["Ilo", "Nine pens and a very small ruler. And a biscuit. The biscuit is mine."]]

## A word each, for whoever looks: one for every way in.
const SLIPS := {
	"a": [["Ilo", "\"Loaf.\" One word, on a crust. So bread goes in and words come out."]],
	"b": [["Ilo", "\"Form.\" On the back of a form. That's a word, or a very short complaint."]],
	"c": [["Ilo", "\"Up.\" That's all it says. Up. I like her already."]],
}


static func data() -> Dictionary:
	return {
		"id": "letter_writer", "title": "The letter-writer", "quarter": Quarter.RED,
		"blurb": "Tamsin Quill can write in anybody's hand. Mordant keeps her in the jail so that she only writes in his.",
		"start": "home_red",
		"brief": [["Oda", "Tamsin was the best letter-writer in the town. She did weddings."], ["Ilo", "And now she does him."],
			["Oda", "Visitors bring bread on this day of the week. Every day is this day of the week, if you have bread."]],
		"closing": [["Tamsin", "I put a mistake in every one of them. A wrong comma. I hoped somebody would notice."], ["Oda", "I noticed."],
			["Tamsin", "You did? Then why..."], ["Oda", "Because I needed somebody who can climb. Tea?"]],
		"days": [
			{"name": "Visiting day", "wet": [R, Dye.YELLOW], "weather": "Clear", "wind": 0.3, "wardens": 10, "patrols": "The jailer counts the loaves"},
			{"name": "Inspection", "wet": [Dye.YELLOW, R], "weather": "Overcast", "wind": 0.5, "wardens": 11, "patrols": "A warden by the cells"},
			{"name": "Long evening", "wet": [R, Dye.YELLOW], "weather": "Dusk", "wind": 0.2, "wardens": 12, "patrols": "The jailer has a new chair"},
		],
		"people": [
			{"id": "jailer", "model": "warden", "name": "Jailer Munt", "at": "jailer", "days": [0], "turns": [["jail_door", 8.0], [Vector3(-66, 0, 60), 7.0], ["cell_front", 5.0]]},
			{"id": "jailer", "model": "warden", "name": "Jailer Munt", "at": Vector3(-73.6, 0, 63.4), "days": [1], "turns": [["cell_front", 6.0], ["jail_door", 9.0]]},
			{"id": "jailer", "model": "warden", "name": "Jailer Munt", "at": Vector3(-69.4, 0, 64.4), "days": [2], "turns": [["jail_door", 14.0], ["cell_front", 3.0]]},
			{"id": "inspector", "model": "warden", "name": "Inspector Tidy", "at": Vector3(-74.6, 9.6, 63.0), "days": [1], "turns": [[Vector3(-90, 9.6, 64), 11.0], ["jail_hatch", 5.0]]},
			{"id": "lofty", "model": "warden", "name": "Loft Warden", "at": Vector3(-44.4, 9.6, 70.6), "days": [0], "turns": [[Vector3(-50, 9.6, 60), 12.0], [Vector3(-38, 9.6, 78), 5.0]]},
			{"id": "lofty", "model": "warden", "name": "Loft Warden", "at": Vector3(-30.6, 16.0, 69.4), "days": [1], "turns": [[Vector3(-40, 16, 60), 11.0], [Vector3(-23, 16, 77), 5.0]]},
			{"id": "lofty", "model": "warden", "name": "Loft Warden", "at": Vector3(-84.2, 9.6, 22.4), "days": [2], "turns": [[Vector3(-76, 9.6, 16), 10.0], [Vector3(-90, 9.6, 30), 5.0]]},
			{"id": "oda", "model": "oda", "name": "Oda", "at": Vector3(-24.6, 0, -0.2), "face": "edge_red", "wears": Dye.NONE, "sight": 0.0},
			{"id": "gran", "model": "folk_e", "name": "Widow Ash", "at": Vector3(-66.6, 0, 69.6), "face": "jail_door", "wears": R, "sight": 0.0, "days": [0, 2]},
			{"id": "gran", "model": "folk_e", "name": "Widow Ash", "at": Vector3(-62.4, 0, 52.6), "face": Vector3(-60, 0, 47), "wears": R, "sight": 0.0, "days": [1]},
			{"id": "sorrel", "model": "folk_a", "name": "Runner Sorrel", "at": Vector3(-70.6, 0, 31.8), "face": Vector3(-74, 0, 30), "wears": O, "sight": 0.0, "days": [0]},
			{"id": "sorrel", "model": "folk_a", "name": "Runner Sorrel", "at": Vector3(-52.8, 0, 47.2), "face": Vector3(-48, 0, 46), "wears": O, "sight": 0.0, "days": [1]},
			{"id": "sorrel", "model": "folk_a", "name": "Runner Sorrel", "at": Vector3(-64.4, 0, 48.0), "face": Vector3(-60, 0, 52), "wears": O, "sight": 0.0, "days": [2]},
			{"id": "bram", "model": "folk_b", "name": "Tiler Bram", "at": Vector3(-85.0, 9.6, 77.4), "face": "jail_hatch", "wears": R, "sight": 0.0, "days": [0]},
			{"id": "bram", "model": "folk_b", "name": "Tiler Bram", "at": Vector3(-56.0, 12.8, 44.0), "face": "jail_hatch", "wears": R, "sight": 0.0, "days": [1]},
			{"id": "bram", "model": "folk_b", "name": "Tiler Bram", "at": Vector3(-84.0, 9.6, 71.6), "face": "jail_hatch", "wears": R, "sight": 0.0, "days": [2]},
			{"id": "pip", "model": "folk_a", "name": "Pip", "at": Vector3(-62.2, 0, 55.6), "face": Vector3(-59, 0, 57.4), "wears": R, "sight": 0.0, "act": "shade_eyes"},
			{"id": "wil", "model": "folk_f", "name": "Wil", "at": Vector3(-54.6, 0, 18.2), "face": Vector3(-56.2, 0, 20), "wears": R, "sight": 0.0, "act": "shade_eyes"},
		],
		"parties": [
			{"id": "tamsin", "name": "Tamsin", "model": "folk_a", "count": 1, "wears": Dye.NONE, "load": false, "held": true, "once": true, "pace": 1.5,
				"path": [Vector3(-71.0, 0, 56.0), Vector3(-71.0, 0, 58.6), Vector3(-71.0, 0, 64.0), Vector3(-70.8, 0, 67.6), Vector3(-66.8, 0, 68.8), Vector3(-63.6, 0, 68.4), Vector3(-61.2, 0, 66.8), Vector3(-51.6, 0, 66.4), Vector3(-50.4, 0, 60.0), Vector3(-50.4, 0, 38.6), Vector3(-51.7, 0, 36.0), Vector3(-51.7, 0, 32.8), Vector3(-50.4, 0, 30.4), Vector3(-50.4, 0, 26.0), Vector3(-49.2, 0, 18.8), Vector3(-49.2, 0, 15.2), Vector3(-50.4, 0, 10.0), Vector3(-50.4, 0, 8.0), Vector3(-47.6, 0, 2.0), Vector3(-26.6, 0, 1.6)]},
		],
		"zones": [
			{"id": "jail", "guard": "jailer", "boxes": [[Vector3(-71, 1.5, 60.0), Vector3(13.4, 3.3, 11.4)]],
				"pass": [{"dye": R, "carry": "basket"}, {"dye": O, "carry": "order"}], "warn": "Visitors bring bread. Messengers bring paper. You bring?", "patience": 2.8},
			{"id": "roof", "guard": "inspector", "days": [1], "boxes": [[Vector3(-67.4, 11.0, 58.6), Vector3(6.4, 3.0, 7.0)]], "pass": [],
				"warn": "This roof is being inspected. You're not on the list.", "patience": 4.0},
			{"id": "loft", "guard": "lofty", "days": [0], "boxes": [[Vector3(-39.4, 11.0, 75.6), Vector3(6.6, 3.0, 6.6)]], "pass": [], "warn": "The loft is for guards. And for biscuits.", "patience": 4.0},
			{"id": "loft", "guard": "lofty", "days": [1], "boxes": [[Vector3(-25.0, 17.4, 75.0), Vector3(5.8, 3.0, 5.8)]], "pass": [], "warn": "The loft is for guards. And for biscuits.", "patience": 4.0},
			{"id": "loft", "guard": "lofty", "days": [2], "boxes": [[Vector3(-89.4, 11.0, 29.4), Vector3(5.6, 3.0, 5.6)]], "pass": [], "warn": "The loft is for guards. And for biscuits.", "patience": 4.0},
		],
		"things": [
			{"id": "latch", "at": "cell_latch", "look": "", "reach": 0.7, "text": "Open the cell", "stand": "cell_front", "from": "free", "seconds": 0.8,
				"lines": [["Tamsin", "You are not the bread."], ["Ilo", "I'm Oda's. Take the streets. I'll give them something else to look at."], ["Tamsin", "In that coat? I believe you."],
					["Tamsin", "They took my pens up to the guards' loft. I can't write sorry without a pen."]]},
			{"id": "bread", "at": Vector3(-66.9, 0.5, 71.4), "look": "basket_bread", "text": "Pick up the bread basket", "carry": "basket", "again": true},
			{"id": "order", "at": Vector3(-75.6, 0.55, 69.6), "look": "letter", "scale": 1.4, "text": "Take a blank release form", "carry": "order", "again": true},
			{"id": "hatch", "at": "jail_hatch", "reach": 0.9, "text": "Drop through the skylight", "passage": "jail_floor", "again": true, "stand": Vector3(-68.9, 9.6, 59.4)},
			{"id": "up", "at": Vector3(-66.6, 1.4, 58.4), "look": "", "reach": 0.9, "text": "Climb back out through the skylight", "passage": "jail_roof", "again": true, "from": "eyes", "stand": Vector3(-67.4, 0, 59.4)},
			{"id": "gran", "on": "gran", "text": "Ask who she is visiting", "stage": "ask",
				"lines": [["Widow Ash", "Nobody, dear. I just bring bread. Somebody in there must be hungry."], ["Ilo", "May I carry it in for you?"], ["Widow Ash", "I thought you'd never ask. He only counts loaves."]]},
			{"id": "sorrel", "on": "sorrel", "text": "Ask about the messages", "stage": "ask",
				"lines": [["Runner Sorrel", "Release forms? There's a pile by the yard. Nobody's filled one in for years."], ["Ilo", "Doesn't he read them?"], ["Runner Sorrel", "Munt? He looks at the coat. Reading's for the afternoon."]]},
			{"id": "bram", "on": "bram", "text": "Ask about the roof", "stage": "ask",
				"lines": [["Tiler Bram", "Four times I've mended that skylight. Four times somebody wants air."], ["Ilo", "Who?"], ["Tiler Bram", "She writes me lovely thank-you letters. You'd think I'd done it on purpose."]]},
			{"id": "tower_a", "at": Vector3(-74.0, 22.9, 26.4), "look": "basket_cloth", "text": "Wave a tablecloth", "stage": "eyes", "seconds": 1.4,
				"lines": [["Ilo", "Good day, wardens! From up here you're all hat!"]]},
			{"id": "tower_b", "at": Vector3(-55.6, 16.5, 56.4), "look": "basket_cloth", "text": "Wave a tablecloth", "stage": "eyes", "seconds": 1.4,
				"lines": [["Ilo", "Up here! No, up! Further than that!"]]},
			{"id": "tower_c", "at": Vector3(-57.6, 16.5, 23.4), "look": "basket_cloth", "text": "Wave a tablecloth", "stage": "eyes", "seconds": 1.4,
				"lines": [["Ilo", "Lovely view of the courts! Come and see! Take your time!"]]},
			{"id": "pens", "at": Vector3(-37.4, 10.0, 77.0), "look": "pen_case", "scale": 1.3, "text": "Take the pen case", "stage": "pens", "days": [0], "stand": Vector3(-38.4, 9.6, 76.2), "lines": PENS},
			{"id": "pens", "at": Vector3(-23.4, 16.85, 76.6), "look": "pen_case", "scale": 1.3, "text": "Take the pen case", "stage": "pens", "days": [1], "stand": Vector3(-24.4, 16.0, 75.8), "lines": PENS},
			{"id": "pens", "at": Vector3(-90.6, 10.0, 30.8), "look": "pen_case", "scale": 1.3, "text": "Take the pen case", "stage": "pens", "days": [2], "stand": Vector3(-89.6, 9.6, 30.0), "lines": PENS},
			{"id": "pip", "on": "pip", "text": "Look where Pip is looking", "stage": "eyes", "again": true,
				"lines": [["Pip", "My kite's on top of there. And my shoe. The shoe was to get the kite."], ["Ilo", "By this ladder?"], ["Pip", "Well, not by the stairs. Mum's on the stairs."]]},
			{"id": "wil", "on": "wil", "text": "Look where Wil is looking", "stage": "eyes", "again": true,
				"lines": [["Wil", "Best view in the courts. Fifty rungs. I counted forty-nine and then it was tea."]]},
			_slip("a", 0, Vector3(-62.4, 0.1, 52.6)), _slip("b", 0, Vector3(-52.2, 0.1, 47.2)), _slip("c", 0, Vector3(-84.0, 9.7, 71.6)),
			_slip("a", 1, Vector3(-66.6, 0.1, 69.6)), _slip("b", 1, Vector3(-70.6, 0.1, 31.8)), _slip("c", 1, Vector3(-85.0, 9.7, 77.4)),
			_slip("a", 2, Vector3(-62.4, 0.1, 52.6)), _slip("b", 2, Vector3(-70.6, 0.1, 31.8)), _slip("c", 2, Vector3(-56.0, 12.9, 44.0)),
			{"id": "to_gran", "on": "gran", "text": "Give Widow Ash the letter", "stage": "true",
				"lines": [["Widow Ash", "\"Thank you for the bread. The seeds were the best part.\" Oh. So it was her."], ["Ilo", "She asks if you'll have tea."], ["Widow Ash", "I'll bring a loaf."]]},
			{"id": "to_sorrel", "on": "sorrel", "text": "Give Sorrel the letter", "stage": "true",
				"lines": [["Runner Sorrel", "For me? I carry these. I don't get them."], ["Ilo", "You do now."], ["Runner Sorrel", "I'm going to read it walking. Slowly."]]},
			{"id": "to_bram", "on": "bram", "text": "Give Bram the letter", "stage": "true",
				"lines": [["Tiler Bram", "\"Sorry about the skylight. All five times.\" ...Five?"], ["Ilo", "You may want to go and look."], ["Tiler Bram", "Best customer I ever had."]]},
			{"id": "wall", "at": Vector3(-63.4, 1.2, 60.0), "look": "", "reach": 0.9, "text": "Read the scratches on the wall", "moment": true, "found": "Letter scrap",
				"lines": [["Ilo", "\"Dear anyone. The commas are wrong on purpose. T.Q.\""]]},
			{"id": "view", "at": Vector3(-58.6, 16.8, 62.4), "look": "", "reach": 1.2, "text": "Count the wardens", "moment": true, "found": "The view from the south tower",
				"lines": [["Ilo", "Ten. Eleven. That one's a chimney."]]},
			{"id": "wish", "at": Vector3(-68.0, 13.7, 90.0), "look": "", "reach": 1.2, "stand": Vector3(-69.4, 12.8, 88.6), "text": "Look into the vat", "moment": true, "found": "A wish",
				"lines": [["Ilo", "Red dye, with a green button in it. That's a wish, or a resignation."]]},
		],
		"sights": [
			{"id": "door", "at": "jail_door", "note": "A jailer who counts loaves", "say": [["Ilo", "He looks at hands. Then at coats. The faces he leaves to somebody else."]]},
			{"id": "skylight", "at": "jail_hatch", "note": "A skylight, propped open", "say": [["Ilo", "Even a jail wants air."]]},
			{"id": "forms", "at": Vector3(-75.6, 0, 69.6), "note": "Forms, in a pile, in the wind", "say": [["Ilo", "All that paper, and nobody minding it."]]},
			{"id": "inspector", "at": Vector3(-74.6, 9.6, 63.0), "days": [1], "note": "An inspector, on the roof", "say": [["Ilo", "He inspects the west side for ages. Something must be wrong with it."]]},
		],
		"stages": [
			{"id": "look", "type": "scout", "title": "The letter-writer", "text": "Look the jail over from the high roofs south of its yard.", "at": [Vector3(-62.0, 9.8, 83.0), Vector3(-70.0, 12.8, 83.4), Vector3(-83.2, 9.6, 73.0)], "sights": ["door", "skylight", "forms", "inspector"], "need": 2, "hint": "A view of the jail",
				"nudges": [["Ilo", "West of the long street. Flat roof, small windows, no flowers."], ["Ilo", "Stand still up here and look about. A jail is mostly people waiting."]]},
			{"id": "ask", "type": "gather", "of": ["gran", "sorrel", "bram"], "need": 2, "title": "The regulars", "text": "Ask the people who come and go at the jail: a widow, a runner, a tiler.", "hint": "One of the regulars",
				"say": [["Ilo", "Somebody goes in there every day. I'd like to be somebody."]],
				"nudges": [["Ilo", "One brings bread, one brings paper, one mends the roof."], ["Ilo", "The tiler will be up where the tiles are."]]},
			_slips(0, "two in the street east of the jail, one on the roof west of its yard"), _slips(1, "one in the jail yard, one in the lane by the red tower, one on the roof west of the yard"), _slips(2, "one in the street east of the jail, one in the lane by the red tower, one on the roof across from it"),
			{"id": "free", "type": "take", "main": true, "thing": "latch", "title": "Tamsin Quill", "text": "Open Tamsin's cell in the jail", "hint": "The cell",
				"say": [["Ilo", "One door, one skylight, one jailer with a loaf-shaped weakness."]],
				"nudges": [["Ilo", "He lets in bread and he lets in paper. He never looks up."], ["Ilo", "A visitor's coat with a loaf, or a runner's coat with a form. Or no coat at all, from above."], {"mix": O}]},
			{"id": "eyes", "type": "gather", "of": ["tower_b", "tower_c", "tower_a"], "need": 2, "title": "Look up here", "text": "Tamsin is walking. Draw the wardens' eyes from the tops of the court towers.", "hint": "A tower top",
				"say": [["Jailer Munt", "One loaf too many. One Tamsin too few. Hang on."]],
				"nudges": [["Ilo", "They can't look at the street and the sky at once."], ["Ilo", "Three towers: by the jail, over the courtyard, and the bell tower."], ["Ilo", "Wave, then go. They climb like cupboards."]]},
			_pens(0, "the flat roof by the south-east lanes", [["Ilo", "Her pens. A guards' loft, on the flat roof across the long street."]]),
			_pens(1, "the tall tower to the south-east", [["Ilo", "Her pens. Inspection day: they've locked everything nice up the south-east tower."]]),
			_pens(2, "the flat roof west of the great court", [["Ilo", "Her pens. Evenings, the guards sit over the great court, on the west side, for the sunset."]]),
			{"id": "escort", "type": "escort", "person": "tamsin", "to": Vector3(-26.6, 0, 1.6), "at": "edge_red", "r": 5.0, "title": "Her own hand", "text": "Bring Tamsin her pens, where the courts meet the square", "hint": "Tamsin",
				"say": [["Ilo", "She'll be at the square by now, being nobody in particular."]],
				"nudges": [["Ilo", "Back towards the dome. The end of the wide street."]]},
			{"id": "true", "type": "gather", "of": ["to_gran", "to_sorrel", "to_bram"], "need": 1, "title": "A true one", "text": "One sheet, one letter. Who at the jail should have it: the widow, the runner or the tiler?", "hint": "One of the regulars",
				"say": [["Tamsin", "One clean sheet. The first true thing I've written in nine years."], ["Ilo", "Who's it for?"], ["Tamsin", "One of the three who were kind for no reason. You've met them. You choose."]],
				"nudges": [["Ilo", "They're where I left them. They're regulars, that's the point of them."], ["Ilo", "Every warden round the jail knows this coat by now. Another one, then."]]},
		],
		"routes": [
			{"id": "visitor", "name": "As a visitor", "plain": false, "hint": "Red, with bread", "gate": [{"at": "jail_door", "r": 3.0}, {"carry": "basket"}],
				"bot": {"ask": [{"dye": R}, {"to": "red_yard"}, {"use": "gran", "pace": "walk", "by": "street"}, {"use": "sorrel", "pace": "walk", "by": "street"}],
					"free": [{"dye": R, "left": 60.0}, {"use": "bread", "pace": "walk", "by": "street"}, {"to": "jail_door", "pace": "walk"}, {"use": "*", "pace": "walk"}]}},
			{"id": "skylight", "name": "Through the skylight", "plain": true, "hint": "The jail has a flat roof and a tired hatch", "gate": [{"used": "hatch"}],
				"bot": {"ask": [{"dye": R}, {"to": "red_yard"}, {"use": "gran", "pace": "walk", "by": "street"}, {"use": "sorrel", "pace": "walk", "by": "street"}],
					"free": [{"to": Vector3(-66.0, 9.6, 64.6), "by": "roof"}, {"until": "roof_quiet", "limit": 60.0}, {"use": "hatch"}, {"use": "*"}], "eyes": [{"use": "up"}, {"use": "tower_b", "by": "roof"}]}},
			{"id": "order", "name": "With a release order", "plain": false, "hint": "Orange, with an official-looking form", "gate": [{"at": "jail_door", "r": 3.0}, {"carry": "order"}],
				"bot": {"ask": [{"use": "bram", "by": "roof"}, {"dye": R}, {"use": "sorrel", "pace": "walk", "by": "street"}],
					"free": [{"dye": O, "left": 60.0}, {"to": Vector3(-57.0, 12.8, 44.0), "by": "roof"}, {"use": "order"}, {"to": "jail_door"}, {"use": "*"}]}},
		],
		"exit": Vector3(-27.0, 0, 16.2), "letter": -1, "tool": "", "reward": "",
	}


static func _slip(which: String, day: int, at: Vector3) -> Dictionary:
	return {"id": "slip_" + which, "days": [day], "at": at, "look": "basket_crumbs", "reach": 0.8, "text": "Look under the crumbs", "stage": "slips", "stays": true, "lines": SLIPS[which]}


static func _slips(day: int, where: String) -> Dictionary:
	return {"id": "slips", "days": [day], "type": "gather", "of": ["slip_a", "slip_b", "slip_c"], "need": 2, "title": "Under the crumbs", "text": "Search two of the bread baskets that came back out of the jail: %s." % where, "hint": "An empty basket",
		"say": [["Ilo", "Bread goes in. Baskets come out. Baskets that somebody has been alone with."]],
		"nudges": [["Ilo", "She writes for a living. She'd write on a crumb, if it held still."], ["Ilo", "Three baskets, and each will have an opinion about how to get in."]]}


static func _pens(day: int, where: String, say: Array) -> Dictionary:
	return {"id": "pens", "days": [day], "type": "take", "thing": "pens", "title": "Nine pens", "text": "Fetch Tamsin's pen case from the guards' loft: %s" % where, "hint": "The guards' loft", "say": say,
		"nudges": [["Ilo", "He likes the view one way more than the other."], ["Ilo", "When his back is turned: in, pens, out."]]}


static func entered(r: MissionRunner, id: String) -> void:
	var t: MissionCast.Party = r.cast.parties["tamsin"]
	if id == "eyes":
		r.calm_until = r.crowd.now + 8.0
	elif id in ["pens", "escort", "true"] and t.gone == 0.0 and t.rest < INF: # taken up again from here: she has been walking
		t.gone = t.length * 0.7
		t.rest = 0.0
		t.folk[0].place(t.at(t.gone))


## Every warden near by looks up. There is a moment to be gone before they climb.
static func used(r: MissionRunner, id: String) -> void:
	if not id.begins_with("tower_"):
		return
	r.crowd.raise_hunt(r.crowd.nearest_warden(r.player.global_position), r.player.coat.dye)
	r.crowd.immune_until = r.crowd.now + 10.0
	r.signs.say("They look at you, not at her", "gold", 3.0)


## Eyes on the roofs are eyes off Tamsin: she gets a street further with each
## tower, and walks faster while they are busy.
static func tick(r: MissionRunner, _dt: float) -> void:
	var t: MissionCast.Party = r.cast.parties["tamsin"]
	var at := r.index - r.stage_index("eyes")
	t.held = at < 0 or (at == 0 and t.gone > t.length * (0.35 + 0.35 * r.gathered()))
	var busy := Game.suspicion.level >= Suspicion.Level.WANTED
	t.pace = 2.9 if busy else 1.7
	if busy and at >= 0 and r.crowd.hunt.age() > 14.0: # a tablecloth is not worth a long search
		r.crowd.hunt.give_up()


static func roof_quiet(r: MissionRunner) -> bool:
	return _looks_away(r, "inspector", "jail_hatch")


static func loft_quiet(r: MissionRunner) -> bool:
	return _looks_away(r, "lofty", r.thing("pens").global_position)


## Has this one just turned his back on the place? Yes if there is nobody.
static func _looks_away(r: MissionRunner, id: String, place: Variant) -> bool:
	var n := r.cast.person(id)
	if n == null:
		return true
	var to := (r.place(place) - n.position) * Vector3(1, 0, 1)
	var way := (n.gaze - n.position) * Vector3(1, 0, 1)
	return n.gaze.is_finite() and to.normalized().dot(way.normalized()) < 0.2 and float(r.cast._turn[id][1]) > 6.0
