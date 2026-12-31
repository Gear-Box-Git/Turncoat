extends RefCounted
## 1. The market house: a basket carried through the crowd, a ledger on the
## gallery with three ways up to it, a doorman who can count, and a page that
## the wind has taken somewhere else each day.

const Y := Dye.YELLOW
const PAGE := [["Ilo", "\"Forty letters, harbour paper, garden ink.\" Paid for by... that's torn."], ["Ilo", "Oda will know the hand."]]


static func data() -> Dictionary:
	return {
		"id": "first_wash", "title": "First wash", "quarter": Quarter.YELLOW,
		"blurb": "Merchant Pell keeps a ledger upstairs in the market house. Somebody is paying for forged letters, and Pell writes everything down.",
		"slips": 3, "start": "home_yellow", "start_at": [Vector3(28.0, 6.45, 9.4), Vector3(31.0, 6.45, 11.1)], # the wet sheet hangs on the way to the first goal
		"brief": [["Oda", "Pell's ledger. Upstairs desk, market house."], ["Ilo", "And if they ask what I'm doing there?"],
			["Oda", "Look first. From high up, people are mostly hats and habits."]],
		"closing": [["Oda", "Forty letters. Ink, paper, wax. Paid by the Chancellor."], ["Ilo", "Mordant bought forty letters from himself?"],
			["Oda", "Yes. Now put the kettle on. This will take more than one coat."]],
		"days": [
			{"name": "Monday", "wet": [Y], "weather": "Clear", "wind": 0.3, "wardens": 6, "patrols": "Few wardens, all of them hungry"},
			{"name": "Tuesday", "wet": [Y, Dye.BLUE], "weather": "Overcast", "wind": 0.55, "wardens": 10, "patrols": "A second warden walks the hall"},
			{"name": "Wednesday", "wet": [Y, Dye.RED], "weather": "Dusk", "wind": 0.2, "wardens": 12, "patrols": "Evening round, twelve wardens"},
		],
		"people": [
			{"id": "pock", "model": "warden", "name": "Doorman Pock", "at": Vector3(67.6, 0, 40.4), "days": [0, 2], "turns": [["hall_west", 8.0], ["gallery", 5.0], [Vector3(70, 0, 44), 6.0]]},
			{"id": "pock", "model": "warden", "name": "Doorman Pock", "at": Vector3(72.0, 0, 39.0), "days": [1], "turns": [["gallery", 6.0], ["hall_east", 9.0], ["hall_west", 7.0]]},
			{"id": "second", "model": "warden", "name": "Warden", "at": Vector3(63.8, 0, 38.4), "days": [1], "turns": [["hall_west", 10.0], ["market_house", 5.0]]},
			{"id": "oda", "model": "oda", "name": "Oda", "at": Vector3(30.4, 6.4, 12.4), "face": Vector3(34, 6.4, 8), "wears": Dye.NONE},
			{"id": "pell", "model": "folk_f", "name": "Merchant Pell", "at": Vector3(56.0, 0, 44.2), "face": Vector3(54.0, 0, 44.8), "wears": Y, "sight": 0.0},
			{"id": "buyer", "model": "folk_b", "name": "A buyer", "at": Vector3(54.2, 0, 44.8), "face": Vector3(56.0, 0, 44.2), "wears": Y, "sight": 0.0},
			{"id": "greta", "model": "folk_e", "name": "Marguerite", "at": Vector3(46.4, 0, 40.9), "face": Vector3(49, 0, 38), "wears": Y},
		],
		"parties": [
			{"id": "porters", "name": "Porter", "count": 4, "wears": Y, "wait": 12.0, "path": [Vector3(77.8, 0, 52.2), Vector3(78.8, 0, 47.6), Vector3(79.4, 0, 37.6), Vector3(79.2, 0, 36.0), Vector3(76.6, 0, 36.0),
				Vector3(75.6, 0, 37.6), Vector3(74.4, 0, 39.7), Vector3(66.0, 0, 39.7), Vector3(64.7, 0, 38.0), Vector3(65.3, 0, 36.6), Vector3(72.6, 3.2, 36.5), Vector3(73.4, 3.2, 36.0), Vector3(74.4, 3.2, 34.0)]},
		],
		"zones": [
			{"id": "gallery", "guard": "pock", "boxes": [[Vector3(70, 4.7, 34.3), Vector3(16.0, 3.4, 6.4)]], "pass": [{"dye": Y, "carry": "basket"}, {"party": "porters"}],
				"warn": "Upstairs is for porters. You're not a porter."},
		],
		"things": [
			{"id": "ledger", "at": "ledger", "look": "letter", "scale": 1.3, "text": "Take the ledger", "stand": Vector3(75.2, 3.2, 33.6), "from": "ledger",
				"lines": [["Ilo", "Got you. You are heavier than you look."]]},
			{"id": "basket", "at": Vector3(60.4, 0, 44.4), "look": "basket_cloth", "text": "Pick up the basket", "carry": "basket", "again": true},
			{"id": "hatch", "at": "hall_hatch", "reach": 0.9, "text": "Drop through the hatch", "passage": "hall_loft", "again": true, "stand": Vector3(66.0, 8.4, 35.4)},
			{"id": "scrap", "at": Vector3(72.0, 13.0, 74.6), "look": "letter", "text": "Read the scrap", "moment": true, "found": "Letter scrap",
				"lines": [["Ilo", "\"...the harbour laughs at your fruit...\" Nobody at the harbour writes like that."]]},
			{"id": "pears", "at": Vector3(50.6, 0.0, 22.6), "look": "basket_fruit", "text": "Pick up the basket of pears", "carry": "pears", "again": true, "stage": "pears",
				"lines": [["Ilo", "Heavier than it looks. Slowly, then. Running with pears ends in jam."]]},
			{"id": "greta", "on": "greta", "text": "Hand over the pears", "stage": "pears", "needs": {"carry": "pears"}, "refuse": [["Marguerite", "Hands empty, love? My pears are still up the street."]],
				"lines": [["Marguerite", "All the way through that crowd, and not one looked at you."], ["Ilo", "They looked at the pears."],
					["Marguerite", "I send some to my brother at the harbour. Seven years, and he's never answered."], ["Marguerite", "Borrow a basket any time. There's one by the lemon pots."]]},
			{"id": "tiler", "at": Vector3(59.6, 6.9, 32.6), "look": "barrel", "scale": 0.5, "text": "Shake the tiler's jug", "moment": true, "found": "A good turn",
				"lines": [["Ilo", "Empty. I'll leave it where he can blame the pigeons."]]},
			{"id": "pock", "on": "pock", "text": "Wish the doorman a good morning", "moment": true, "found": "A new friend",
				"lines": [["Doorman Pock", "Is it? They never gave me a window."], ["Ilo", "It's sunny. Bit of wind."], ["Doorman Pock", "Thank you. That'll do me till lunch."]]},
			{"id": "page", "at": Vector3(58.0, 6.45, 35.6), "look": "letter", "scale": 1.5, "text": "Catch the page", "stage": "page", "days": [0], "lines": PAGE},
			{"id": "page", "at": Vector3(59.0, 6.45, 73.6), "look": "letter", "scale": 1.5, "text": "Catch the page", "stage": "page", "days": [1], "lines": PAGE},
			{"id": "page", "at": Vector3(42.0, 12.85, 33.4), "look": "letter", "scale": 1.5, "text": "Catch the page", "stage": "page", "days": [2], "lines": PAGE},
			{"id": "bill_a", "at": Vector3(24.0, 1.5, 53.8), "look": "letter", "scale": 1.6, "text": "Read the notice", "stage": "hand", "stays": true, "days": [0, 1],
				"lines": [["Ilo", "\"The harbour waters its fish.\" It... would, wouldn't it?"]]},
			{"id": "bill_b", "at": Vector3(46.2, 1.5, 69.6), "look": "letter", "scale": 1.6, "yaw": 90.0, "text": "Read the notice", "stage": "hand", "stays": true,
				"lines": [["Ilo", "\"The courts laugh at your hats.\" Same curly g as the page."]]},
			{"id": "bill_c", "at": Vector3(81.8, 1.5, 44.6), "look": "letter", "scale": 1.6, "yaw": -90.0, "text": "Read the notice", "stage": "hand", "stays": true,
				"lines": [["Ilo", "\"Gardeners count your pears.\" Who writes these? Somebody with lovely handwriting."]]},
			{"id": "bill_d", "at": Vector3(65.0, 1.5, 53.8), "look": "letter", "scale": 1.6, "text": "Read the notice", "stage": "hand", "stays": true, "days": [1, 2],
				"lines": [["Ilo", "\"Blue is the colour of cold soup.\" They're running out."]]},
			{"id": "home", "on": "oda", "text": "Give Oda the ledger", "from": "home"},
		],
		"sights": [
			{"id": "pock", "at": "hall_west", "note": "A doorman who looks at every coat", "say": [["Ilo", "He waves the yellow ones by. He hasn't looked at a face yet."]]},
			{"id": "hatch", "at": "hall_hatch", "note": "A hatch in the hall roof", "say": [["Ilo", "Somebody airs that roof and forgets to shut it."]]},
			{"id": "porters", "at": Vector3(79.6, 0, 48.0), "note": "Porters, four at a time", "say": [["Ilo", "In by the side, up the ramp, out again. Nobody counts them."]]},
			{"id": "well", "at": "yellow_well", "note": "The well, and wardens round it", "days": [1, 2]},
		],
		"stages": [
			{"id": "look", "type": "scout", "title": "First wash", "text": "Go over the roofs and look the market house over.", "at": [Vector3(38.0, 6.6, 41.0), Vector3(66.0, 11.8, 54.0)], "sights": ["pock", "hatch", "porters", "well"], "need": 2, "hint": "A view of the market house",
				"nudges": [["Ilo", "South from here, along the ridge. The big hall is the one everybody goes into."], ["Ilo", "Stand still, look closer. The town does the rest."]]},
			{"id": "pears", "type": "deliver", "thing": "greta", "title": "Somebody's pears", "text": "Carry the pears by the north stall down the market street to Marguerite", "hint": "Marguerite", "say": [["Ilo", "Before all that: somebody has left her pears in the middle of the street."]],
				"nudges": [["Ilo", "A basket, on the street, all by itself. North end of the market."], ["Ilo", "If I run, I'll drop them. Gently does it."]]},
			{"id": "price", "type": "listen", "at": Vector3(55.0, 0, 44.4), "r": 8.0, "dy": 7.5, "title": "Two prices", "text": "Hear Merchant Pell out, by the well. Stand close, and don't get stared at", "hint": "Merchant Pell",
				"say": [["Marguerite", "Leave that coat alone, it carried my pears! ...Pell's by the well again, love. Go and listen to him."]],
				"nudges": [["Ilo", "Near enough to hear, slow enough to be nobody."], ["Ilo", "In yellow I'm just somebody waiting for a melon."]],
				"lines": [["A buyer", "Two prices on one melon, Pell?"], ["Merchant Pell", "One for the market, one for the harbour. They started it."], ["A buyer", "Says who?"], ["Merchant Pell", "Says my ledger. Upstairs, on my desk. In a very good hand."], ["A buyer", "Yours?"], ["Merchant Pell", "...A very good hand."]]},
			{"id": "ledger", "type": "take", "main": true, "thing": "ledger", "title": "Pell's ledger", "text": "Take the ledger from the upstairs desk in the market house", "hint": "Upstairs desk",
				"say": [["Ilo", "One building, more doors than sense."]],
				"nudges": [["Ilo", "A door that minds coats. A door that minds nothing. And a roof."], ["Ilo", "Yellow, and something in my hands. Or nobody's hands at all, from above."], ["Ilo", "The hatch is open. It's been open the whole time."]]},
			{"id": "shake", "type": "shake", "lead": 8.0, "person": "pock", "shout": "The ledger! It was that coat!", "at": Vector3(70.0, 6.6, 45.0), "title": "That coat", "text": "They are after a coat, not a face. Lose them, or lose the colour", "hint": "Out of sight",
				"say": [["Ilo", "He can count after all."]],
				"nudges": [["Ilo", "They're shouting about a colour. I don't have to keep it."], ["Ilo", "Round a corner, through something wet, and out again as nobody they know."]]},
			_page(0, "the flat roof west of the hall", [["Ilo", "The last page is gone. There, over the hall, flapping like a gull."]]),
			_page(1, "a roof south of the well", [["Ilo", "The last page is gone. Tuesday's wind took it south, past the well."]]),
			_page(2, "the lookout tower", [["Ilo", "The last page is gone. Pell reads up on the lookout, evenings. Of course he does."]]),
			{"id": "hand", "type": "gather", "of": ["bill_a", "bill_b", "bill_c", "bill_d"], "need": 2, "title": "The same hand", "text": "Compare the page with the notices pinned up round the market.", "hint": "A notice",
				"say": [["Ilo", "I know that handwriting. It's on half the walls in the market."]],
				"nudges": [["Ilo", "Notices go where people queue. Walls, at reading height."]]},
			{"id": "home", "type": "deliver", "thing": "home", "title": "Home", "text": "Bring the ledger home to Oda, on the roof where you started", "hint": "Oda"},
		],
		"routes": [
			{"id": "front", "name": "Front door, with a basket", "plain": false, "hint": "Yellow, and something to carry", "gate": [{"dye": Y}, {"carry": "basket"}],
				"bot": {"pears": [{"dye": Y}, {"use": "pears"}, {"use": "greta", "pace": "walk"}], "ledger": [{"dye": Y}, {"use": "basket"}, {"to": "hall_west", "pace": "walk"}, {"use": "ledger", "pace": "walk"}]}},
			{"id": "hatch", "name": "Through the roof hatch", "plain": true, "hint": "The hall's roof has a hatch", "gate": [{"used": "hatch"}],
				"bot": {"pears": [{"dye": Y}, {"use": "pears"}, {"use": "greta", "pace": "walk"}], "ledger": [{"to": Vector3(66.0, 8.4, 35.4), "by": "roof"}, {"use": "hatch"}, {"use": "ledger"}]}},
			{"id": "porters", "name": "In step with the porters", "plain": true, "hint": "Porters go in by the side lane", "gate": [{"party": "porters"}],
				"bot": {"pears": [{"dye": Y}, {"use": "pears"}, {"use": "greta", "pace": "walk"}], "ledger": [{"to": Vector3(80.0, 6.4, 59.6), "by": "roof"}, {"until": "party:porters", "limit": 120.0},
					{"to": Vector3(77.8, 0, 52.8)}, {"follow": "porters", "limit": 120.0}, {"use": "ledger", "pace": "walk"}]}},
		],
		"letter": -1, "tool": "", "reward": "",
	}


static func _page(day: int, where: String, say: Array) -> Dictionary:
	return {"id": "page", "days": [day], "type": "take", "thing": "page", "title": "The last page", "text": "Find the page the wind took: %s" % where, "hint": "Something white", "say": say,
		"nudges": [["Ilo", "Paper goes up before it comes down. So should I."]]}


## Whoever has carried Marguerite's pears is all right, and she says so, loudly.
static func used(r: MissionRunner, id: String) -> void:
	if id != "greta":
		return
	r.crowd.hunt.give_up()
	Game.suspicion.reset()
	r.crowd.immune_until = r.crowd.now + 10.0
