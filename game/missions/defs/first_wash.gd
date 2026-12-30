extends RefCounted
## 1. The market house: a ledger on the gallery, and three ways up to it.

const Y := Dye.YELLOW


static func data() -> Dictionary:
	return {
		"id": "first_wash", "title": "First wash", "quarter": Quarter.YELLOW,
		"blurb": "Merchant Pell keeps a ledger upstairs in the market house. Somebody is paying for forged letters, and Pell writes everything down.",
		"start": "home_yellow", "start_at": [Vector3(28.0, 6.45, 9.4), Vector3(31.0, 6.45, 11.1)], # the wet sheet hangs on the way to the first goal
		"brief": [["Oda", "Pell's ledger. Upstairs desk, market house."], ["Ilo", "And if they ask what I'm doing there?"],
			["Oda", "Wear yellow and carry something. Nobody questions a basket."]],
		"closing": [["Oda", "Forty letters. Ink, paper, wax. Paid by the Chancellor."], ["Ilo", "Mordant bought forty letters from himself?"],
			["Oda", "Yes. Now put the kettle on. This will take more than one coat."]],
		"days": [
			{"name": "Monday", "wet": [Y], "weather": "Clear", "wind": 0.3, "wardens": 8, "patrols": "Few wardens, all of them hungry"},
			{"name": "Tuesday", "wet": [Y, Dye.BLUE], "weather": "Overcast", "wind": 0.55, "wardens": 10, "patrols": "A second warden walks the hall"},
			{"name": "Wednesday", "wet": [Y, Dye.RED], "weather": "Dusk", "wind": 0.2, "wardens": 12, "patrols": "Evening round, twelve wardens"},
		],
		"people": [
			{"id": "pock", "model": "warden", "name": "Doorman Pock", "at": Vector3(67.6, 0, 40.4), "days": [0, 2], "turns": [["hall_west", 8.0], ["gallery", 5.0], [Vector3(70, 0, 44), 6.0]]},
			{"id": "pock", "model": "warden", "name": "Doorman Pock", "at": Vector3(72.0, 0, 39.0), "days": [1], "turns": [["gallery", 6.0], ["hall_east", 9.0], ["hall_west", 7.0]]},
			{"id": "second", "model": "warden", "name": "Warden", "at": Vector3(63.8, 0, 38.4), "days": [1], "turns": [["hall_west", 10.0], ["market_house", 5.0]]},
			{"id": "oda", "model": "oda", "name": "Oda", "at": Vector3(30.4, 6.4, 12.4), "face": Vector3(34, 6.4, 8), "wears": Dye.NONE},
			{"id": "greta", "model": "folk_b", "name": "Marguerite", "at": Vector3(46.4, 0, 40.9), "face": Vector3(49, 0, 38), "wears": Y},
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
			{"id": "scrap", "at": Vector3(42.0, 13.0, 35.6), "look": "letter", "text": "Read the scrap", "moment": true, "found": "Letter scrap",
				"lines": [["Ilo", "\"...the harbour laughs at your fruit...\" Nobody at the harbour writes like that."]]},
			{"id": "hat", "at": Vector3(50.2, 0.6, 20.6), "look": "basket", "text": "Pick up the spilled basket", "moment": true, "found": "A good turn",
				"lines": [["Ilo", "Yours, I think. Two of these are potatoes."], ["Local", "They were always potatoes, love."]]},
			{"id": "greta", "on": "greta", "text": "Say good morning", "moment": true, "found": "A new friend",
				"lines": [["Marguerite", "My brother sails from the harbour. Seven years, and he's never answered."], ["Ilo", "Did he get your letter?"], ["Marguerite", "He must have. I got such a nasty reply."]]},
			{"id": "home", "on": "oda", "text": "Give Oda the ledger", "from": "home"},
		],
		"stages": [
			{"id": "look", "type": "reach", "title": "First wash", "text": "Cross to the dyers' roof and look the market over", "at": "yellow_dyers", "r": 3.2, "hint": "The dyers' roof"},
			{"id": "ledger", "type": "take", "main": true, "thing": "ledger", "title": "Pell's ledger", "text": "Take the ledger from the upstairs desk in the market house", "hint": "Upstairs desk",
				"say": [["Ilo", "Front door, side door, roof hatch. Somebody has been careless with this building."]]},
			{"id": "home", "type": "deliver", "thing": "home", "title": "Home", "text": "Bring the ledger to Oda on the rooftop at home", "hint": "Oda"},
		],
		"routes": [
			{"id": "front", "name": "Front door, with a basket", "plain": false, "hint": "Yellow, and something to carry", "gate": [{"dye": Y}, {"carry": "basket"}],
				"bot": {"ledger": [{"dye": Y}, {"use": "basket"}, {"to": "hall_west", "pace": "walk"}, {"use": "ledger", "pace": "walk"}]}},
			{"id": "hatch", "name": "Through the roof hatch", "plain": true, "hint": "The hall's roof has a hatch", "gate": [{"used": "hatch"}],
				"bot": {"ledger": [{"to": Vector3(66.0, 8.4, 35.4), "by": "roof"}, {"use": "hatch"}, {"use": "ledger"}]}},
			{"id": "porters", "name": "In step with the porters", "plain": true, "hint": "Porters go in by the side lane", "gate": [{"party": "porters"}],
				"bot": {"ledger": [{"to": Vector3(80.0, 6.4, 59.6), "by": "roof"}, {"until": "party:porters", "limit": 120.0},
					{"to": Vector3(77.8, 0, 52.8)}, {"follow": "porters", "limit": 120.0}, {"use": "ledger", "pace": "walk"}]}},
		],
		"letter": -1, "tool": "", "reward": "",
	}
