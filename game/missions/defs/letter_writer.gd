extends RefCounted
## 8. Tamsin Quill wrote every forgery, behind bars. She walks out by the
## streets while Ilo keeps the wardens looking up.

const R := Dye.RED
const O := Dye.ORANGE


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
			{"id": "jailer", "model": "warden", "name": "Jailer Munt", "at": "jailer", "days": [0, 2], "turns": [["jail_door", 8.0], [Vector3(-66, 0, 60), 7.0], ["cell_front", 5.0]]},
			{"id": "jailer", "model": "warden", "name": "Jailer Munt", "at": Vector3(-73.6, 0, 63.4), "days": [1], "turns": [["cell_front", 6.0], ["jail_door", 9.0]]},
			{"id": "cellwarden", "model": "warden", "name": "Warden", "at": Vector3(-66.4, 0, 63.2), "days": [1], "turns": [["jail_door", 9.0], [Vector3(-66, 0, 70), 6.0]]},
			{"id": "oda", "model": "oda", "name": "Oda", "at": Vector3(-24.6, 0, -0.2), "face": "edge_red", "wears": Dye.NONE},
			{"id": "gran", "model": "folk_b", "name": "Widow Ash", "at": Vector3(-66.6, 0, 69.6), "face": "jail_door", "wears": R},
		],
		"parties": [
			{"id": "tamsin", "name": "Tamsin", "model": "folk_c", "count": 1, "wears": Dye.NONE, "load": false, "held": true, "once": true, "pace": 1.5,
				"path": [Vector3(-71.0, 0, 56.0), Vector3(-71.0, 0, 58.6), Vector3(-71.0, 0, 64.0), Vector3(-71.0, 0, 67.6), Vector3(-63.0, 0, 66.9), Vector3(-51.6, 0, 66.4), Vector3(-50.4, 0, 60.0), Vector3(-50.4, 0, 8.0), Vector3(-49.0, 0, 2.6), Vector3(-26.6, 0, 1.6)]},
		],
		"zones": [
			{"id": "jail", "guard": "jailer", "boxes": [[Vector3(-71, 1.5, 60.0), Vector3(13.4, 3.3, 11.4)]],
				"pass": [{"dye": R, "carry": "basket"}, {"dye": O, "carry": "order"}], "warn": "Visitors bring bread. Messengers bring paper. You bring?", "patience": 2.8},
		],
		"things": [
			{"id": "latch", "at": "cell_latch", "look": "", "reach": 0.7, "text": "Open the cell", "stand": "cell_front", "from": "free", "seconds": 0.8,
				"lines": [["Tamsin", "You are not the bread."], ["Ilo", "I'm Oda's. Take the streets. I'll give them something else to look at."], ["Tamsin", "In that coat? I believe you."]]},
			{"id": "bread", "at": Vector3(-66.2, 0.5, 71.4), "look": "basket_cloth", "text": "Pick up the bread basket", "carry": "basket", "again": true},
			{"id": "order", "at": Vector3(-75.6, 0.55, 69.6), "look": "letter", "scale": 1.4, "text": "Take a blank release form", "carry": "order", "again": true},
			{"id": "hatch", "at": "jail_hatch", "reach": 0.9, "text": "Drop through the skylight", "passage": "jail_floor", "again": true, "stand": Vector3(-68.9, 9.6, 59.4)},
			{"id": "gran", "on": "gran", "text": "Ask who she is visiting", "moment": true, "found": "A good turn",
				"lines": [["Widow Ash", "Nobody, dear. I just bring bread. Somebody in there must be hungry."], ["Ilo", "May I carry it in for you?"], ["Widow Ash", "I thought you'd never ask."]]},
			{"id": "wall", "at": Vector3(-63.4, 1.2, 60.0), "look": "", "reach": 0.9, "text": "Read the scratches on the wall", "moment": true, "found": "Letter scrap",
				"lines": [["Ilo", "\"Dear anyone. The commas are wrong on purpose. T.Q.\""]]},
			{"id": "view", "at": Vector3(-57.0, 16.8, 59.0), "look": "", "reach": 1.6, "text": "Count the wardens", "moment": true, "found": "The view from the south tower",
				"lines": [["Ilo", "Ten. Eleven. That one's a chimney."]]},
		],
		"stages": [
			{"id": "look", "type": "reach", "title": "The letter-writer", "text": "Find a roof with a view of the jail", "at": [Vector3(-58.0, 12.8, 40.0), Vector3(-57.0, 16.0, 59.0), Vector3(-87.0, 9.6, 75.0), Vector3(-41.0, 9.6, 74.0)], "r": 4.5, "hint": "A view of the jail"},
			{"id": "free", "type": "take", "main": true, "thing": "latch", "title": "Tamsin Quill", "text": "Open Tamsin's cell in the jail", "hint": "The cell",
				"say": [["Ilo", "One door, one skylight, one jailer with a loaf-shaped weakness."]]},
			{"id": "escort", "type": "escort", "person": "tamsin", "to": Vector3(-26.6, 0, 1.6), "at": "edge_red", "r": 5.0, "title": "Look up here", "text": "Meet Tamsin at the square. She walks faster while the wardens are busy with you", "hint": "The square"},
		],
		"routes": [
			{"id": "visitor", "name": "As a visitor", "plain": false, "hint": "Red, with bread", "gate": [{"at": "jail_door", "r": 3.0}, {"carry": "basket"}],
				"bot": {"free": [{"dye": R, "left": 60.0}, {"use": "bread"}, {"to": "jail_door", "pace": "walk"}, {"use": "*", "pace": "walk"}]}},
			{"id": "skylight", "name": "Through the skylight", "plain": true, "hint": "The jail has a flat roof and a tired hatch", "gate": [{"used": "hatch"}],
				"bot": {"free": [{"use": "hatch", "by": "roof"}, {"use": "*"}]}},
			{"id": "order", "name": "With a release order", "plain": false, "hint": "Orange, with an official-looking form", "gate": [{"at": "jail_door", "r": 3.0}, {"carry": "order"}],
				"bot": {"free": [{"dye": O, "left": 60.0}, {"use": "order"}, {"to": "jail_door"}, {"use": "*"}]}},
		],
		"letter": -1, "tool": "", "reward": "",
	}


static func entered(r: MissionRunner, id: String) -> void:
	r.cast.parties["tamsin"].held = id != "escort"
	if id == "escort":
		r.calm_until = r.crowd.now + 6.0


## Eyes on the roofs are eyes off Tamsin.
static func tick(r: MissionRunner, _dt: float) -> void:
	var t: MissionCast.Party = r.cast.parties["tamsin"]
	if t.held:
		return
	var busy := Game.suspicion.level >= Suspicion.Level.WANTED
	t.pace = 2.9 if busy else 1.7
	if busy and not r.flags.has("busy_told"):
		r.flags["busy_told"] = true
		Events.callout.emit(r.player, "They look at you, not at her", "gold", 3.0)
